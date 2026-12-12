import 'dart:io';

import 'package:depenses_cozy/app/providers.dart';
import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/main.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _loadFont(String family, String path) async {
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await loader.load();
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  setUpAll(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    Intl.defaultLocale = 'fr_FR';
    await initializeDateFormatting('fr_FR');
    await _loadFont('Nunito', 'assets/fonts/Nunito.ttf');
    await _loadFont('Fraunces', 'assets/fonts/Fraunces.ttf');
    await _loadFont(
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });

  testWidgets('ajouter une dépense depuis le bouton +', (tester) async {
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const CozyApp(),
      ),
    );
    await _settle(tester);

    expect(find.text('Rien dépensé pour l\'instant'), findsOneWidget);

    await tester.tap(find.byTooltip('Ajouter une dépense'));
    await _settle(tester);
    for (final k in ['1', '3', ',', '9']) {
      await tester.tap(find.text(k).last);
      await tester.pump();
    }
    await tester.enterText(find.byType(TextField), 'Déjeuner avec Léa');
    await _settle(tester);
    expect(find.text('Restos'), findsOneWidget);

    if (Platform.environment['SCREENSHOTS'] != null) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/ajout.png'),
      );
    }

    await tester.tap(find.text('Ajouter'));
    await _settle(tester);

    expect(find.text('Déjeuner avec Léa'), findsOneWidget);
    expect(find.text('13,90 €'), findsWidgets);

    if (Platform.environment['SCREENSHOTS'] != null) {
      final repo = ProviderScope.containerOf(
        tester.element(find.byType(CozyApp)),
      ).read(expenseRepositoryProvider);
      final now = DateTime.now();
      for (final (c, r, h) in [
        (280, 'Café', 8),
        (450, 'Croissant', 8),
        (3620, 'Courses Monoprix', 12),
        (8900, 'Cadeau de Noël', 17),
      ]) {
        // La base a été créée dans la zone de test : on la laisse travailler
        // en pompant des images plutôt qu'en attendant directement.
        final done = repo.addExpense(
          amountCents: c,
          reason: r,
          at: DateTime(now.year, now.month, now.day, h, 5 + c % 50),
        );
        await _settle(tester);
        await done;
      }
      await _settle(tester);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('screenshots/jour.png'),
      );
    }

    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await _settle(tester);
    await closing;
  });
}
