import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../../core/widgets/smiley.dart';
import '../expenses/expense_repository.dart' show startOfDay;
import '../expenses/expense_tile.dart';
import 'calendar_math.dart';

/// Calendrier : semaine (une ligne de cases), mois (grille), année (12 mois).
/// Les cases montrent un smiley ; toucher un jour affiche en dessous son
/// total et ses dépenses, toucher un mois ouvre ce mois.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarMode _mode = CalendarMode.month;
  DateTime _anchor = startOfDay(DateTime.now());

  /// Le jour dont on montre le détail (null : aucun).
  DateTime? _selected = startOfDay(DateTime.now());

  Period get _period => Period.of(_mode, _anchor);

  /// Après un changement de période : aujourd'hui s'il en fait partie,
  /// sinon rien de sélectionné.
  void _resetSelection() {
    final today = startOfDay(DateTime.now());
    _selected = _mode != CalendarMode.year && _period.contains(today)
        ? today
        : null;
  }

  void _setMode(CalendarMode mode) => setState(() {
    _mode = mode;
    final selected = _selected;
    if (selected != null && mode != CalendarMode.year) {
      // On garde le jour sélectionné et on affiche sa semaine / son mois.
      _anchor = selected;
    } else {
      _resetSelection();
    }
  });

  void _shift(int delta) => setState(() {
    _anchor = shiftAnchor(_mode, _anchor, delta);
    _resetSelection();
  });

  void _openMonth(DateTime month) => setState(() {
    _mode = CalendarMode.month;
    _anchor = month;
    _resetSelection();
  });

  @override
  Widget build(BuildContext context) {
    final today = startOfDay(DateTime.now());
    final period = _period;
    final totals =
        ref.watch(dailyTotalsProvider((period.start, period.end))).value ??
        const <DateTime, int>{};
    final sum = totals.values.fold<int>(0, (a, b) => a + b);
    final isCurrent = period.contains(today);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
        children: [
          Text('Calendrier', style: fraunces(32)),
          const SizedBox(height: 12),
          _ModeToggle(mode: _mode, onChanged: _setMode),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Période précédente',
                onPressed: () => _shift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                color: Cozy.ink,
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      _periodLabel(period),
                      textAlign: TextAlign.center,
                      style: nunito(17, weight: 800),
                    ),
                    Text(
                      '${formatEuros(sum)} · '
                      '${formatEuros(sum ~/ period.elapsedDays(today))} / jour',
                      textAlign: TextAlign.center,
                      style: nunito(13, weight: 600, color: Cozy.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Période suivante',
                onPressed: isCurrent ? null : () => _shift(1),
                icon: const Icon(Icons.chevron_right_rounded),
                color: Cozy.ink,
                disabledColor: Cozy.disabled,
              ),
            ],
          ),
          const SizedBox(height: 10),
          switch (_mode) {
            CalendarMode.year => _YearGrid(
              year: period.start.year,
              monthTotals: sumByMonth(totals),
              today: today,
              onTap: _openMonth,
            ),
            _ => _DayGrid(
              cells: _mode == CalendarMode.week
                  ? period.days
                  : monthGrid(period.start),
              totals: totals,
              today: today,
              selected: _selected,
              onTap: (day) => setState(() => _selected = day),
            ),
          },
          if (_mode != CalendarMode.year) ...[
            const SizedBox(height: 22),
            if (_selected case final day?)
              _DayDetail(day: day)
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'Touche un jour pour voir ses dépenses.',
                  textAlign: TextAlign.center,
                  style: nunito(14, color: Cozy.muted),
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _periodLabel(Period p) {
    switch (_mode) {
      case CalendarMode.year:
        return '${p.start.year}';
      case CalendarMode.month:
        return toBeginningOfSentenceCase(
          DateFormat('MMMM y', 'fr_FR').format(p.start),
        );
      case CalendarMode.week:
        final last = p.end.subtract(const Duration(days: 1));
        final sameMonth = p.start.month == last.month;
        final from = DateFormat(
          sameMonth ? 'd' : 'd MMM',
          'fr_FR',
        ).format(p.start);
        return '$from – ${DateFormat('d MMMM', 'fr_FR').format(last)}';
    }
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final CalendarMode mode;
  final ValueChanged<CalendarMode> onChanged;

  static const _labels = {
    CalendarMode.week: 'Semaine',
    CalendarMode.month: 'Mois',
    CalendarMode.year: 'Année',
  };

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
          for (final MapEntry(key: m, value: label) in _labels.entries)
            Expanded(
              child: Semantics(
                selected: m == mode,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(m),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m == mode ? Cozy.surface : Colors.transparent,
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

/// Grille de jours (une ligne pour la semaine, plusieurs pour le mois).
class _DayGrid extends StatelessWidget {
  const _DayGrid({
    required this.cells,
    required this.totals,
    required this.today,
    required this.selected,
    required this.onTap,
  });

  final List<DateTime?> cells;
  final Map<DateTime, int> totals;
  final DateTime today;
  final DateTime? selected;
  final ValueChanged<DateTime> onTap;

  static const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            for (final d in _weekdays)
              Expanded(
                child: Text(
                  d,
                  textAlign: TextAlign.center,
                  style: nunito(12, weight: 800, color: Cozy.muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: 0.78,
          children: [
            for (final day in cells)
              if (day == null)
                const SizedBox.shrink()
              else
                _DayCell(
                  day: day,
                  cents: totals[day],
                  isToday: day == today,
                  isSelected: day == selected,
                  isFuture: day.isAfter(today),
                  onTap: () => onTap(day),
                ),
          ],
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.cents,
    required this.isToday,
    required this.isSelected,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime day;
  final int? cents;
  final bool isToday;
  final bool isSelected;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('EEEE d MMMM', 'fr_FR').format(day);
    final total = cents;
    return Semantics(
      button: !isFuture,
      selected: isSelected,
      label: total == null ? label : '$label, ${formatEuros(total)}',
      excludeSemantics: true,
      child: Material(
        color: isFuture
            ? Colors.transparent
            : isSelected
            ? Cozy.card
            : Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isSelected
              ? const BorderSide(color: Cozy.sage, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isFuture ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${day.day}',
                  style: nunito(
                    12,
                    weight: isToday ? 900 : 700,
                    color: isToday
                        ? Cozy.sage
                        : isFuture
                        ? Cozy.disabled
                        : Cozy.muted,
                  ),
                ),
                if (total != null)
                  Smiley(mood: moodFor(total, defaultDayThresholds), size: 26)
                else
                  const SizedBox(height: 26),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Vue année : 12 mois, chacun avec le smiley de son total.
class _YearGrid extends StatelessWidget {
  const _YearGrid({
    required this.year,
    required this.monthTotals,
    required this.today,
    required this.onTap,
  });

  final int year;
  final Map<DateTime, int> monthTotals;
  final DateTime today;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final currentMonth = DateTime(today.year, today.month);
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.95,
      children: [
        for (var m = 1; m <= 12; m++)
          _MonthCell(
            month: DateTime(year, m),
            cents: monthTotals[DateTime(year, m)],
            isCurrent: DateTime(year, m) == currentMonth,
            isFuture: DateTime(year, m).isAfter(currentMonth),
            onTap: () => onTap(DateTime(year, m)),
          ),
      ],
    );
  }
}

class _MonthCell extends StatelessWidget {
  const _MonthCell({
    required this.month,
    required this.cents,
    required this.isCurrent,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime month;
  final int? cents;
  final bool isCurrent;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = toBeginningOfSentenceCase(
      DateFormat('MMMM', 'fr_FR').format(month),
    );
    final total = cents;
    return Semantics(
      button: !isFuture,
      label: total == null ? name : '$name, ${formatEuros(total)}',
      excludeSemantics: true,
      child: Material(
        color: isFuture ? Colors.transparent : Cozy.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isCurrent
              ? const BorderSide(color: Cozy.sage, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: isFuture ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Text(
                  name,
                  style: nunito(
                    14,
                    weight: 800,
                    color: isCurrent
                        ? Cozy.sage
                        : isFuture
                        ? Cozy.disabled
                        : Cozy.ink,
                  ),
                ),
                if (total != null)
                  Smiley(mood: moodFor(total, defaultMonthThresholds), size: 40)
                else
                  const SizedBox(height: 40),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    total == null ? ' ' : formatEurosShort(total),
                    style: nunito(13, weight: 700, color: Cozy.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Le détail d'un jour, sous la grille : date, total et dépenses.
class _DayDetail extends ConsumerWidget {
  const _DayDetail({required this.day});

  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(dayEntriesProvider(day)).value ?? const [];
    final thresholds = currentExpenseThresholds(ref);
    final total = entries.fold<int>(0, (s, e) => s + e.expense.amountCents);
    final title = toBeginningOfSentenceCase(
      DateFormat('EEEE d MMMM', 'fr_FR').format(day),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: fraunces(20))),
            Text(formatEuros(total), style: nunito(18, weight: 800)),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Aucune dépense ce jour-là.',
              textAlign: TextAlign.center,
              style: nunito(14, color: Cozy.muted),
            ),
          )
        else
          for (final entry in entries) ...[
            ExpenseTile(entry: entry, thresholds: thresholds),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
