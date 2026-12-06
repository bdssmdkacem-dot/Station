import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final tt = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: const Text('حسابي')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.stars),
                  title: const Text('نقاط المساهمة'),
                  subtitle: const Text('5 نقاط عن كل سعر ترسله أو تؤكده'),
                  trailing: Text('${state.points}',
                      style: tt.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(height: 16),
              Text('سيارتي', style: tt.titleMedium),
              const SizedBox(height: 8),
              Text(
                'استهلاك سيارتك: ${state.consumption.toStringAsFixed(1)} لتر / 100 كلم',
              ),
              Slider(
                min: 3,
                max: 15,
                divisions: 24,
                value: state.consumption.clamp(3, 15).toDouble(),
                label: state.consumption.toStringAsFixed(1),
                onChanged: state.setConsumption,
              ),
              Text(
                'يُستعمل هذا الرقم لحساب كلفة الذهاب إلى محطة أبعد. تجده في دليل سيارتك أو احسبه من آخر تعبئة.',
                style: tt.bodySmall,
              ),
              const SizedBox(height: 24),
              Text('الخصوصية', style: tt.titleMedium),
              const SizedBox(height: 8),
              Text(
                'نستعمل موقعك فقط أثناء استعمال التطبيق للعثور على المحطات القريبة. لا نتتبعك في الخلفية.',
                style: tt.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}