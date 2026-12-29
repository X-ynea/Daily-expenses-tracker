import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/db/database.dart';
import '../core/smiley_scale.dart';
import '../features/backup/backup_service.dart';
import '../features/categories/category_repository.dart';
import '../features/settings/settings_repository.dart';
import '../features/subscriptions/subscription_repository.dart';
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

/// L'index de l'onglet Abonnements dans la barre du bas.
const subscriptionsTab = 2;

/// Le mois affiché sur la page Abonnements (le 1er du mois).
class SubscriptionsMonth extends Notifier<DateTime> {
  @override
  DateTime build() => monthOf(DateTime.now());

  void show(DateTime month) => state = monthOf(month);

  void shift(int delta) => state = addMonths(state, delta);
}

final subscriptionsMonthProvider =
    NotifierProvider<SubscriptionsMonth, DateTime>(SubscriptionsMonth.new);

/// Le jour sélectionné dans le calendrier (null : aucun, par exemple en vue
/// année). Le bouton + y ajoute la dépense quand on est sur le calendrier.
class CalendarSelectedDay extends Notifier<DateTime?> {
  @override
  DateTime? build() => startOfDay(DateTime.now());

  void select(DateTime? day) => state = day == null ? null : startOfDay(day);
}

final calendarSelectedDayProvider =
    NotifierProvider<CalendarSelectedDay, DateTime?>(CalendarSelectedDay.new);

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

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

/// Le style de smileys choisi dans les réglages.
final smileyStyleProvider = StreamProvider<SmileyStyle>(
  (ref) => ref.watch(settingsRepositoryProvider).watchStyle(),
);

/// Les seuils d'une échelle (dépense, jour, mois).
final thresholdsProvider = StreamProvider.family<List<int>, ThresholdScale>(
  (ref, scale) => ref.watch(settingsRepositoryProvider).watchThresholds(scale),
);

/// Les seuils actuels, avec les valeurs par défaut le temps du chargement.
List<int> currentThresholds(WidgetRef ref, ThresholdScale scale) =>
    ref.watch(thresholdsProvider(scale)).value ?? scale.defaults;

List<int> currentExpenseThresholds(WidgetRef ref) =>
    currentThresholds(ref, ThresholdScale.expense);

/// Sauvegarde et restauration de toute la base.
final backupServiceProvider = Provider<BackupService>(
  (ref) => BackupService(ref.watch(databaseProvider)),
);

/// Ajouter, modifier et supprimer des catégories.
final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => CategoryRepository(ref.watch(databaseProvider)),
);

/// Les abonnements.
final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => SubscriptionRepository(ref.watch(databaseProvider)),
);

/// Les abonnements d'un mois (le 1er du mois).
final subscriptionMonthProvider =
    StreamProvider.family<List<SubscriptionLine>, DateTime>(
      (ref, month) =>
          ref.watch(subscriptionRepositoryProvider).watchMonth(month),
    );

/// Les abonnements terminés, vus depuis un mois.
final archivedSubscriptionsProvider =
    StreamProvider.family<List<(Subscription, Category)>, DateTime>(
      (ref, month) =>
          ref.watch(subscriptionRepositoryProvider).watchArchived(month),
    );
