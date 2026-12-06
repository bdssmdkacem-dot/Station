import 'package:material_ui/material_ui.dart';

import '../models/station.dart';
import 'helpers.dart';

class StationTile extends StatelessWidget {
  const StationTile({
    super.key,
    required this.station,
    this.saving,
    this.highlight = false,
  });

  final StationPrice station;
  final double? saving;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final s = station;
    final subtitle = [
      if (s.brand != null && s.brand!.isNotEmpty) s.brand!,
      distanceText(s.distanceM),
      if (s.reportedAt != null) ageText(s.reportedAt),
    ].join(' · ');

    return Card(
      color: highlight ? cs.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: tt.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: tt.bodySmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        trustLabel(s.trust) +
                            (s.trust == Trust.confirmed && s.confirmations > 1
                                ? ' (${s.confirmations})'
                                : ''),
                        style: tt.labelMedium
                            ?.copyWith(color: trustColor(s.trust, cs)),
                      ),
                      if (saving != null && saving! > 0.005)
                        Text('توفير ${saving!.toStringAsFixed(1)} DH',
                            style: tt.labelMedium?.copyWith(
                                color: Colors.green.shade800,
                                fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(priceText(s.price),
                    style: tt.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: s.trust == Trust.stale ? cs.outline : null)),
                IconButton(
                  tooltip: 'ابدأ الطريق',
                  icon: const Icon(Icons.directions),
                  onPressed: () => openDirections(context, s.lat, s.lng),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}