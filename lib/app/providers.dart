import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import '../core/smiley_scale.dart';
import '../features/expenses/expense_repository.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => ExpenseRepository(ref.watch(databaseProvider)),
);

/// Le jour affiché sur l'écran « Aujourd'hui » (on peut remonter dans le temps).
class SelectedDay extends Notifier<DateTime> {
  @override
  DateTime build() => startOfDay(DateTime.now());

  void previous() => state = state.subtract(const Duration(days: 1));

  void next() {
    final candidate = state.add(const Duration(days: 1));
    if (!candidate.isAfter(startOfDay(DateTime.now()))) state = candidate;
  }

  void today() => state = startOfDay(DateTime.now());
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(
  SelectedDay.new,
);

final dayExpensesProvider = StreamProvider<List<ExpenseEntry>>((ref) {
  final day = ref.watch(selectedDayProvider);
  return ref.watch(expenseRepositoryProvider).watchDay(day);
});

final categoriesProvider = StreamProvider<List<Category>>(
  (ref) => ref.watch(expenseRepositoryProvider).watchCategories(),
);

/// Seuils des smileys de dépense, lus depuis la base (réglables à l'étape 5).
final expenseThresholdsProvider = StreamProvider<List<int>>((ref) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.smileyLevels)
    ..orderBy([(l) => OrderingTerm.asc(l.level)]);
  return query.watch().map(
    (levels) => [
      for (final l in levels)
        if (l.maxCents != null) l.maxCents!,
    ],
  );
});

/// Les seuils actuels, avec les valeurs par défaut le temps du chargement.
List<int> currentExpenseThresholds(WidgetRef ref) =>
    ref.watch(expenseThresholdsProvider).value ?? defaultExpenseThresholds;
