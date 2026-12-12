import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../core/smiley_scale.dart';
import '../expenses/expense_repository.dart' show startOfDay;
import 'calendar_math.dart';

/// Teintes des cases selon le total du jour : plus c'est cher, plus c'est
/// soutenu. Le niveau suit les seuils du smiley du jour.
const heatColors = [
  Color(0xFFF3E6D3),
  Color(0xFFEEDCC2),
  Color(0xFFE6C7A4),
  Color(0xFFDDB48C),
  Color(0xFFD29E74),
];

Color heatFor(int cents) =>
    heatColors[moodFor(cents, defaultDayThresholds).index];

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarMode _mode = CalendarMode.month;
  DateTime _anchor = startOfDay(DateTime.now());

  Period get _period => Period.of(_mode, _anchor);

  void _openDay(DateTime day) {
    ref.read(selectedDayProvider.notifier).show(day);
    ref.read(homeTabProvider.notifier).select(0);
  }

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
          Row(
            children: [
              Expanded(child: Text('Calendrier', style: fraunces(32))),
              _ModeToggle(
                mode: _mode,
                onChanged: (m) => setState(() => _mode = m),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: 'Période précédente',
                onPressed: () =>
                    setState(() => _anchor = shiftAnchor(_mode, _anchor, -1)),
                icon: const Icon(Icons.chevron_left_rounded),
                color: Cozy.ink,
              ),
              Expanded(
                child: Text(
                  _periodLabel(period),
                  textAlign: TextAlign.center,
                  style: nunito(17, weight: 800),
                ),
              ),
              IconButton(
                tooltip: 'Période suivante',
                onPressed: isCurrent
                    ? null
                    : () => setState(
                        () => _anchor = shiftAnchor(_mode, _anchor, 1),
                      ),
                icon: const Icon(Icons.chevron_right_rounded),
                color: Cozy.ink,
                disabledColor: Cozy.disabled,
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_mode == CalendarMode.month)
            _MonthGrid(
              month: period.start,
              totals: totals,
              today: today,
              onTap: _openDay,
            )
          else
            _WeekList(
              period: period,
              totals: totals,
              today: today,
              onTap: _openDay,
            ),
          const SizedBox(height: 16),
          _SummaryCard(
            label: _mode == CalendarMode.month
                ? 'Total de ${DateFormat('MMMM', 'fr_FR').format(period.start)}'
                : 'Total de la semaine',
            sum: sum,
            average: sum ~/ period.elapsedDays(today),
          ),
        ],
      ),
    );
  }

  String _periodLabel(Period p) {
    if (_mode == CalendarMode.month) {
      return toBeginningOfSentenceCase(
        DateFormat('MMMM y', 'fr_FR').format(p.start),
      );
    }
    final last = p.end.subtract(const Duration(days: 1));
    final sameMonth = p.start.month == last.month;
    final from = DateFormat(sameMonth ? 'd' : 'd MMM', 'fr_FR').format(p.start);
    final to = DateFormat('d MMMM', 'fr_FR').format(last);
    return '$from – $to';
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});

  final CalendarMode mode;
  final ValueChanged<CalendarMode> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget option(CalendarMode m, String label) {
      final selected = m == mode;
      return Semantics(
        selected: selected,
        button: true,
        child: GestureDetector(
          onTap: () => onChanged(m),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Cozy.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(label, style: nunito(14, weight: 800)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(CalendarMode.week, 'Semaine'),
          option(CalendarMode.month, 'Mois'),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.totals,
    required this.today,
    required this.onTap,
  });

  final DateTime month;
  final Map<DateTime, int> totals;
  final DateTime today;
  final ValueChanged<DateTime> onTap;

  static const _weekdays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final cells = monthGrid(month);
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
          childAspectRatio: 0.72,
          children: [
            for (final day in cells)
              if (day == null)
                const SizedBox.shrink()
              else
                _DayCell(
                  day: day,
                  cents: totals[day],
                  isToday: day == today,
                  isFuture: day.isAfter(today),
                  onTap: () => onTap(day),
                ),
          ],
        ),
        const SizedBox(height: 10),
        const _HeatLegend(),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.cents,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime day;
  final int? cents;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat('EEEE d MMMM', 'fr_FR').format(day);
    final total = cents ?? 0;
    final color = isFuture ? Cozy.surface : heatFor(total);
    return Semantics(
      button: !isFuture,
      label: isFuture ? label : '$label, ${formatEuros(total)}',
      excludeSemantics: true,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isToday
              ? const BorderSide(color: Cozy.sage, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: isFuture ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${day.day}',
                  style: nunito(
                    12,
                    weight: isToday ? 800 : 700,
                    color: isToday ? Cozy.sage : Cozy.muted,
                  ),
                ),
                if (cents != null)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Text(
                        formatEurosShort(total),
                        style: nunito(13, weight: 800),
                      ),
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

class _HeatLegend extends StatelessWidget {
  const _HeatLegend();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        children: [
          Text('Moins', style: nunito(12, color: Cozy.muted)),
          const SizedBox(width: 6),
          for (final c in heatColors) ...[
            Container(
              width: 18,
              height: 12,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 4),
          ],
          const SizedBox(width: 2),
          Text('Plus', style: nunito(12, color: Cozy.muted)),
        ],
      ),
    );
  }
}

class _WeekList extends StatelessWidget {
  const _WeekList({
    required this.period,
    required this.totals,
    required this.today,
    required this.onTap,
  });

  final Period period;
  final Map<DateTime, int> totals;
  final DateTime today;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final max = totals.values.fold<int>(0, (a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final day in period.days) ...[
          _WeekRow(
            day: day,
            cents: totals[day],
            max: max,
            isToday: day == today,
            isFuture: day.isAfter(today),
            onTap: () => onTap(day),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({
    required this.day,
    required this.cents,
    required this.max,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
  });

  final DateTime day;
  final int? cents;
  final int max;
  final bool isToday;
  final bool isFuture;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = cents ?? 0;
    final ratio = max == 0 ? 0.0 : total / max;
    final name = toBeginningOfSentenceCase(
      DateFormat('E', 'fr_FR').format(day).replaceAll('.', ''),
    );
    return Material(
      color: Cozy.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isToday
            ? const BorderSide(color: Cozy.sage, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: isFuture ? null : onTap,
        child: SizedBox(
          height: 58,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: nunito(14, weight: 800)),
                      Text(
                        DateFormat('d MMM', 'fr_FR').format(day),
                        style: nunito(12, color: Cozy.muted),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: SizedBox(
                      height: 10,
                      child: Stack(
                        children: [
                          const Positioned.fill(
                            child: ColoredBox(color: Cozy.card),
                          ),
                          FractionallySizedBox(
                            widthFactor: ratio,
                            heightFactor: 1,
                            child: const DecoratedBox(
                              decoration: BoxDecoration(
                                color: Cozy.caramel,
                                borderRadius: BorderRadius.all(
                                  Radius.circular(5),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 84,
                  child: Text(
                    isFuture || cents == null ? '—' : formatEuros(total),
                    textAlign: TextAlign.right,
                    style: nunito(15, weight: 800),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.sum,
    required this.average,
  });

  final String label;
  final int sum;
  final int average;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: Cozy.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: nunito(13, weight: 700, color: Cozy.muted)),
                Text(formatEuros(sum), style: fraunces(28)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Moyenne / jour',
                style: nunito(13, weight: 700, color: Cozy.muted),
              ),
              Text(formatEuros(average), style: nunito(18, weight: 800)),
            ],
          ),
        ],
      ),
    );
  }
}
