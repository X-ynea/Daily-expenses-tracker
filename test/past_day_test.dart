import 'package:flutter_test/flutter_test.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('le + ajoute au jour affiché, et le jour se change', (
    tester,
  ) async {
    final app = await AppHarness.start(tester);
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);

    // Sur « Hier », la dépense va à hier.
    await tester.tap(find.byTooltip('Jour précédent'));
    await settle(tester);
    await tester.tap(find.byTooltip('Ajouter une dépense'));
    await settle(tester);
    expect(find.text('Hier'), findsWidgets);
    for (final k in ['8']) {
      await tester.tap(find.text(k).last);
      await tester.pump();
    }
    await tester.tap(find.text('Ajouter'));
    await settle(tester);

    final onYesterday = await app.run(() => app.repo.watchDay(yesterday).first);
    expect(onYesterday.single.expense.amountCents, 800);
    final onToday = await app.run(() => app.repo.watchDay(now).first);
    expect(onToday, isEmpty);

    // Modifier la dépense et la passer à aujourd'hui avec le sélecteur.
    await tester.tap(find.text('8,00 €').last);
    await settle(tester);
    await tester.tap(find.bySemanticsLabel(RegExp('^Jour : Hier')));
    await settle(tester);
    await tester.tap(find.text('${now.day}').last);
    await tester.tap(find.text('OK'));
    await settle(tester);
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);

    final moved = await app.run(() => app.repo.watchDay(now).first);
    expect(moved.single.expense.amountCents, 800);

    await app.stop();
  });
}
