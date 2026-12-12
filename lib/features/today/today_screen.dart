import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';
import '../../core/db/database.dart';
import '../../core/widgets/swipe_actions.dart';
import '../expenses/category_picker.dart';
import '../expenses/expense_repository.dart';
import '../quick_add/quick_add_panel.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final day = ref.watch(selectedDayProvider);
    final expenses = ref.watch(dayExpensesProvider);
    final thresholds = currentExpenseThresholds(ref);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          _Header(day: day),
          const SizedBox(height: 18),
          switch (expenses) {
            AsyncData(:final value) => _DayContent(
              entries: value,
              thresholds: thresholds,
            ),
            AsyncError(:final error) => Text('Erreur : $error'),
            _ => const Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(
                child: CircularProgressIndicator(color: Cozy.caramel),
              ),
            ),
          },
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = startOfDay(DateTime.now());
    final isToday = day == today;
    final isYesterday = day == today.subtract(const Duration(days: 1));
    final dateLabel = toBeginningOfSentenceCase(
      DateFormat('EEEE d MMMM', 'fr_FR').format(day),
    );
    final title = isToday
        ? "Aujourd'hui"
        : isYesterday
        ? 'Hier'
        : DateFormat('d MMMM', 'fr_FR').format(day);
    final notifier = ref.read(selectedDayProvider.notifier);

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: isToday ? null : notifier.today,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateLabel,
                  style: nunito(14, weight: 600, color: Cozy.muted),
                ),
                Text(title, style: fraunces(32)),
              ],
            ),
          ),
        ),
        _RoundButton(
          icon: Icons.chevron_left_rounded,
          tooltip: 'Jour précédent',
          onPressed: notifier.previous,
        ),
        const SizedBox(width: 8),
        _RoundButton(
          icon: Icons.chevron_right_rounded,
          tooltip: 'Jour suivant',
          onPressed: isToday ? null : notifier.next,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: Cozy.card,
        foregroundColor: Cozy.ink,
        disabledBackgroundColor: Cozy.card,
        disabledForegroundColor: Cozy.disabled,
        fixedSize: const Size(44, 44),
      ),
    );
  }
}

class _DayContent extends StatelessWidget {
  const _DayContent({required this.entries, required this.thresholds});

  final List<ExpenseEntry> entries;
  final List<int> thresholds;

  @override
  Widget build(BuildContext context) {
    final total = entries.fold<int>(0, (s, e) => s + e.expense.amountCents);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TotalCard(entries: entries, total: total),
        const SizedBox(height: 18),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(child: Text('Dépenses', style: nunito(18, weight: 800))),
            if (entries.isNotEmpty) ...[
              const Icon(Icons.arrow_back_rounded, size: 14, color: Cozy.muted),
              const SizedBox(width: 4),
              Text(
                'Glisser pour modifier',
                style: nunito(13, color: Cozy.muted),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          const _EmptyDay()
        else
          for (final entry in entries) ...[
            _ExpenseTile(entry: entry, thresholds: thresholds),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.entries, required this.total});

  final List<ExpenseEntry> entries;
  final int total;

  @override
  Widget build(BuildContext context) {
    final byCategory = totalsByCategory(entries);
    final count = entries.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(Cozy.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL DU JOUR',
                      style: nunito(
                        13,
                        weight: 700,
                        color: Cozy.muted,
                      ).copyWith(letterSpacing: 0.8),
                    ),
                    Text(formatEuros(total), style: fraunces(40)),
                    Text(
                      count == 0
                          ? 'Aucune dépense'
                          : '$count dépense${count > 1 ? 's' : ''}',
                      style: nunito(14, color: Cozy.muted),
                    ),
                  ],
                ),
              ),
              Smiley(mood: moodFor(total, defaultDayThresholds), size: 64),
            ],
          ),
          if (byCategory.isNotEmpty) ...[
            const SizedBox(height: 14),
            _CategoryGauge(totals: byCategory, total: total),
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final t in byCategory)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Dot(color: Color(t.category.color)),
                      const SizedBox(width: 6),
                      Text(
                        '${t.category.name} · ${formatEuros(t.cents)}',
                        style: nunito(13, weight: 600),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Jauge horizontale découpée par catégorie.
class _CategoryGauge extends StatelessWidget {
  const _CategoryGauge({required this.totals, required this.total});

  final List<CategoryTotal> totals;
  final int total;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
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
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _ExpenseTile extends ConsumerWidget {
  const _ExpenseTile({required this.entry, required this.thresholds});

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

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(expenseRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await repo.deleteExpense(entry.expense.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Cozy.ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Text(
            '« ${removed.reason.isEmpty ? 'Sans raison' : removed.reason} » supprimée',
            style: nunito(14, weight: 700, color: Cozy.onSage),
          ),
          action: SnackBarAction(
            label: 'Annuler',
            textColor: Cozy.caramel,
            onPressed: () => repo.restoreExpense(removed),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = entry.expense;
    final tile = SwipeActions(
      borderRadius: Cozy.radiusItem,
      actions: [
        SwipeAction(
          label: 'Modifier',
          icon: Icons.edit_outlined,
          background: Cozy.caramel,
          foreground: Cozy.inkDeep,
          onTap: () => showQuickAdd(context, editing: entry),
        ),
        SwipeAction(
          label: 'Supprimer',
          icon: Icons.delete_outline_rounded,
          background: Cozy.danger,
          foreground: Cozy.surface,
          onTap: () => _delete(context, ref),
        ),
      ],
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Cozy.surface,
          borderRadius: BorderRadius.circular(Cozy.radiusItem),
        ),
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

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          const Smiley(mood: Mood.ravi, size: 56),
          const SizedBox(height: 12),
          Text('Rien dépensé pour l\'instant', style: nunito(16, weight: 800)),
          const SizedBox(height: 4),
          Text(
            'Touche le + pour ajouter une dépense.',
            style: nunito(14, color: Cozy.muted),
          ),
        ],
      ),
    );
  }
}
