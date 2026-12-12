import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:depenses_cozy/features/home_widget/widget_sync.dart';
import 'package:depenses_cozy/features/quick_add/quick_add_app.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

void main() {
  setUpAll(setUpAppTests);

  testWidgets('la popup du widget ajoute une dépense puis se ferme', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    final app = await AppHarness.start(tester, app: const QuickAddApp());
    expect(find.text('Nouvelle dépense'), findsOneWidget);
    await app.screenshot('popup_widget');

    for (final k in ['4', ',', '5']) {
      await tester.tap(find.text(k).last);
      await tester.pump();
    }
    await tester.enterText(find.byType(TextField), 'Café');
    await settle(tester);
    await tester.tap(find.text('Ajouter'));
    await settle(tester);

    final saved = await app.run(() => app.repo.watchDay(DateTime.now()).first);
    expect(saved.single.expense.amountCents, 450);
    expect(saved.single.category.name, 'Café & boulangerie');
    expect(calls, contains('SystemNavigator.pop'));

    await app.stop();
  });

  test('le smiley du widget est un PNG', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final style in SmileyStyle.values) {
      final png = await renderSmileyPng(Mood.content, style, pixels: 64);
      expect(png.sublist(1, 4), 'PNG'.codeUnits);
    }
  });
}
