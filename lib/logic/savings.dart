import 'dart:math' as math;

/// التوفير الصافي (DH) عند الذهاب إلى محطة بدل المحطة المرجعية (الأقرب).
///
/// التوفير = (سعر المرجع − سعر المحطة) × الكمية − كلفة الكيلومترات الإضافية.
/// الكيلومترات الإضافية تُقدَّر بذهاب وعودة: 2 × (مسافة المحطة − مسافة المرجع)،
/// ولا تقل عن الصفر. المسافة هنا خط مستقيم، وهي تقدير أولي (التوجيه الفعلي لاحقاً).
double netSaving({
  required double refPrice,
  required double price,
  required double liters,
  required double refDistanceM,
  required double distanceM,
  required double consumptionL100,
}) {
  final extraKm = math.max(0.0, 2 * (distanceM - refDistanceM) / 1000);
  final extraFuelCost = extraKm * consumptionL100 / 100 * price;
  return (refPrice - price) * liters - extraFuelCost;
}
