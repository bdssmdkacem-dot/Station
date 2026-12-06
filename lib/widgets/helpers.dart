import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/station.dart';

String trustLabel(Trust t) {
  switch (t) {
    case Trust.confirmed:
      return 'مؤكَّد';
    case Trust.single:
      return 'يحتاج تأكيداً';
    case Trust.stale:
      return 'سعر قديم';
    case Trust.none:
      return 'لا سعر';
  }
}

Color trustColor(Trust t, ColorScheme cs) {
  switch (t) {
    case Trust.confirmed:
      return Colors.green.shade700;
    case Trust.single:
      return Colors.orange.shade800;
    case Trust.stale:
    case Trust.none:
      return cs.outline;
  }
}

String ageText(DateTime? t) {
  if (t == null) return '';
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'الآن';
  if (d.inMinutes < 60) return 'قبل ${d.inMinutes} دقيقة';
  if (d.inHours < 24) return 'قبل ${d.inHours} ساعة';
  return 'قبل ${d.inDays} يوم';
}

String distanceText(double meters) {
  if (meters < 1000) return '${meters.round()} م';
  return '${(meters / 1000).toStringAsFixed(1)} كلم';
}

String priceText(double? p) => p == null ? '—' : '${p.toStringAsFixed(2)} DH';

String fuelLabel(String fuel) => fuel == 'diesel' ? 'غازوال' : 'بنزين';

Future<void> openDirections(
    BuildContext context, double lat, double lng) async {
  final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng');
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تعذّر فتح تطبيق الخرائط')),
    );
  }
}