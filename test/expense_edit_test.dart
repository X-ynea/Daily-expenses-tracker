import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('supprimer depuis la modification, puis annuler', (tester) async {
    final app = await AppHarness.start(tester);
    final today = DateTime.now();
    await app.run(
      () => app.repo.addExpense(amountCents: 280, reason: 'Café', at: today),
    );

    // Glisser ne fait plus rien.
    await tester.drag(find.text('Café'), const Offset(-200, 0));
    await settle(tester);
    expect(find.text('Supprimer'), findsNothing);

    await tester.tap(find.text('Café'));
    await settle(tester);
    await app.screenshot('modifier');
    await tester.tap(find.text('Supprimer'));
    await settle(tester);

    expect(find.text('Modifier la dépense'), findsNothing);
    expect(find.text('Café'), findsNothing);
    expect(find.text('« Café » supprimée'), findsOneWidget);

    await tester.tap(find.text('Annuler'));
    await settle(tester);
    expect(find.text('Café'), findsOneWidget);

    await app.stop();
  });

  testWidgets('le message « Annuler » part tout seul', (tester) async {
    final app = await AppHarness.start(tester);
    await app.run(
      () => app.repo.addExpense(
        amountCents: 280,
        reason: 'Café',
        at: DateTime.now(),
      ),
    );
    await tester.tap(find.text('Café'));
    await settle(tester);
    await tester.tap(find.text('Supprimer'));
    await settle(tester);
    expect(find.text('« Café » supprimée'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
    expect(find.text('« Café » supprimée'), findsNothing);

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

    final category = await app.run(() => app.repo.guessCategory('pressing'));
    expect(category.name, 'Maison');

    await app.stop();
  });
}
