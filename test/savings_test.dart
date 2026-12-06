import 'package:flutter_test/flutter_test.dart';
import 'package:station_plus/logic/savings.dart';

void main() {
  test('التوفير الصافي: محطة أرخص بـ 0.30 وأبعد بـ 2 كلم', () {
    // (13.00 - 12.70) × 30 = 9.00
    // كلم إضافية = 2 × (3000 - 1000) / 1000 = 4 كلم
    // كلفة الكلم الإضافية = 4 × 6 / 100 × 12.70 = 3.048
    final s = netSaving(
      refPrice: 13.00,
      price: 12.70,
      liters: 30,
      refDistanceM: 1000,
      distanceM: 3000,
      consumptionL100: 6,
    );
    expect(s, closeTo(5.952, 0.001));
  });

  test('لا عقوبة مسافة إذا كانت المحطة أقرب من المرجع', () {
    final s = netSaving(
      refPrice: 13.00,
      price: 12.80,
      liters: 30,
      refDistanceM: 3000,
      distanceM: 1000,
      consumptionL100: 6,
    );
    expect(s, closeTo(6.0, 0.001));
  });

  test('محطة أرخص قليلاً لكنها بعيدة جداً تعطي توفيراً سالباً', () {
    final s = netSaving(
      refPrice: 13.00,
      price: 12.95,
      liters: 30,
      refDistanceM: 500,
      distanceM: 12500,
      consumptionL100: 8,
    );
    expect(s, lessThan(0));
  });
}
