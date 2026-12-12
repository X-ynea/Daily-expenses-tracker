import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

Future<void> _swipeOpen(WidgetTester tester, String reason) async {
  await tester.drag(find.text(reason), const Offset(-200, 0));
  await settle(tester);
}

void main() {
  setUpAll(setUpAppTests);

  testWidgets('supprimer en glissant, puis annuler', (tester) async {
    final app = await AppHarness.start(tester);
    final today = DateTime.now();
    await app.run(
      () => app.repo.addExpense(amountCents: 280, reason: 'Café', at: today),
    );
    expect(find.text('Café'), findsOneWidget);

    await _swipeOpen(tester, 'Café');
    await app.screenshot('swipe');
    expect(find.text('Modifier'), findsNothing);
    await tester.tap(find.text('Supprimer'));
    await settle(tester);

    expect(find.text('Café'), findsNothing);
    expect(find.text('« Café » supprimée'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await settle(tester);
    expect(find.text('Café'), findsOneWidget);

    await app.stop();
  });

  testWidgets('modifier en touchant la dépense', (tester) async {
    final app = await AppHarness.start(tester);
    await app.run(
      () => app.repo.addExpense(
        amountCents: 1390,
        reason: 'Déjeuner',
        at: DateTime.now(),
      ),
    );

    // Toucher la dépense ouvre la modification.
    await tester.tap(find.text('Déjeuner'));
    await settle(tester);

    expect(find.text('Modifier la dépense'), findsOneWidget);
    expect(find.text('13,90 €'), findsWidgets);

    // 13,90 → 13,5 : on efface deux chiffres puis on tape 5.
    await tester.tap(find.bySemanticsLabel('Effacer'));
    await tester.tap(find.bySemanticsLabel('Effacer'));
    await tester.tap(find.text('5').last);
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);

    expect(find.text('Modifier la dépense'), findsNothing);
    expect(find.text('13,50 €'), findsWidgets);

    await app.stop();
  });

  testWidgets('corriger la catégorie, et c\'est retenu', (tester) async {
    final app = await AppHarness.start(tester);
    await app.run(
      () => app.repo.addExpense(
        amountCents: 1500,
        reason: 'Pressing',
        at: DateTime.now(),
      ),
    );
    expect(find.text('Autre'), findsOneWidget);

    await tester.tap(find.text('Autre'));
    await settle(tester);
    await app.screenshot('categorie');
    await tester.tap(find.text('Maison'));
    await settle(tester);

    expect(find.text('Maison'), findsOneWidget);
    expect(find.text('Autre'), findsNothing);

    // La prochaine dépense « Pressing » va directement dans Maison.
    final category = await app.run(() => app.repo.guessCategory('pressing'));
    expect(category.name, 'Maison');

    await app.stop();
  });
}
