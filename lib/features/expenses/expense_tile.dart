import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/db/database.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';
import '../quick_add/quick_add_panel.dart';
import 'category_picker.dart';
import 'expense_repository.dart';

/// Une dépense : toucher pour la modifier (ou la supprimer), toucher le
/// badge pour corriger la catégorie.
class ExpenseTile extends ConsumerWidget {
  const ExpenseTile({super.key, required this.entry, required this.thresholds});

  final ExpenseEntry entry;
  final List<int> thresholds;

  Future<void> _changeCategory(BuildContext context, WidgetRef ref) async {
    final picked = await showCategoryPicker(
      context,
      currentId: entry.category.id,
    );
    if (picked == null || picked.id == entry.category.id) return;
    await ref
        .read(expenseRepositoryProvider)
        .setCategory(entry.expense.id, picked.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry.expense;
    final tile = Material(
      color: Cozy.surface,
      borderRadius: BorderRadius.circular(Cozy.radiusItem),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showQuickAdd(context, editing: entry),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Smiley(mood: moodFor(e.amountCents, thresholds)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.reason.isEmpty ? 'Sans raison' : e.reason,
                      style: nunito(15, weight: 800),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        _CategoryChip(
                          category: entry.category,
                          onTap: () => _changeCategory(context, ref),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat.Hm('fr_FR').format(e.createdAt),
                          style: nunito(12, color: Cozy.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(formatEuros(e.amountCents), style: nunito(16, weight: 800)),
            ],
          ),
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Cozy.radiusItem),
        boxShadow: Cozy.softShadow(),
      ),
      child: tile,
    );
  }
}

/// Le badge de catégorie : le toucher permet de la corriger.
class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Catégorie ${category.name}, toucher pour changer',
      excludeSemantics: true,
      child: Material(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Text(category.name, style: nunito(12, weight: 700)),
          ),
        ),
      ),
    );
  }
}
