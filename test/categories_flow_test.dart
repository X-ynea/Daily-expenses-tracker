import 'package:depenses_cozy/features/settings/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  Finder settingsScrollable() => find
      .descendant(
        of: find.byType(SettingsScreen),
        matching: find.byType(Scrollable),
      )
      .first;

  testWidgets('ajouter, renommer et supprimer une catégorie', (tester) async {
    final app = await AppHarness.start(tester);
    await tester.tap(find.text('Réglages').last);
    await settle(tester);

    final add = find.text('Ajouter une catégorie');
    await tester.scrollUntilVisible(add, 300, scrollable: settingsScrollable());
    await settle(tester);
    await app.screenshot('categories');

    await tester.tap(add);
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Courses');
    await tester.tap(find.text('Ajouter').last);
    await settle(tester);
    expect(find.text('« Courses » existe déjà.'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Animaux');
    await settle(tester);
    await app.screenshot('categorie_nouvelle');
    await tester.tap(find.text('Ajouter').last);
    await settle(tester);
    expect(find.text('Nouvelle catégorie'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.text('Animaux'),
      ),
      findsOneWidget,
    );

    // Renommer.
    await tester.tap(
      find.descendant(
        of: find.byType(SettingsScreen),
        matching: find.text('Animaux'),
      ),
    );
    await settle(tester);
    expect(find.text('Modifier la catégorie'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Chat');
    await tester.tap(find.text('Enregistrer'));
    await settle(tester);
    final chat = find.descendant(
      of: find.byType(SettingsScreen),
      matching: find.text('Chat'),
    );
    expect(chat, findsOneWidget);

    // Supprimer.
    await tester.tap(chat);
    await settle(tester);
    await tester.tap(find.text('Supprimer'));
    await settle(tester);
    expect(find.text('Supprimer « Chat » ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer').last);
    await settle(tester);
    expect(chat, findsNothing);

    await app.stop();
  });

  testWidgets('créer une catégorie depuis une dépense', (tester) async {
    final app = await AppHarness.start(tester);
    await app.run(
      () => app.repo.addExpense(
        amountCents: 1299,
        reason: 'Croquettes',
        at: DateTime.now(),
      ),
    );
    await tester.tap(find.text('Autre').first);
    await settle(tester);
    await tester.tap(find.text('Nouvelle catégorie'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).last, 'Animaux');
    await tester.tap(find.text('Ajouter').last);
    await settle(tester);

    final day = await app.run(() => app.repo.watchDay(DateTime.now()).first);
    expect(day.single.category.name, 'Animaux');
    // Retenu pour la prochaine fois.
    final guess = await app.run(() => app.repo.guessCategory('Croquettes'));
    expect(guess.name, 'Animaux');

    await app.stop();
  });
}
