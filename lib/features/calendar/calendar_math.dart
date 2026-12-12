/// Calculs de dates du calendrier (semaines du lundi au dimanche).
library;

import '../expenses/expense_repository.dart' show startOfDay;

enum CalendarMode { day, week, month, year }

/// Une période affichée : [start] inclus, [end] exclu.
class Period {
  const Period(this.start, this.end);

  /// La semaine (lundi → dimanche) qui contient [day].
  factory Period.weekOf(DateTime day) {
    final d = startOfDay(day);
    final monday = DateTime(d.year, d.month, d.day - (d.weekday - 1));
    return Period(monday, DateTime(monday.year, monday.month, monday.day + 7));
  }

  /// Le mois qui contient [day].
  factory Period.monthOf(DateTime day) =>
      Period(DateTime(day.year, day.month), DateTime(day.year, day.month + 1));

  /// L'année qui contient [day].
  factory Period.yearOf(DateTime day) =>
      Period(DateTime(day.year), DateTime(day.year + 1));

  /// Le jour [day] seul.
  factory Period.dayOf(DateTime day) {
    final d = startOfDay(day);
    return Period(d, DateTime(d.year, d.month, d.day + 1));
  }

  factory Period.of(CalendarMode mode, DateTime day) => switch (mode) {
    CalendarMode.day => Period.dayOf(day),
    CalendarMode.week => Period.weekOf(day),
    CalendarMode.month => Period.monthOf(day),
    CalendarMode.year => Period.yearOf(day),
  };

  final DateTime start;
  final DateTime end;

  /// Les jours de la période, dans l'ordre. (On construit chaque date avec
  /// DateTime(y, m, d) pour ne pas être piégé par les changements d'heure.)
  List<DateTime> get days => [
    for (
      var d = start;
      d.isBefore(end);
      d = DateTime(d.year, d.month, d.day + 1)
    )
      d,
  ];

  bool contains(DateTime day) => !day.isBefore(start) && day.isBefore(end);

  /// Nombre de jours déjà commencés (au plus la durée de la période),
  /// pour la moyenne par jour. Au moins 1.
  int elapsedDays(DateTime today) {
    final t = startOfDay(today);
    final count = days.where((d) => !d.isAfter(t)).length;
    return count == 0 ? 1 : count;
  }

  @override
  bool operator ==(Object other) =>
      other is Period && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// La période précédente ou suivante (delta = -1 ou +1).
DateTime shiftAnchor(CalendarMode mode, DateTime anchor, int delta) =>
    switch (mode) {
      CalendarMode.day => DateTime(
        anchor.year,
        anchor.month,
        anchor.day + delta,
      ),
      CalendarMode.week => DateTime(
        anchor.year,
        anchor.month,
        anchor.day + 7 * delta,
      ),
      CalendarMode.month => DateTime(anchor.year, anchor.month + delta),
      CalendarMode.year => DateTime(anchor.year + delta),
    };

/// Cases de la grille du mois : null pour les cases vides avant le 1er
/// et après le dernier jour, de sorte que chaque ligne fasse 7 cases.
List<DateTime?> monthGrid(DateTime anyDayOfMonth) {
  final period = Period.monthOf(anyDayOfMonth);
  final leading = period.start.weekday - 1;
  final cells = <DateTime?>[
    for (var i = 0; i < leading; i++) null,
    ...period.days,
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}

/// Additionne des dépenses par jour.
Map<DateTime, int> sumByDay(Iterable<(DateTime, int)> amounts) {
  final totals = <DateTime, int>{};
  for (final (at, cents) in amounts) {
    final day = startOfDay(at);
    totals[day] = (totals[day] ?? 0) + cents;
  }
  return totals;
}

/// Regroupe des totaux journaliers par mois (clé : le 1er du mois).
Map<DateTime, int> sumByMonth(Map<DateTime, int> daily) {
  final totals = <DateTime, int>{};
  daily.forEach((day, cents) {
    final month = DateTime(day.year, day.month);
    totals[month] = (totals[month] ?? 0) + cents;
  });
  return totals;
}
