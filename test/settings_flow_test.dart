import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:depenses_cozy/core/widgets/smiley.dart';
import 'package:depenses_cozy/features/settings/settings_screen.dart';
import 'package:depenses_cozy/features/today/today_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('réglages : style des smileys et seuils', (tester) async {
    final app = await AppHarness.start(tester);
    await app.run(
      () => app.repo.addExpense(
        amountCents: 1200,
        reason: 'Croissants',
        at: DateTime.now(),
      ),
    );

    await tester.tap(find.text('Réglages').last);
    await settle(tester);
    await app.screenshot('reglages');

    // Choisir les chats : tous les smileys de l'app changent.
    await tester.tap(find.bySemanticsLabel('Style Chats'));
    await settle(tester);

    // 12 € est « Content » avec les seuils par défaut (5 / 15 €)…
    await tester.tap(find.text('Jour').last);
    await settle(tester);
    final painters = todayPainters(tester);
    expect(painters, isNotEmpty);
    expect(painters.every((p) => p.style == SmileyStyle.chats), isTrue);
    expect(todayPainters(tester).map((p) => p.mood), contains(Mood.content));

    // … et devient « Bof » si le seuil de Content descend à 10 €.
    await tester.tap(find.text('Réglages').last);
    await settle(tester);
    final field = find.descendant(
      of: find.byKey(const ValueKey('seuil-content')),
      matching: find.byType(TextField),
    );
    await tester.scrollUntilVisible(
      field,
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(tester);
    await tester.enterText(field, '10');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    await app.screenshot('reglages_chats');

    // Un seuil plus bas que le précédent est refusé.
    await tester.enterText(field, '2');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(find.textContaining('Le seuil doit être entre'), findsOneWidget);

    await tester.tap(find.text('Jour').last);
    await settle(tester);
    expect(todayPainters(tester).map((p) => p.mood), contains(Mood.bof));

    await app.stop();
  });
}

/// Les smileys dessinés sur l'écran du jour.
List<SmileyPainter> todayPainters(WidgetTester tester) => tester
    .widgetList<CustomPaint>(
      find.descendant(
        of: find.byType(TodayScreen),
        matching: find.byType(CustomPaint),
      ),
    )
    .map((p) => p.painter)
    .whereType<SmileyPainter>()
    .toList();
