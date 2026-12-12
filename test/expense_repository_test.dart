import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ExpenseRepository(db);
  });

  tearDown(() => db.close());

  test(
    'la base démarre avec les catégories et les seuils par défaut',
    () async {
      final categories = await db.select(db.categories).get();
      expect(categories.map((c) => c.name), contains('Café & boulangerie'));
      expect(categories.where((c) => c.isFallback).single.name, 'Autre');
      final levels = await db.select(db.smileyLevels).get();
      expect(levels, hasLength(5));
    },
  );

  test('une dépense ajoutée reçoit sa catégorie automatiquement', () async {
    final day = DateTime(2026, 12, 12);
    await repo.addExpense(
      amountCents: 280,
      reason: ' Café ',
      at: day.add(const Duration(hours: 8)),
    );
    await repo.addExpense(
      amountCents: 1500,
      reason: 'Pressing',
      at: day.add(const Duration(hours: 9)),
    );

    final entries = await repo.watchDay(day).first;
    expect(entries.map((e) => e.expense.reason), ['Pressing', 'Café']);
    expect(entries.last.category.name, 'Café & boulangerie');
    expect(entries.first.category.name, 'Autre');
  });

  test('watchDay ne montre que la journée demandée', () async {
    await repo.addExpense(
      amountCents: 100,
      reason: 'Hier',
      at: DateTime(2026, 12, 11, 23, 59),
    );
    await repo.addExpense(
      amountCents: 200,
      reason: 'Aujourd\'hui',
      at: DateTime(2026, 12, 12, 0, 1),
    );
    final entries = await repo.watchDay(DateTime(2026, 12, 12, 15)).first;
    expect(entries.map((e) => e.expense.reason), ['Aujourd\'hui']);
  });

  test('totalsByCategory regroupe et trie', () async {
    final day = DateTime(2026, 12, 12, 10);
    await repo.addExpense(amountCents: 280, reason: 'Café', at: day);
    await repo.addExpense(amountCents: 450, reason: 'Croissant', at: day);
    await repo.addExpense(amountCents: 3620, reason: 'Courses', at: day);
    final totals = totalsByCategory(await repo.watchDay(day).first);
    expect(totals.map((t) => (t.category.name, t.cents)), [
      ('Courses', 3620),
      ('Café & boulangerie', 730),
    ]);
  });

  test('recentReasons renvoie les raisons distinctes récentes', () async {
    final day = DateTime(2026, 12, 12);
    await repo.addExpense(amountCents: 1, reason: 'Café', at: day);
    await repo.addExpense(
      amountCents: 1,
      reason: 'Métro',
      at: day.add(const Duration(hours: 1)),
    );
    await repo.addExpense(
      amountCents: 1,
      reason: 'café',
      at: day.add(const Duration(hours: 2)),
    );
    final reasons = await repo.recentReasons();
    expect(reasons, hasLength(2));
    expect(reasons.last, 'Métro');
  });

  group('étape 2', () {
    final day = DateTime(2026, 12, 12, 10);

    test('modifier garde la date et redevine la catégorie', () async {
      final id = await repo.addExpense(
        amountCents: 280,
        reason: 'Café',
        at: day,
      );
      await repo.updateExpense(id, amountCents: 1390, reason: 'Déjeuner');
      final entry = (await repo.watchDay(day).first).single;
      expect(entry.expense.amountCents, 1390);
      expect(entry.expense.createdAt, day);
      expect(entry.category.name, 'Restos');
    });

    test('une catégorie corrigée à la main est gardée', () async {
      final id = await repo.addExpense(
        amountCents: 280,
        reason: 'Café',
        at: day,
      );
      await repo.setCategory(id, 7); // Maison
      await repo.updateExpense(id, amountCents: 280, reason: 'Déjeuner');
      final entry = (await repo.watchDay(day).first).single;
      expect(entry.category.name, 'Maison');
      expect(entry.expense.categorySource, 'manual');
    });

    test('corriger une catégorie l\'apprend pour la même raison', () async {
      final id = await repo.addExpense(
        amountCents: 1500,
        reason: 'Pressing du coin',
        at: day,
      );
      expect((await repo.guessCategory('Pressing du coin')).name, 'Autre');
      await repo.setCategory(id, 7);
      expect((await repo.guessCategory('pressing du coin !')).name, 'Maison');
      // Une autre raison n'est pas concernée.
      expect((await repo.guessCategory('Pressing')).name, 'Autre');
    });

    test(
      'apprendre une raison connue remplace le mot-clé par défaut',
      () async {
        await repo.learnCategory('Café', 2); // Courses
        expect((await repo.guessCategory('café')).name, 'Courses');
        final rows = await (db.select(
          db.categoryKeywords,
        )..where((k) => k.keyword.equals('cafe'))).get();
        expect(rows.single.learned, isTrue);
      },
    );

    test('ajouter avec une catégorie choisie l\'apprend', () async {
      await repo.addExpense(
        amountCents: 900,
        reason: 'Fleuriste',
        at: day,
        categoryId: 6, // Loisirs
      );
      final entry = (await repo.watchDay(day).first).single;
      expect(entry.expense.categorySource, 'manual');
      expect((await repo.guessCategory('fleuriste')).name, 'Loisirs');
    });

    test('supprimer puis restaurer', () async {
      final id = await repo.addExpense(
        amountCents: 450,
        reason: 'Croissant',
        at: day,
      );
      final removed = await repo.deleteExpense(id);
      expect(await repo.watchDay(day).first, isEmpty);
      await repo.restoreExpense(removed);
      final entry = (await repo.watchDay(day).first).single;
      expect(entry.expense.id, id);
      expect(entry.expense.reason, 'Croissant');
    });
  });

  test('watchDailyTotals additionne par jour sur la période', () async {
    await repo.addExpense(
      amountCents: 280,
      reason: 'Café',
      at: DateTime(2026, 12, 1, 8),
    );
    await repo.addExpense(
      amountCents: 450,
      reason: 'Croissant',
      at: DateTime(2026, 12, 1, 9),
    );
    await repo.addExpense(
      amountCents: 3620,
      reason: 'Courses',
      at: DateTime(2026, 12, 12, 12),
    );
    await repo.addExpense(
      amountCents: 999,
      reason: 'Novembre',
      at: DateTime(2026, 11, 30, 23),
    );
    final totals = await repo
        .watchDailyTotals(DateTime(2026, 12), DateTime(2027))
        .first;
    expect(totals, {DateTime(2026, 12, 1): 730, DateTime(2026, 12, 12): 3620});
  });
}
