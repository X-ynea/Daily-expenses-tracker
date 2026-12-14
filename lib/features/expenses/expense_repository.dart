import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../calendar/calendar_math.dart' show sumByDay;
import 'categorizer.dart';

/// Une dépense avec sa catégorie, prête à afficher.
class ExpenseEntry {
  const ExpenseEntry(this.expense, this.category);

  final Expense expense;
  final Category category;
}

/// Total d'une catégorie sur une période.
class CategoryTotal {
  const CategoryTotal(this.category, this.cents);

  final Category category;
  final int cents;
}

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

/// Le jour de [day] à l'heure de [time].
DateTime atDay(DateTime day, DateTime time) =>
    DateTime(day.year, day.month, day.day, time.hour, time.minute, time.second);

class ExpenseRepository {
  ExpenseRepository(this._db);

  final AppDatabase _db;

  /// Les dépenses d'une journée, les plus récentes en premier.
  Stream<List<ExpenseEntry>> watchDay(DateTime day) {
    final start = startOfDay(day);
    return watchRange(start, DateTime(start.year, start.month, start.day + 1));
  }

  /// Les dépenses entre [start] (inclus) et [end] (exclu), les plus récentes
  /// d'abord.
  Stream<List<ExpenseEntry>> watchRange(DateTime start, DateTime end) {
    final query =
        _db.select(_db.expenses).join([
            innerJoin(
              _db.categories,
              _db.categories.id.equalsExp(_db.expenses.categoryId),
            ),
          ])
          ..where(
            _db.expenses.createdAt.isBiggerOrEqualValue(start) &
                _db.expenses.createdAt.isSmallerThanValue(end),
          )
          ..orderBy([OrderingTerm.desc(_db.expenses.createdAt)]);

    return query.watch().map(
      (rows) => [
        for (final row in rows)
          ExpenseEntry(
            row.readTable(_db.expenses),
            row.readTable(_db.categories),
          ),
      ],
    );
  }

  /// Devine la catégorie d'une raison (catégorie « Autre » sinon).
  Future<Category> guessCategory(String reason) async {
    final keywords = await _db.select(_db.categoryKeywords).get();
    final rules = [
      for (final k in keywords)
        KeywordRule(
          keyword: k.keyword,
          categoryId: k.categoryId,
          learned: k.learned,
        ),
    ];
    final id = categorize(reason, rules);
    final categories = _db.select(_db.categories);
    if (id != null) {
      categories.where((c) => c.id.equals(id));
    } else {
      categories.where((c) => c.isFallback.equals(true));
    }
    return categories.getSingle();
  }

  /// Ajoute une dépense. Sans [categoryId], la catégorie est devinée ;
  /// avec, elle est considérée comme choisie à la main et apprise.
  Future<int> addExpense({
    required int amountCents,
    required String reason,
    DateTime? at,
    int? categoryId,
  }) async {
    final cleanReason = reason.trim();
    final int category;
    if (categoryId != null) {
      category = categoryId;
      await learnCategory(cleanReason, categoryId);
    } else {
      category = (await guessCategory(cleanReason)).id;
    }
    return _db
        .into(_db.expenses)
        .insert(
          ExpensesCompanion.insert(
            amountCents: amountCents,
            reason: cleanReason,
            categoryId: category,
            categorySource: Value(categoryId != null ? 'manual' : 'auto'),
            createdAt: at ?? DateTime.now(),
          ),
        );
  }

  /// Modifie une dépense en gardant sa date.
  ///
  /// - [categoryId] donné : catégorie choisie à la main (et apprise).
  /// - sinon, si la raison change et que la catégorie avait été devinée,
  ///   on la devine à nouveau ; une catégorie corrigée à la main est gardée.
  Future<void> updateExpense(
    int id, {
    required int amountCents,
    required String reason,
    int? categoryId,
    DateTime? day,
  }) async {
    final current = await (_db.select(
      _db.expenses,
    )..where((e) => e.id.equals(id))).getSingle();
    final cleanReason = reason.trim();

    var category = current.categoryId;
    var source = current.categorySource;
    if (categoryId != null) {
      category = categoryId;
      source = 'manual';
      await learnCategory(cleanReason, categoryId);
    } else if (cleanReason != current.reason && source == 'auto') {
      category = (await guessCategory(cleanReason)).id;
    }

    await (_db.update(_db.expenses)..where((e) => e.id.equals(id))).write(
      ExpensesCompanion(
        amountCents: Value(amountCents),
        reason: Value(cleanReason),
        categoryId: Value(category),
        categorySource: Value(source),
        // Changer de jour garde l'heure de la dépense.
        createdAt: day == null
            ? const Value.absent()
            : Value(atDay(day, current.createdAt)),
      ),
    );
  }

  /// Corrige la catégorie d'une dépense et retient le choix pour la suite.
  Future<void> setCategory(int expenseId, int categoryId) async {
    final expense = await (_db.select(
      _db.expenses,
    )..where((e) => e.id.equals(expenseId))).getSingle();
    await learnCategory(expense.reason, categoryId);
    await (_db.update(
      _db.expenses,
    )..where((e) => e.id.equals(expenseId))).write(
      ExpensesCompanion(
        categoryId: Value(categoryId),
        categorySource: const Value('manual'),
      ),
    );
  }

  /// Retient qu'une raison (entière, normalisée) va dans une catégorie.
  /// Les prochaines dépenses avec cette raison y seront rangées d'office.
  Future<void> learnCategory(String reason, int categoryId) async {
    final keyword = normalizeReason(reason);
    if (keyword.isEmpty) return;
    await _db
        .into(_db.categoryKeywords)
        .insert(
          CategoryKeywordsCompanion.insert(
            keyword: keyword,
            categoryId: categoryId,
            learned: const Value(true),
          ),
          onConflict: DoUpdate(
            (_) => CategoryKeywordsCompanion(
              categoryId: Value(categoryId),
              learned: const Value(true),
            ),
            target: [_db.categoryKeywords.keyword],
          ),
        );
  }

  /// Supprime une dépense et la renvoie, pour pouvoir annuler.
  Future<Expense> deleteExpense(int id) async {
    final expense = await (_db.select(
      _db.expenses,
    )..where((e) => e.id.equals(id))).getSingle();
    await (_db.delete(_db.expenses)..where((e) => e.id.equals(id))).go();
    return expense;
  }

  /// Remet une dépense supprimée (bouton « Annuler »).
  Future<void> restoreExpense(Expense expense) =>
      _db.into(_db.expenses).insert(expense);

  /// Les totaux par jour entre [start] (inclus) et [end] (exclu).
  /// Un jour sans dépense n'apparaît pas.
  Stream<Map<DateTime, int>> watchDailyTotals(DateTime start, DateTime end) {
    final query = _db.select(_db.expenses)
      ..where(
        (e) =>
            e.createdAt.isBiggerOrEqualValue(start) &
            e.createdAt.isSmallerThanValue(end),
      );
    return query.watch().map(
      (rows) => sumByDay([for (final e in rows) (e.createdAt, e.amountCents)]),
    );
  }

  Stream<List<Category>> watchCategories() {
    final query = _db.select(_db.categories)
      ..orderBy([
        // « Autre » toujours en dernier, même après une catégorie ajoutée.
        (c) => OrderingTerm.asc(c.isFallback),
        (c) => OrderingTerm.asc(c.position),
      ]);
    return query.watch();
  }

  /// Les dernières raisons distinctes, pour les suggestions de l'ajout rapide.
  Future<List<String>> recentReasons({int limit = 4}) async {
    final rows = await _db
        .customSelect(
          'SELECT reason FROM expenses WHERE reason <> \'\' '
          'GROUP BY reason COLLATE NOCASE '
          'ORDER BY MAX(created_at) DESC LIMIT ?',
          variables: [Variable.withInt(limit)],
          readsFrom: {_db.expenses},
        )
        .get();
    return [for (final r in rows) r.read<String>('reason')];
  }
}

/// Regroupe des dépenses par catégorie, du plus gros total au plus petit.
List<CategoryTotal> totalsByCategory(List<ExpenseEntry> entries) {
  final byId = <int, CategoryTotal>{};
  for (final e in entries) {
    final current = byId[e.category.id];
    byId[e.category.id] = CategoryTotal(
      e.category,
      (current?.cents ?? 0) + e.expense.amountCents,
    );
  }
  return byId.values.toList()..sort((a, b) => b.cents.compareTo(a.cents));
}
