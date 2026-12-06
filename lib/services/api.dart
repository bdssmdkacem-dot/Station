import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/station.dart';

class SubmitResult {
  const SubmitResult(this.status, this.points);
  final String status; // created | confirmed | updated | pending
  final int points;
}

class Api {
  Api(this._client);
  final SupabaseClient _client;

  /// تسجيل دخول مجهول (يجب تفعيل Anonymous sign-ins في Supabase).
  Future<void> ensureSignedIn() async {
    if (_client.auth.currentSession != null) return;
    await _client.auth.signInAnonymously();
  }

  Future<List<StationPrice>> nearby({
    required double lat,
    required double lng,
    required int radiusM,
    required String fuel,
  }) async {
    final rows = await _client.rpc('nearby_stations', params: {
      'p_lat': lat,
      'p_lng': lng,
      'p_radius_m': radiusM,
      'p_fuel': fuel,
    }) as List<dynamic>;
    return rows
        .map((r) => StationPrice.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<SubmitResult> submitPrice({
    required String stationId,
    required String fuel,
    required double price,
  }) async {
    final res = await _client.rpc('submit_price', params: {
      'p_station': stationId,
      'p_fuel': fuel,
      'p_price': price,
    });
    final m = Map<String, dynamic>.from(res as Map);
    return SubmitResult(m['status'] as String, (m['points'] as num).toInt());
  }

  Future<int> myPoints() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return 0;
    final row = await _client
        .from('profiles')
        .select('points')
        .eq('id', uid)
        .maybeSingle();
    return (row?['points'] as num?)?.toInt() ?? 0;
  }
}