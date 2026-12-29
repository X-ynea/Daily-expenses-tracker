import 'dart:io';

import 'package:depenses_cozy/app/providers.dart';
import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:depenses_cozy/main.dart';
import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Captures d'écran seulement si SCREENSHOTS est défini.
final takeScreenshots = Platform.environment['SCREENSHOTS'] != null;

Future<void> _loadFont(String family, String path) async {
  final loader = FontLoader(family)
    ..addFont(Future.value(ByteData.sublistView(File(path).readAsBytesSync())));
  await loader.load();
}

/// Locale française et vraies polices (pour des captures fidèles).
Future<void> setUpAppTests() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  Intl.defaultLocale = 'fr_FR';
  await initializeDateFormatting('fr_FR');
  await _loadFont('Nunito', 'assets/fonts/Nunito.ttf');
  await _loadFont('Fraunces', 'assets/fonts/Fraunces.ttf');
  await _loadFont(
    'MaterialIcons',
    '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
}

/// Laisse la base (vraie E/S) travailler, puis avance l'interface.
/// pumpAndSettle ne convient pas : un indicateur de chargement tourne en boucle.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Lance l'app sur une base en mémoire, au format d'un téléphone.
class AppHarness {
  AppHarness._(this.tester, this.db);

  final WidgetTester tester;
  final AppDatabase db;

  ExpenseRepository get repo => ExpenseRepository(db);

  static Future<AppHarness> start(
    WidgetTester tester, {
    Widget app = const CozyApp(),
    List overrides = const [],
  }) async {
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
        overrides: [databaseProvider.overrideWithValue(db), ...overrides],
        child: app,
      ),
    );
    await settle(tester);
    return AppHarness._(tester, db);
  }

  /// Exécute une opération sur la base (créée dans la zone de test)
  /// en laissant l'interface avancer.
  Future<T> run<T>(Future<T> Function() action) async {
    final future = action();
    await settle(tester);
    return future;
  }

  Future<void> screenshot(String name) async {
    if (!takeScreenshots) return;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('screenshots/$name.png'),
    );
  }

  Future<void> stop() async {
    await tester.pumpWidget(const SizedBox());
    final closing = db.close();
    await settle(tester);
    await closing;
  }
}

/// Ouvre les réglages avec la roue en haut à droite.
Future<void> openSettingsPage(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages').first);
  await settle(tester);
}

/// Revient des réglages à la page d'avant (bouton retour d'Android : le
/// bouton « Retour » peut avoir défilé hors de l'écran).
Future<void> closeSettingsPage(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await settle(tester);
}
