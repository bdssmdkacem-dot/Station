import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../logic/savings.dart';
import '../models/station.dart';
import '../services/api.dart';

class AppState extends ChangeNotifier {
  AppState(this.api, this.prefs)
      : fuel = prefs.getString('fuel') ?? 'diesel',
        consumption =
            prefs.getDouble('consumption') ?? Config.defaultConsumptionL100;

  final Api api;
  final SharedPreferences prefs;

  String fuel; // diesel | essence
  double consumption; // لتر / 100 كلم

  double lat = Config.defaultLat;
  double lng = Config.defaultLng;
  bool locationIsFallback = true;

  List<StationPrice> stations = const [];
  bool loading = false;
  String? error;
  int points = 0;

  Future<void> init() async {
    try {
      await api.ensureSignedIn();
    } catch (_) {
      error = 'تعذّر تسجيل الدخول. تحقق من الاتصال بالإنترنت.';
    }
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _locate();
      stations = await api.nearby(
        lat: lat,
        lng: lng,
        radiusM: Config.searchRadiusMeters,
        fuel: fuel,
      );
      points = await api.myPoints();
    } catch (e) {
      error = 'تعذّر تحميل المحطات. تحقق من الاتصال وحاول مجدداً.';
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> _locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        locationIsFallback = true;
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        locationIsFallback = true;
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      lat = pos.latitude;
      lng = pos.longitude;
      locationIsFallback = false;
    } catch (_) {
      locationIsFallback = true;
    }
  }

  Future<void> setFuel(String value) async {
    if (value == fuel) return;
    fuel = value;
    await prefs.setString('fuel', value);
    await refresh();
  }

  Future<void> setConsumption(double value) async {
    consumption = value;
    await prefs.setDouble('consumption', value);
    notifyListeners();
  }

  // ───────────── منطق الترشيح ─────────────

  /// المحطات الصالحة للترشيح، من الأقرب.
  List<StationPrice> get usable {
    final list = stations.where((s) => s.isUsable).toList()
      ..sort((a, b) => a.distanceM.compareTo(b.distanceM));
    return list;
  }

  /// المحطة المرجعية: أقرب محطة لها سعر صالح.
  StationPrice? get reference => usable.isEmpty ? null : usable.first;

  /// التوفير الصافي مقارنةً بالمرجع، أو null إذا لا يوجد سعر/مرجع.
  double? savingFor(StationPrice s) {
    final ref = reference;
    if (ref == null || s.price == null || ref.price == null) return null;
    return netSaving(
      refPrice: ref.price!,
      price: s.price!,
      liters: Config.fillLiters,
      refDistanceM: ref.distanceM,
      distanceM: s.distanceM,
      consumptionL100: consumption,
    );
  }

  /// أفضل محطة: الأعلى توفيراً صافياً، وإن لم تتفوق أي محطة فالمرجع.
  StationPrice? get best {
    final ref = reference;
    if (ref == null) return null;
    StationPrice winner = ref;
    double top = 0;
    for (final s in usable) {
      final v = savingFor(s) ?? double.negativeInfinity;
      if (v > top) {
        top = v;
        winner = s;
      }
    }
    return winner;
  }
}