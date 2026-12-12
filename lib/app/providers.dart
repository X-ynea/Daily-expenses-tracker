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

  void show(DateTime day) => state = startOfDay(day);
}

final selectedDayProvider = NotifierProvider<SelectedDay, DateTime>(
  SelectedDay.new,
);

/// Les dépenses d'un jour donné.
final dayEntriesProvider = StreamProvider.family<List<ExpenseEntry>, DateTime>(
  (ref, day) => ref.watch(expenseRepositoryProvider).watchDay(day),
);

/// Les dépenses d'une période (début inclus, fin exclue).
final rangeEntriesProvider =
    StreamProvider.family<List<ExpenseEntry>, (DateTime, DateTime)>(
      (ref, range) =>
          ref.watch(expenseRepositoryProvider).watchRange(range.$1, range.$2),
    );

/// Les dépenses du jour affiché sur l'écran « Aujourd'hui ».
final dayExpensesProvider = Provider<AsyncValue<List<ExpenseEntry>>>(
  (ref) => ref.watch(dayEntriesProvider(ref.watch(selectedDayProvider))),
);

/// Onglet affiché dans la barre du bas (0 = Jour, 1 = Calendrier…).
class HomeTab extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final homeTabProvider = NotifierProvider<HomeTab, int>(HomeTab.new);

/// Totaux par jour sur une période (début inclus, fin exclue).
final dailyTotalsProvider =
    StreamProvider.family<Map<DateTime, int>, (DateTime, DateTime)>(
      (ref, range) => ref
          .watch(expenseRepositoryProvider)
          .watchDailyTotals(range.$1, range.$2),
    );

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
