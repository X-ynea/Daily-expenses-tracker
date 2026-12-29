import 'dart:io';

import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:depenses_cozy/features/subscriptions/subscription_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'une base v1 (avant les abonnements) garde toutes ses données',
    () async {
      // Le schéma exact de la v1, tel qu'il est sur les téléphones.
      final schema = File('test/fixtures/schema_v1.sql').readAsStringSync();
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            for (final statement in schema.split(';\n')) {
              final sql = statement.trim();
              if (sql.isEmpty ||
                  sql.startsWith('CREATE TABLE sqlite_sequence')) {
                continue;
              }
              raw.execute(sql);
            }
            raw.execute(
              "INSERT INTO categories (id, name, color, position, is_fallback) "
              "VALUES (1, 'Café', 4286480204, 0, 0), (2, 'Autre', 4291673006, 1, 1)",
            );
            raw.execute(
              "INSERT INTO expenses (amount_cents, reason, category_id, "
              "created_at) VALUES (450, 'Café crème', 1, 1796200000)",
            );
            raw.execute(
              "INSERT INTO settings VALUES ('smiley_style', 'chats')",
            );
            raw.execute('PRAGMA user_version = 1');
          },
        ),
      );

      final day = DateTime.fromMillisecondsSinceEpoch(1796200000 * 1000);
      final entries = await ExpenseRepository(db).watchDay(day).first;
      expect(entries.single.expense.reason, 'Café crème');
      expect(entries.single.category.name, 'Café');
      final settings = await db.select(db.settings).get();
      expect(settings.single.value, 'chats');

      // Les nouvelles tables sont là et utilisables.
      final subs = SubscriptionRepository(db);
      final id = await subs.add(
        name: 'Netflix',
        amountCents: 1399,
        dayOfMonth: 5,
        categoryId: 2,
        fromMonth: DateTime(2026, 12),
      );
      await subs.setPaid(id, DateTime(2026, 12), true);
      final lines = await subs.watchMonth(DateTime(2026, 12)).first;
      expect(lines.single.paid, isTrue);
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, 2);

      await db.close();
    },
  );
}
