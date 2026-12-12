import 'package:depenses_cozy/features/calendar/calendar_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la semaine va du lundi au dimanche', () {
    final week = Period.weekOf(DateTime(2026, 12, 12, 15)); // un samedi
    expect(week.start, DateTime(2026, 12, 7));
    expect(week.end, DateTime(2026, 12, 14));
    expect(week.days, hasLength(7));
    expect(Period.weekOf(DateTime(2026, 12, 7)).start, DateTime(2026, 12, 7));
    expect(Period.weekOf(DateTime(2026, 12, 13)).start, DateTime(2026, 12, 7));
  });

  test('une semaine à cheval sur deux années', () {
    final week = Period.weekOf(DateTime(2027, 1, 1));
    expect(week.start, DateTime(2026, 12, 28));
    expect(week.end, DateTime(2027, 1, 4));
  });

  test('le mois et sa grille', () {
    final grid = monthGrid(DateTime(2026, 12, 12));
    // Le 1er décembre 2026 est un mardi : une case vide avant.
    expect(grid.first, isNull);
    expect(grid[1], DateTime(2026, 12, 1));
    expect(grid.length % 7, 0);
    expect(grid.whereType<DateTime>(), hasLength(31));
    expect(
      monthGrid(DateTime(2027, 2, 1)).whereType<DateTime>(),
      hasLength(28),
    );
  });

  test('les jours restent à minuit malgré le changement d\'heure', () {
    final march = Period.monthOf(DateTime(2027, 3, 1));
    expect(march.days, hasLength(31));
    expect(march.days.every((d) => d.hour == 0), isTrue);
  });

  test('période précédente et suivante', () {
    expect(
      shiftAnchor(CalendarMode.month, DateTime(2026, 12, 12), 1),
      DateTime(2027, 1),
    );
    expect(
      shiftAnchor(CalendarMode.week, DateTime(2026, 12, 12), -1),
      DateTime(2026, 12, 5),
    );
  });

  test('jours écoulés pour la moyenne', () {
    final dec = Period.monthOf(DateTime(2026, 12, 1));
    expect(dec.elapsedDays(DateTime(2026, 12, 12, 9)), 12);
    expect(dec.elapsedDays(DateTime(2027, 2, 1)), 31);
    expect(dec.elapsedDays(DateTime(2026, 11, 1)), 1);
  });

  test('somme par jour', () {
    final totals = sumByDay([
      (DateTime(2026, 12, 12, 8), 280),
      (DateTime(2026, 12, 12, 23, 59), 450),
      (DateTime(2026, 12, 13, 0, 1), 1000),
    ]);
    expect(totals, {DateTime(2026, 12, 12): 730, DateTime(2026, 12, 13): 1000});
  });

  test('l\'année et la somme par mois', () {
    final y = Period.of(CalendarMode.year, DateTime(2026, 7, 14));
    expect(y.start, DateTime(2026));
    expect(y.end, DateTime(2027));
    expect(
      shiftAnchor(CalendarMode.year, DateTime(2026, 7, 14), -1).year,
      2025,
    );
    expect(
      sumByMonth({
        DateTime(2026, 3, 1): 100,
        DateTime(2026, 3, 31): 250,
        DateTime(2026, 4, 1): 40,
      }),
      {DateTime(2026, 3): 350, DateTime(2026, 4): 40},
    );
  });

  test('le jour seul et le jour précédent', () {
    final d = Period.of(CalendarMode.day, DateTime(2026, 3, 1, 15));
    expect(d.start, DateTime(2026, 3, 1));
    expect(d.end, DateTime(2026, 3, 2));
    expect(
      shiftAnchor(CalendarMode.day, DateTime(2026, 3, 1), -1),
      DateTime(2026, 2, 28),
    );
  });
}
