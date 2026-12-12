import 'package:intl/intl.dart';

import 'calendar_math.dart';

/// Le titre d'une période : « Aujourd'hui », « 30 nov. – 6 décembre »,
/// « Décembre 2026 », « 2026 ».
String periodLabel(CalendarMode mode, Period p, {DateTime? today}) {
  switch (mode) {
    case CalendarMode.day:
      final t = today ?? DateTime.now();
      final todayStart = DateTime(t.year, t.month, t.day);
      if (p.start == todayStart) return "Aujourd'hui";
      if (p.start == DateTime(t.year, t.month, t.day - 1)) return 'Hier';
      return toBeginningOfSentenceCase(
        DateFormat(
          p.start.year == t.year ? 'EEEE d MMMM' : 'EEEE d MMMM y',
          'fr_FR',
        ).format(p.start),
      );
    case CalendarMode.week:
      final last = DateTime(p.end.year, p.end.month, p.end.day - 1);
      final sameMonth = p.start.month == last.month;
      final from = DateFormat(
        sameMonth ? 'd' : 'd MMM',
        'fr_FR',
      ).format(p.start);
      return '$from – ${DateFormat('d MMMM', 'fr_FR').format(last)}';
    case CalendarMode.month:
      return toBeginningOfSentenceCase(
        DateFormat('MMMM y', 'fr_FR').format(p.start),
      );
    case CalendarMode.year:
      return '${p.start.year}';
  }
}
