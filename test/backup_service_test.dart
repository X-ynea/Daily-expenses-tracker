import 'dart:convert';

import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:depenses_cozy/features/backup/backup_service.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:depenses_cozy/features/settings/settings_repository.dart';
import 'package:depenses_cozy/features/subscriptions/subscription_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase source;
  late AppDatabase target;

  setUp(() {
    source = AppDatabase(NativeDatabase.memory());
    target = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test(
    'une sauvegarde restaurée redonne exactement les mêmes données',
    () async {
      final repo = ExpenseRepository(source);
      final at = DateTime(2026, 12, 3, 8, 15);
      final id = await repo.addExpense(
        amountCents: 390,
        reason: 'Chocolat chaud',
        at: at,
      );
      await repo.addExpense(amountCents: 12000, reason: 'Courses', at: at);
      final categories = await repo.watchCategories().first;
      await repo.setCategory(id, categories.last.id); // appris
      final settings = SettingsRepository(source);
      await settings.setStyle(SmileyStyle.feuilles);
      await settings.setThresholds(ThresholdScale.day, [
        1000,
        3000,
        6000,
        9000,
      ]);
      await settings.setThresholds(ThresholdScale.expense, [
        300,
        1000,
        3000,
        8000,
      ]);

      final subs = SubscriptionRepository(source);
      final netflix = await subs.add(
        name: 'Netflix',
        amountCents: 1399,
        dayOfMonth: 5,
        categoryId: categories.last.id,
        fromMonth: DateTime(2026, 11),
      );
      await subs.setPaid(netflix, DateTime(2026, 12), true);
      await subs.setPrice(netflix, DateTime(2026, 12), 1599);

      // La base cible a déjà d'autres dépenses : elles sont remplacées.
      await ExpenseRepository(target)
          .addExpense(amountCents: 100, reason: 'Ancienne', at: at);

      final bytes = await BackupService(source)
          .export(now: DateTime(2026, 12, 13, 18));
      final info = BackupService.parse(bytes);
      expect(info.expenseCount, 3); // dont Netflix, cochée
      expect(info.createdAt, DateTime(2026, 12, 13, 18));

      await BackupService(target).restore(info);

      Future<List<Map<String, dynamic>>> dump(AppDatabase db) async => [
        for (final t in db.allTables)
          for (final row in await db.select(t as dynamic).get())
            {'table': t.actualTableName, ...(row as dynamic).toJson()},
      ];
      expect(await dump(target), await dump(source));

      final restored = SettingsRepository(target);
      expect(await restored.watchStyle().first, SmileyStyle.feuilles);
      expect(await restored.watchThresholds(ThresholdScale.day).first, [
        1000,
        3000,
        6000,
        9000,
      ]);
      final day = await ExpenseRepository(target).watchDay(at).first;
      expect(day.map((e) => e.expense.reason).toSet(), {
        'Chocolat chaud',
        'Courses',
      });
      // La correction apprise suit la sauvegarde.
      expect(
        (await ExpenseRepository(target).guessCategory('Chocolat chaud')).id,
        categories.last.id,
      );
    },
  );

  test('une sauvegarde v1 (sans abonnements) se restaure encore', () async {
    final v1 = jsonDecode(
      utf8.decode(await BackupService(source).export()),
    ) as Map<String, dynamic>;
    v1['version'] = 1;
    v1.remove('subscriptions');
    v1.remove('subscriptionMonths');
    final info = BackupService.parse(utf8.encode(jsonEncode(v1)));
    await SubscriptionRepository(target).add(
      name: 'Ancien',
      amountCents: 100,
      dayOfMonth: 1,
      categoryId: 1,
      fromMonth: DateTime(2026, 12),
    );
    await BackupService(target).restore(info);
    expect(await target.select(target.subscriptions).get(), isEmpty);
  });

  test('un fichier qui n’est pas une sauvegarde est refusé', () {
    expect(
      () => BackupService.parse(utf8.encode('pas du json')),
      throwsFormatException,
    );
    expect(
      () => BackupService.parse(utf8.encode('{"format": "autre"}')),
      throwsFormatException,
    );
    expect(
      () => BackupService.parse(
        utf8.encode('{"format": "depenses-cozy", "version": 99}'),
      ),
      throwsFormatException,
    );
  });

  test('une sauvegarde invalide ne touche pas aux données', () async {
    final repo = ExpenseRepository(target);
    await repo.addExpense(
      amountCents: 450,
      reason: 'Café',
      at: DateTime(2026, 12, 1),
    );
    final good = BackupService.parse(await BackupService(source).export());
    // Une dépense vers une catégorie qui n'existe pas.
    final broken = {
      ...good.data,
      'expenses': [
        {
          'id': 1,
          'amountCents': 100,
          'reason': 'x',
          'categoryId': 999,
          'categorySource': 'auto',
          'createdAt': 0,
        },
      ],
    };
    await expectLater(
      BackupService(target).restore(
        BackupInfo(createdAt: DateTime(2026), expenseCount: 1, data: broken),
      ),
      throwsA(anything),
    );
    final day = await repo.watchDay(DateTime(2026, 12, 1)).first;
    expect(day.single.expense.reason, 'Café');
  });
}
