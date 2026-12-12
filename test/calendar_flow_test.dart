import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('calendrier : mois, semaine, et ouverture d\'un jour', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    final now = DateTime.now();
    final amounts = [
      1840,
      4210,
      950,
      6300,
      12490,
      3120,
      1200,
      2760,
      890,
      5530,
      2170,
      14640,
    ];
    for (var d = 1; d <= now.day; d++) {
      final cents = amounts[(d - 1) % amounts.length];
      await app.run(
        () => app.repo.addExpense(
          amountCents: cents,
          reason: 'Dépense $d',
          at: DateTime(now.year, now.month, d, 9),
        ),
      );
    }

    await tester.tap(find.text('Calendrier').last);
    await settle(tester);
    expect(find.textContaining('Total de '), findsOneWidget);
    await app.screenshot('calendrier_mois');

    await tester.tap(find.text('Semaine'));
    await settle(tester);
    expect(find.text('Total de la semaine'), findsOneWidget);
    await app.screenshot('calendrier_semaine');

    // Toucher le 1er du mois ouvre ce jour sur l'onglet Jour.
    await tester.tap(find.text('Mois'));
    await settle(tester);
    await tester.tap(find.text('1').first);
    await settle(tester);
    expect(find.text('Dépense 1'), findsOneWidget);

    await app.stop();
  });
}
