import 'package:material_ui/material_ui.dart';

class FuelSelector extends StatelessWidget {
  const FuelSelector({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<String>(
      segments: const [
        ButtonSegment(value: 'diesel', label: Text('غازوال')),
        ButtonSegment(value: 'essence', label: Text('بنزين')),
      ],
      selected: {value},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}