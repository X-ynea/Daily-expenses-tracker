import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/category_gauge.dart';
import '../../core/widgets/segmented_toggle.dart';
import '../../core/widgets/smiley.dart';
import '../calendar/calendar_math.dart';
import '../calendar/period_label.dart';
import '../expenses/expense_repository.dart';
import '../quick_add/quick_add_panel.dart';

/// Répartition des dépenses par catégorie, sur un jour, une semaine ou un
/// mois. Toucher une catégorie déplie ses dépenses.
class BreakdownScreen extends ConsumerStatefulWidget {
  const BreakdownScreen({super.key});

  @override
  ConsumerState<BreakdownScreen> createState() => _BreakdownScreenState();
}

class _BreakdownScreenState extends ConsumerState<BreakdownScreen> {
  CalendarMode _mode = CalendarMode.week;
  DateTime _anchor = startOfDay(DateTime.now());
  int? _openCategory;

  void _update(VoidCallback change) => setState(() {
    change();
    _openCategory = null;
  });

  @override
  Widget build(BuildContext context) {
    final today = startOfDay(DateTime.now());
    final period = Period.of(_mode, _anchor);
    final previous = Period.of(_mode, shiftAnchor(_mode, _anchor, -1));
    final entries =
        ref.watch(rangeEntriesProvider((period.start, period.end))).value ??
        const <ExpenseEntry>[];
    final previousTotal =
        ref
            .watch(dailyTotalsProvider((previous.start, previous.end)))
            .value
            ?.values
            .fold<int>(0, (a, b) => a + b) ??
        0;
    final byCategory = totalsByCategory(entries);
    final total = byCategory.fold<int>(0, (s, t) => s + t.cents);
    final thresholds = currentExpenseThresholds(ref);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          const PageHeader(title: 'Répartition'),
          const SizedBox(height: 12),
          SegmentedToggle(
            options: const {
              CalendarMode.day: 'Jour',
              CalendarMode.week: 'Semaine',
              CalendarMode.month: 'Mois',
            },
            selected: _mode,
            onChanged: (m) => _update(() => _mode = m),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Période précédente',
                onPressed: () =>
                    _update(() => _anchor = shiftAnchor(_mode, _anchor, -1)),
                icon: const Icon(Icons.chevron_left_rounded),
                color: Cozy.ink,
              ),
              Expanded(
                child: Text(
                  periodLabel(_mode, period, today: today),
                  textAlign: TextAlign.center,
                  style: nunito(17, weight: 800),
                ),
              ),
              IconButton(
                tooltip: 'Période suivante',
                onPressed: period.contains(today)
                    ? null
                    : () => _update(
                        () => _anchor = shiftAnchor(_mode, _anchor, 1),
                      ),
                icon: const Icon(Icons.chevron_right_rounded),
                color: Cozy.ink,
                disabledColor: Cozy.disabled,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _SummaryCard(
            total: total,
            count: entries.length,
            byCategory: byCategory,
            comparison: _comparison(total, previousTotal),
          ),
          const SizedBox(height: 16),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Aucune dépense sur cette période.',
                textAlign: TextAlign.center,
                style: nunito(14, color: Cozy.muted),
              ),
            )
          else
            for (final t in byCategory) ...[
              _CategoryCard(
                total: t,
                share: t.cents / total,
                open: _openCategory == t.category.id,
                entries: [
                  for (final e in entries)
                    if (e.category.id == t.category.id) e,
                ],
                showDate: _mode != CalendarMode.day,
                thresholds: thresholds,
                onTap: () => setState(
                  () => _openCategory = _openCategory == t.category.id
                      ? null
                      : t.category.id,
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  /// « 12 % de moins que la semaine dernière », ou null s'il n'y a rien à
  /// comparer.
  String? _comparison(int total, int previousTotal) {
    if (previousTotal == 0 || total == 0) return null;
    final than = switch (_mode) {
      CalendarMode.day => 'la veille',
      CalendarMode.week => 'la semaine d’avant',
      CalendarMode.month => 'le mois d’avant',
      CalendarMode.year => 'l’année d’avant',
    };
    final pct = ((total - previousTotal) * 100 / previousTotal).round();
    if (pct == 0) return 'Autant que $than';
    return pct < 0
        ? '${-pct} % de moins que $than'
        : '$pct % de plus que $than';
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.total,
    required this.count,
    required this.byCategory,
    required this.comparison,
  });

  final int total;
  final int count;
  final List<CategoryTotal> byCategory;
  final String? comparison;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total',
                      style: nunito(13, weight: 700, color: Cozy.muted),
                    ),
                    Text(formatEuros(total), style: fraunces(36)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  count <= 1 ? '$count dépense' : '$count dépenses',
                  style: nunito(13, weight: 700, color: Cozy.muted),
                ),
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 14),
            CategoryGauge(totals: byCategory, total: total, height: 22),
          ],
          if (comparison case final text?) ...[
            const SizedBox(height: 12),
            Text(text, style: nunito(13, weight: 700, color: Cozy.muted)),
          ],
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.total,
    required this.share,
    required this.open,
    required this.entries,
    required this.showDate,
    required this.thresholds,
    required this.onTap,
  });

  final CategoryTotal total;
  final double share;
  final bool open;
  final List<ExpenseEntry> entries;
  final bool showDate;
  final List<int> thresholds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(total.category.color);
    final pct = (share * 100).round();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: Cozy.softShadow(),
      ),
      child: Material(
        color: Cozy.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Semantics(
              button: true,
              expanded: open,
              label:
                  '${total.category.name}, $pct %, '
                  '${formatEuros(total.cents)}',
              excludeSemantics: true,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ColorDot(color: color, size: 12),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              total.category.name,
                              style: nunito(15, weight: 800),
                            ),
                          ),
                          Text(
                            '${pct < 1 ? '<1' : pct} %',
                            style: nunito(13, weight: 700, color: Cozy.muted),
                          ),
                          SizedBox(
                            width: 92,
                            child: Text(
                              formatEuros(total.cents),
                              textAlign: TextAlign.right,
                              style: nunito(15, weight: 800),
                            ),
                          ),
                          AnimatedRotation(
                            turns: open ? 0.5 : 0,
                            duration: const Duration(milliseconds: 180),
                            child: const Icon(
                              Icons.expand_more_rounded,
                              size: 20,
                              color: Cozy.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: share,
                          minHeight: 6,
                          backgroundColor: Cozy.card,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: open
                  ? Column(
                      children: [
                        for (final e in entries)
                          _ExpenseRow(
                            entry: e,
                            showDate: showDate,
                            thresholds: thresholds,
                          ),
                        const SizedBox(height: 6),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}

/// Une dépense dans une catégorie dépliée. Toucher pour la modifier.
class _ExpenseRow extends StatelessWidget {
  const _ExpenseRow({
    required this.entry,
    required this.showDate,
    required this.thresholds,
  });

  final ExpenseEntry entry;
  final bool showDate;
  final List<int> thresholds;

  @override
  Widget build(BuildContext context) {
    final e = entry.expense;
    final when = DateFormat(
      showDate ? 'EEE d · HH:mm' : 'HH:mm',
      'fr_FR',
    ).format(e.createdAt);
    return InkWell(
      onTap: () => showQuickAdd(context, editing: entry),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Smiley(mood: moodFor(e.amountCents, thresholds), size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    e.reason.isEmpty ? 'Sans raison' : e.reason,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: nunito(14, weight: 700),
                  ),
                  Text(when, style: nunito(12, color: Cozy.muted)),
                ],
              ),
            ),
            Text(formatEuros(e.amountCents), style: nunito(14, weight: 800)),
            const SizedBox(width: 20),
          ],
        ),
      ),
    );
  }
}
