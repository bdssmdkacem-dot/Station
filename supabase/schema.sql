-- STATION PLUS — مخطط قاعدة بيانات Supabase (النسخة الأولى، أكادير)
-- شغّله كاملاً في Supabase > SQL Editor.
-- ملاحظة: فعّل Authentication > Providers > "Anonymous sign-ins" قبل تشغيل التطبيق.

create extension if not exists postgis;
create extension if not exists pgcrypto;

-- ───────────── الجداول ─────────────

create table if not exists public.stations (
  id          uuid primary key default gen_random_uuid(),
  name        text not null,
  brand       text,
  city        text not null default 'Agadir',
  address     text,
  geom        geography(Point, 4326) not null,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now()
);
create index if not exists stations_geom_idx on public.stations using gist (geom);
create index if not exists stations_city_idx on public.stations (city);

-- السعر الحالي لكل محطة ووقود
create table if not exists public.current_prices (
  station_id    uuid not null references public.stations(id) on delete cascade,
  fuel          text not null check (fuel in ('diesel', 'essence')),
  price         numeric(5,2) not null check (price between 5 and 30),
  reported_at   timestamptz not null default now(),
  confirmations int not null default 1,
  source        text not null default 'user' check (source in ('user', 'owner', 'official')),
  primary key (station_id, fuel)
);

-- سجل كل البلاغات (للتحقق ومنع التلاعب)
create table if not exists public.price_reports (
  id          bigint generated always as identity primary key,
  station_id  uuid not null references public.stations(id) on delete cascade,
  fuel        text not null check (fuel in ('diesel', 'essence')),
  price       numeric(5,2) not null check (price between 5 and 30),
  user_id     uuid not null references auth.users(id) on delete cascade,
  created_at  timestamptz not null default now()
);
create index if not exists price_reports_lookup on public.price_reports (station_id, fuel, created_at desc);
create index if not exists price_reports_user_day on public.price_reports (user_id, created_at desc);

create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  points      int not null default 0,
  created_at  timestamptz not null default now()
);

-- ───────────── الأمان (RLS) ─────────────
-- الكتابة على الأسعار تتم فقط عبر الدالة submit_price؛ لا إدراج مباشر من التطبيق.

alter table public.stations       enable row level security;
alter table public.current_prices enable row level security;
alter table public.price_reports  enable row level security;
alter table public.profiles       enable row level security;

drop policy if exists stations_read on public.stations;
create policy stations_read on public.stations for select using (is_active);

drop policy if exists prices_read on public.current_prices;
create policy prices_read on public.current_prices for select using (true);

drop policy if exists reports_read_own on public.price_reports;
create policy reports_read_own on public.price_reports for select using (user_id = auth.uid());

drop policy if exists profiles_read_own on public.profiles;
create policy profiles_read_own on public.profiles for select using (id = auth.uid());

-- ───────────── البحث عن المحطات القريبة ─────────────

create or replace function public.nearby_stations(
  p_lat      double precision,
  p_lng      double precision,
  p_radius_m integer default 15000,
  p_fuel     text    default 'diesel'
)
returns table (
  id            uuid,
  name          text,
  brand         text,
  address       text,
  lat           double precision,
  lng           double precision,
  distance_m    double precision,
  price         numeric,
  reported_at   timestamptz,
  confirmations int,
  trust         text
)
language sql
stable
set search_path = public
as $$
  select
    s.id,
    s.name,
    s.brand,
    s.address,
    st_y(s.geom::geometry),
    st_x(s.geom::geometry),
    st_distance(s.geom, st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography),
    cp.price,
    cp.reported_at,
    cp.confirmations,
    case
      when cp.price is null then 'none'
      when cp.reported_at < now() - interval '72 hours' then 'stale'
      when cp.confirmations >= 2 or cp.source in ('owner', 'official') then 'confirmed'
      else 'single'
    end
  from public.stations s
  left join public.current_prices cp
         on cp.station_id = s.id and cp.fuel = p_fuel
  where s.is_active
    and st_dwithin(s.geom, st_setsrid(st_makepoint(p_lng, p_lat), 4326)::geography, p_radius_m)
  order by 7
  limit 100;
$$;

-- ───────────── إرسال سعر (مع التحقق) ─────────────
-- القواعد:
--  • السعر بين 5 و30 DH، وحد 30 بلاغاً يومياً لكل مستخدم، وبلاغ واحد كل ساعة لنفس المحطة والوقود.
--  • بلاغ مطابق (±0.05) يزيد عدد التأكيدات (مستخدمون مختلفون خلال 72 ساعة).
--  • لا يُستبدل سعر مؤكَّد حديث بسعر يختلف عنه أكثر من 0.30 إلا إذا أكّده مستخدمان مختلفان خلال 24 ساعة.

create or replace function public.submit_price(p_station uuid, p_fuel text, p_price numeric)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid       uuid := auth.uid();
  v_cur       public.current_prices%rowtype;
  v_agree24   int;
  v_agree72   int;
  v_today     int;
  v_status    text;
  v_points    int;
begin
  if v_uid is null then raise exception 'auth_required'; end if;
  if p_fuel not in ('diesel', 'essence') then raise exception 'bad_fuel'; end if;
  if p_price is null or p_price < 5 or p_price > 30 then raise exception 'bad_price'; end if;
  if not exists (select 1 from public.stations where id = p_station and is_active) then
    raise exception 'unknown_station';
  end if;

  -- تسلسل بلاغات المستخدم والمحطة لمنع تجاوز حدود المعدل وسباقات تحديث السعر.
  perform pg_advisory_xact_lock(hashtextextended(v_uid::text, 0));
  perform 1 from public.stations where id = p_station and is_active for update;

  select count(*) into v_today
    from public.price_reports
   where user_id = v_uid and created_at > now() - interval '24 hours';
  if v_today >= 30 then raise exception 'rate_limit'; end if;

  if exists (
    select 1 from public.price_reports
     where user_id = v_uid and station_id = p_station and fuel = p_fuel
       and created_at > now() - interval '1 hour'
  ) then
    raise exception 'too_soon';
  end if;

  insert into public.price_reports (station_id, fuel, price, user_id)
  values (p_station, p_fuel, p_price, v_uid);

  select count(distinct user_id) into v_agree24
    from public.price_reports
   where station_id = p_station and fuel = p_fuel
     and created_at > now() - interval '24 hours'
     and abs(price - p_price) <= 0.05;

  select count(distinct user_id) into v_agree72
    from public.price_reports
   where station_id = p_station and fuel = p_fuel
     and created_at > now() - interval '72 hours'
     and abs(price - p_price) <= 0.05;

  select * into v_cur
    from public.current_prices
   where station_id = p_station and fuel = p_fuel;

  if v_cur.station_id is null then
    insert into public.current_prices (station_id, fuel, price, confirmations)
    values (p_station, p_fuel, p_price, 1);
    v_status := 'created';
  elsif abs(v_cur.price - p_price) <= 0.05 then
    update public.current_prices
       set price = p_price,
           reported_at = now(),
           confirmations = greatest(v_agree72, 1)
     where station_id = p_station and fuel = p_fuel;
    v_status := 'confirmed';
  elsif v_cur.confirmations >= 2
        and v_cur.reported_at > now() - interval '72 hours'
        and abs(v_cur.price - p_price) > 0.30
        and v_agree24 < 2 then
    v_status := 'pending';
  else
    update public.current_prices
       set price = p_price,
           reported_at = now(),
           confirmations = greatest(v_agree24, 1),
           source = 'user'
     where station_id = p_station and fuel = p_fuel;
    v_status := 'updated';
  end if;

  -- لا تُمنح نقاط على البلاغ المعلّق حتى يُعتمد السعر.
  if v_status = 'pending' then
    select coalesce(points, 0) into v_points
      from public.profiles where id = v_uid;
    v_points := coalesce(v_points, 0);
  else
    insert into public.profiles (id, points) values (v_uid, 5)
    on conflict (id) do update set points = public.profiles.points + 5
    returning points into v_points;
  end if;

  return jsonb_build_object('status', v_status, 'points', v_points);
end;
$$;

-- ───────────── الصلاحيات ─────────────

revoke all on function public.submit_price(uuid, text, numeric) from public;
revoke all on function public.nearby_stations(double precision, double precision, integer, text) from public;
grant execute on function public.submit_price(uuid, text, numeric) to authenticated;
grant execute on function public.nearby_stations(double precision, double precision, integer, text) to authenticated;

-- ───────────── استيراد المحطات (مثال — استبدله ببياناتك الفعلية بعد المسح الميداني) ─────────────
-- insert into public.stations (name, brand, city, address, geom)
-- values ('اسم المحطة', 'Afriquia', 'Agadir', 'العنوان',
--         st_setsrid(st_makepoint(-9.5981, 30.4278), 4326)::geography);
--  (الترتيب: longitude ثم latitude)
