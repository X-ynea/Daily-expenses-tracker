import 'package:material_ui/material_ui.dart';

import '../../features/expenses/expense_repository.dart' show CategoryTotal;

/// Jauge horizontale découpée par catégorie.
class CategoryGauge extends StatelessWidget {
  const CategoryGauge({
    super.key,
    required this.totals,
    required this.total,
    this.height = 14,
  });

  final List<CategoryTotal> totals;
  final int total;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, t) in totals.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              // Au moins 1 pour qu'une toute petite dépense reste visible.
              flex: (t.cents * 1000 ~/ total).clamp(1, 1000),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(t.category.color),
                  borderRadius: BorderRadius.circular(height / 2.8),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Petite pastille de couleur d'une catégorie.
class ColorDot extends StatelessWidget {
  const ColorDot({super.key, required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
