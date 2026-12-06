/// إعدادات التطبيق. المفاتيح تُمرَّر عند التشغيل عبر --dart-define ولا تُكتب في الكود.
class Config {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  /// مركز أكادير (يُستعمل إذا تعذّر تحديد موقع المستخدم).
  static const defaultLat = 30.4278;
  static const defaultLng = -9.5981;

  /// نطاق البحث عن المحطات بالأمتار.
  static const searchRadiusMeters = 15000;

  /// كمية التعبئة المفترضة لحساب التوفير (لتر).
  static const fillLiters = 30.0;

  /// بعد هذه المدة يُعتبر السعر قديماً (يجب أن تطابق قاعدة البيانات).
  static const staleAfterHours = 72;

  static const defaultConsumptionL100 = 6.5;
}