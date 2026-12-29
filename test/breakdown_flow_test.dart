import 'package:flutter_test/flutter_test.dart';

import 'package:depenses_cozy/core/widgets/segmented_toggle.dart';
import 'package:depenses_cozy/features/calendar/calendar_math.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('répartition : semaine, catégorie dépliée, jour et mois', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    final now = DateTime.now();
    // Dépenses de cette semaine (du lundi à aujourd'hui) et de la précédente.
    final expenses = [
      (0, 3620, 'Courses Biocoop'),
      (0, 450, 'Café'),
      (1, 8900, 'Cadeau anniversaire'),
      (1, 1390, 'Resto midi'),
      (2, 5620, 'Courses marché'),
      (3, 210, 'Métro'),
      (4, 320, 'Croissant'),
      (7, 9000, 'Courses du mois'),
    ];
    for (final (daysAgo, cents, reason) in expenses) {
      // Ramène dans la semaine en cours ce qui tomberait avant lundi.
      final back = daysAgo >= 7 ? daysAgo : daysAgo % now.weekday;
      await app.run(
        () => app.repo.addExpense(
          amountCents: cents,
          reason: reason,
          at: DateTime(now.year, now.month, now.day - back, 10),
        ),
      );
    }

    await tester.tap(find.text('Répartition').last);
    await settle(tester);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('7 dépenses'), findsOneWidget);
    expect(find.textContaining('% de plus que la semaine'), findsOneWidget);

    // Déplier « Courses » montre ses dépenses de la semaine.
    await tester.tap(find.bySemanticsLabel(RegExp('^Courses,')));
    await settle(tester);
    expect(find.text('Courses Biocoop'), findsOneWidget);
    expect(find.text('Courses du mois'), findsNothing);
    await app.screenshot('repartition');

    // Plus de « Jour » ici : il a son propre onglet.
    expect(
      find.descendant(
        of: find.byType(SegmentedToggle<CalendarMode>),
        matching: find.text('Jour'),
      ),
      findsNothing,
    );

    await tester.tap(find.text('Mois'));
    await settle(tester);
    expect(find.text('Total'), findsOneWidget);

    await app.stop();
  });
}
