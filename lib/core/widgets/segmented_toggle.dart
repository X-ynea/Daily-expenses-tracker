import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Sélecteur à pastille (Jour | Semaine | Mois…), fond carte, option choisie
/// en crème clair.
class SegmentedToggle<T> extends StatelessWidget {
  const SegmentedToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (final MapEntry(key: value, value: label) in options.entries)
            Expanded(
              child: Semantics(
                selected: value == selected,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected
                          ? Cozy.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(label, style: nunito(15, weight: 800)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
