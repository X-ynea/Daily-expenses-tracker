import 'package:drift/drift.dart';

import '../../core/db/database.dart';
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

class ExpenseRepository {
  ExpenseRepository(this._db);

  final AppDatabase _db;

  /// Les dépenses d'une journée, les plus récentes en premier.
  Stream<List<ExpenseEntry>> watchDay(DateTime day) {
    final start = startOfDay(day);
    final end = start.add(const Duration(days: 1));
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

  Future<int> addExpense({
    required int amountCents,
    required String reason,
    DateTime? at,
  }) async {
    final cleanReason = reason.trim();
    final category = await guessCategory(cleanReason);
    return _db
        .into(_db.expenses)
        .insert(
          ExpensesCompanion.insert(
            amountCents: amountCents,
            reason: cleanReason,
            categoryId: category.id,
            createdAt: at ?? DateTime.now(),
          ),
        );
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
