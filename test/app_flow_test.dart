import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('ajouter une dépense depuis le bouton +', (tester) async {
    final app = await AppHarness.start(tester);

    expect(find.text('Rien dépensé pour l\'instant'), findsOneWidget);

    await tester.tap(find.byTooltip('Ajouter une dépense'));
    await settle(tester);
    for (final k in ['1', '3', ',', '9']) {
      await tester.tap(find.text(k).last);
      await tester.pump();
    }
    await tester.enterText(find.byType(TextField), 'Déjeuner avec Léa');
    await settle(tester);
    expect(find.text('Restos'), findsOneWidget);
    await app.screenshot('ajout');

    await tester.tap(find.text('Ajouter'));
    await settle(tester);

    expect(find.text('Déjeuner avec Léa'), findsOneWidget);
    expect(find.text('13,90 €'), findsWidgets);

    if (takeScreenshots) {
      final now = DateTime.now();
      for (final (c, r, h) in [
        (280, 'Café', 8),
        (450, 'Croissant', 8),
        (3620, 'Courses Monoprix', 12),
        (8900, 'Cadeau de Noël', 17),
      ]) {
        await app.run(
          () => app.repo.addExpense(
            amountCents: c,
            reason: r,
            at: DateTime(now.year, now.month, now.day, h, 5 + c % 50),
          ),
        );
      }
      await app.screenshot('jour');
    }

    await app.stop();
  });
}
