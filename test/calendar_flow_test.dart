import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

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
    // Par défaut : le mois en cours, avec aujourd'hui sélectionné en dessous.
    expect(find.text('Dépense ${now.day}'), findsOneWidget);
    await app.screenshot('calendrier_mois');

    // Toucher le 1er affiche ses dépenses sous la grille.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^\w+ 1 ')).first);
    await settle(tester);
    expect(find.text('Dépense 1'), findsOneWidget);

    // La semaine reprend le jour sélectionné et le garde ouvert.
    await tester.tap(find.text('Semaine'));
    await settle(tester);
    expect(find.text('Dépense 1'), findsOneWidget);
    await app.screenshot('calendrier_semaine');

    await tester.tap(find.text('Année'));
    await settle(tester);
    await app.screenshot('calendrier_annee');

    // Toucher le mois en cours ouvre sa vue mois.
    await tester.tap(find.bySemanticsLabel(RegExp('^${monthName(now)},')));
    await settle(tester);
    expect(find.text('Dépense ${now.day}'), findsOneWidget);

    await app.stop();
  });

  testWidgets('le + ajoute la dépense au jour sélectionné du calendrier', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    final now = DateTime.now();
    await tester.tap(find.text('Calendrier').last);
    await settle(tester);

    // Le 1er du mois (aujourd'hui, si on est le 1er).
    await tester.tap(find.bySemanticsLabel(RegExp(r'^\w+ 1 ')).first);
    await settle(tester);

    await tester.tap(find.byTooltip('Ajouter une dépense'));
    await settle(tester);
    final first = DateTime(now.year, now.month, 1);
    // Le panneau d'ajout propose déjà ce jour.
    final dayLabel = switch (now.day) {
      1 => "Aujourd'hui",
      2 => 'Hier',
      _ => r'\S+ 1 ',
    };
    expect(find.bySemanticsLabel(RegExp('^Jour : $dayLabel')), findsOneWidget);
    for (final k in ['7', ',', '5']) {
      await tester.tap(find.text(k).last);
      await settle(tester);
    }
    await tester.enterText(find.byType(TextField), 'Marché');
    await tester.tap(find.text('Ajouter'));
    await settle(tester);

    final entries = await app.run(() => app.repo.watchDay(first).first);
    expect(entries.single.expense.reason, 'Marché');
    expect(entries.single.expense.amountCents, 750);
    // Et il apparaît sous la grille.
    expect(find.text('Marché'), findsOneWidget);

    await app.stop();
  });
}

String monthName(DateTime d) =>
    toBeginningOfSentenceCase(DateFormat('MMMM', 'fr_FR').format(d));
