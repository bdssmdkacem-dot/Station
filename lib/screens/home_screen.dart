import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../widgets/fuel_selector.dart';
import '../widgets/helpers.dart';
import '../widgets/station_tile.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final best = state.best;
        final ref = state.reference;
        final nearest = state.stations.take(3).toList();

        return Scaffold(
          appBar: AppBar(title: const Text('أرخص محطة')),
          body: RefreshIndicator(
            onRefresh: state.refresh,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FuelSelector(value: state.fuel, onChanged: state.setFuel),
                ),
                const SizedBox(height: 12),
                if (state.locationIsFallback)
                  const _Notice(
                      'لم نحصل على موقعك، فنعرض المحطات حول وسط أكادير. فعّل الموقع لنتائج أدق.'),
                if (state.error != null) _Notice(state.error!, isError: true),
                if (state.loading && state.stations.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                if (!state.loading && state.stations.isEmpty && state.error == null)
                  const _Notice(
                      'لا توجد محطات في نطاق 15 كلم. ستظهر المحطات هنا عندما تُضاف إلى القاعدة.'),
                if (best != null) ...[
                  Text('الأفضل لك الآن',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  StationTile(
                    station: best,
                    saving: state.savingFor(best),
                    highlight: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      identical(best, ref)
                          ? 'لا توجد محطة أوفر من الأقرب بعد احتساب كلفة الذهاب.'
                          : 'التوفير محسوب لتعبئة ${fuelLabel(state.fuel)} بـ 30 لتراً بعد خصم كلفة المسافة الإضافية.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ] else if (state.stations.isNotEmpty)
                  const _Notice(
                      'لا توجد أسعار حديثة لهذا الوقود قرب موقعك. أضف سعراً من تبويب «تحديث السعر».'),
                if (nearest.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('الأقرب إليك',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  for (final s in nearest)
                    StationTile(station: s, saving: state.savingFor(s)),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.isError = false});
  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? cs.errorContainer : cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}