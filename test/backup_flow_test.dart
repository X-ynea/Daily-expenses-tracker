import 'dart:typed_data';

import 'package:depenses_cozy/features/backup/backup_files.dart';
import 'package:depenses_cozy/features/settings/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_harness.dart';

/// Remplace le sélecteur de fichiers d'Android : garde le dernier fichier.
class _MemoryFiles implements BackupFiles {
  String? name;
  Uint8List? bytes;

  @override
  Future<bool> save(String fileName, Uint8List data) async {
    name = fileName;
    bytes = data;
    return true;
  }

  @override
  Future<Uint8List?> pick() async => bytes;
}

void main() {
  setUpAll(setUpAppTests);

  testWidgets('sauvegarder puis restaurer depuis les réglages', (tester) async {
    final files = _MemoryFiles();
    final app = await AppHarness.start(
      tester,
      overrides: [backupFilesProvider.overrideWithValue(files)],
    );
    final now = DateTime.now();
    await app.run(
      () => app.repo.addExpense(amountCents: 420, reason: 'Café', at: now),
    );

    await tester.tap(find.text('Réglages').last);
    await settle(tester);
    final save = find.text('Sauvegarder');
    await tester.scrollUntilVisible(
      save,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(tester);
    await app.screenshot('sauvegarde');

    await tester.tap(save);
    await app.run(() => Future<void>.delayed(Duration.zero));
    expect(files.name, startsWith('depenses-sauvegarde-'));
    expect(files.name, endsWith('.json'));
    expect(find.text('Sauvegarde enregistrée.'), findsOneWidget);

    // Une dépense ajoutée après la sauvegarde disparaît à la restauration.
    await app.run(
      () => app.repo.addExpense(amountCents: 9900, reason: 'Pull', at: now),
    );

    await tester.tap(find.text('Restaurer'));
    await settle(tester);
    expect(find.text('Restaurer cette sauvegarde ?'), findsOneWidget);
    expect(find.textContaining('avec 1 dépense.'), findsOneWidget);
    await app.screenshot('restaurer');

    await tester.tap(find.text('Remplacer'));
    await app.run(() => Future<void>.delayed(Duration.zero));
    expect(find.text('Sauvegarde restaurée.'), findsOneWidget);

    final day = await app.run(() => app.repo.watchDay(now).first);
    expect(day.map((e) => e.expense.reason), ['Café']);

    await app.stop();
  });

  testWidgets('un fichier qui n’est pas une sauvegarde est refusé', (
    tester,
  ) async {
    final files = _MemoryFiles()..bytes = Uint8List.fromList([1, 2, 3]);
    final app = await AppHarness.start(
      tester,
      overrides: [backupFilesProvider.overrideWithValue(files)],
    );
    await tester.tap(find.text('Réglages').last);
    await settle(tester);
    final restore = find.text('Restaurer');
    await tester.scrollUntilVisible(
      restore,
      300,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await settle(tester);
    await tester.tap(restore);
    await app.run(() => Future<void>.delayed(Duration.zero));
    expect(find.text('Ce fichier n’est pas une sauvegarde.'), findsOneWidget);
    expect(find.text('Restaurer cette sauvegarde ?'), findsNothing);
    await app.stop();
  });
}
