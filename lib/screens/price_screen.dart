import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../state/app_state.dart';
import '../widgets/fuel_selector.dart';
import '../widgets/helpers.dart';

class PriceScreen extends StatefulWidget {
  const PriceScreen({super.key, required this.state});
  final AppState state;

  @override
  State<PriceScreen> createState() => _PriceScreenState();
}

class _PriceScreenState extends State<PriceScreen> {
  final _controller = TextEditingController();
  String? _stationId;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _errorMessage(Object e) {
    final text = e is PostgrestException ? e.message : e.toString();
    if (text.contains('too_soon')) {
      return 'أضفت سعراً لهذه المحطة والوقود منذ أقل من ساعة.';
    }
    if (text.contains('rate_limit')) {
      return 'وصلت إلى الحد اليومي للبلاغات. حاول غداً.';
    }
    if (text.contains('bad_price')) return 'السعر خارج المجال المعقول (5–30 DH).';
    return 'تعذّر إرسال السعر. تحقق من الاتصال وحاول مجدداً.';
  }

  Future<void> _submit() async {
    final st = widget.state;
    final price = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    final messenger = ScaffoldMessenger.of(context);

    if (_stationId == null) {
      messenger.showSnackBar(const SnackBar(content: Text('اختر المحطة أولاً')));
      return;
    }
    if (price == null || price < 5 || price > 30) {
      messenger.showSnackBar(
          const SnackBar(content: Text('أدخل سعراً صحيحاً بين 5 و30 DH')));
      return;
    }

    setState(() => _busy = true);
    try {
      final res = await st.api.submitPrice(
        stationId: _stationId!,
        fuel: st.fuel,
        price: price,
      );
      final msg = switch (res.status) {
        'pending' =>
          'استلمنا بلاغك. السعر يختلف كثيراً عن المؤكَّد، وسيُعتمد عند تأكيد مستخدم آخر.',
        'confirmed' => 'شكراً! أكّدت سعراً موجوداً. +5 نقاط',
        _ => 'شكراً! تم تحديث السعر. +5 نقاط',
      };
      messenger.showSnackBar(SnackBar(content: Text(msg)));
      _controller.clear();
      await st.refresh();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(_errorMessage(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.state;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        // نعرض أقرب 30 محطة للاختيار
        final options = st.stations.take(30).toList();
        if (_stationId != null && !options.any((s) => s.id == _stationId)) {
          _stationId = null;
        }
        return Scaffold(
          appBar: AppBar(title: const Text('تحديث السعر')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('شفت السعر في محطة؟ شاركه في 10 ثوانٍ وساعد غيرك.'),
              const SizedBox(height: 16),
              FuelSelector(value: st.fuel, onChanged: st.setFuel),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                // ignore: deprecated_member_use
                value: _stationId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'المحطة',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final s in options)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text('${s.name} · ${distanceText(s.distanceM)}',
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (v) => setState(() => _stationId = v),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'سعر ${fuelLabel(st.fuel)} (DH لكل لتر)',
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy ? null : _submit,
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: const Text('إرسال السعر'),
              ),
              const SizedBox(height: 12),
              Text(
                'لا ترسل إلا السعر الذي رأيته فعلاً. البلاغات الكاذبة تُحظر.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}