import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../expenses/expense_repository.dart';

/// Le 1er du mois de [day].
DateTime monthOf(DateTime day) => DateTime(day.year, day.month);

/// Le mois [delta] mois après [month].
DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

/// Le jour de prélèvement dans [month], ramené au dernier jour des mois
/// courts (un abonnement du 31 tombe le 28 ou le 29 février).
DateTime dueDate(DateTime month, int dayOfMonth) {
  final last = DateTime(month.year, month.month + 1, 0).day;
  return DateTime(month.year, month.month, dayOfMonth.clamp(1, last));
}

/// Un abonnement tel qu'il se présente pour un mois.
class SubscriptionLine {
  const SubscriptionLine({
    required this.subscription,
    required this.category,
    required this.month,
    required this.amountCents,
    required this.previousCents,
    required this.expenseId,
  });

  final Subscription subscription;
  final Category category;
  final DateTime month;

  /// Le prix ce mois-ci.
  final int amountCents;

  /// Le prix du mois d'avant, s'il était différent (null sinon).
  final int? previousCents;

  /// La dépense créée en cochant (null : pas coché).
  final int? expenseId;

  bool get paid => expenseId != null;
  DateTime get due => dueDate(month, subscription.dayOfMonth);
}

class SubscriptionRepository {
  SubscriptionRepository(this._db) : _expenses = ExpenseRepository(_db);

  final AppDatabase _db;
  final ExpenseRepository _expenses;

  /// Les abonnements en cours pendant [month], avec leur prix et leur
  /// case cochée : ceux pas encore cochés en haut, puis par date de
  /// prélèvement.
  Stream<List<SubscriptionLine>> watchMonth(DateTime month) {
    month = monthOf(month);
    final previous = addMonths(month, -1);
    final s = _db.subscriptions;
    final current = _db.alias(_db.subscriptionMonths, 'current_month');
    final before = _db.alias(_db.subscriptionMonths, 'previous_month');
    final query =
        _db.select(s).join([
            innerJoin(
              _db.categories,
              _db.categories.id.equalsExp(s.categoryId),
            ),
            leftOuterJoin(
              current,
              current.subscriptionId.equalsExp(s.id) &
                  current.month.equals(month),
            ),
            leftOuterJoin(
              before,
              before.subscriptionId.equalsExp(s.id) &
                  before.month.equals(previous),
            ),
          ])
          ..where(
            s.startMonth.isSmallerOrEqualValue(month) &
                (s.endMonth.isNull() | s.endMonth.isBiggerThanValue(month)),
          )
          ..orderBy([OrderingTerm.asc(s.dayOfMonth), OrderingTerm.asc(s.name)]);

    return query.watch().map((rows) {
      final lines = [
        for (final row in rows)
          () {
            final sub = row.readTable(s);
            final thisMonth = row.readTableOrNull(current);
            final lastMonth = row.readTableOrNull(before);
            final amount = thisMonth?.amountCents ?? sub.amountCents;
            final hadLastMonth = !sub.startMonth.isAfter(previous);
            final prev = lastMonth?.amountCents ?? sub.amountCents;
            return SubscriptionLine(
              subscription: sub,
              category: row.readTable(_db.categories),
              month: month,
              amountCents: amount,
              previousCents: hadLastMonth && prev != amount ? prev : null,
              expenseId: thisMonth?.expenseId,
            );
          }(),
      ];
      // Ceux qui restent à cocher d'abord ; dans chaque groupe, par date.
      lines.sort(
        (a, b) => a.paid != b.paid
            ? (a.paid ? 1 : -1)
            : a.subscription.dayOfMonth != b.subscription.dayOfMonth
            ? a.subscription.dayOfMonth.compareTo(b.subscription.dayOfMonth)
            : a.subscription.name.compareTo(b.subscription.name),
      );
      return lines;
    });
  }

  /// Ajoute un abonnement, présent à partir de [fromMonth].
  Future<int> add({
    required String name,
    required int amountCents,
    required int dayOfMonth,
    required int categoryId,
    required DateTime fromMonth,
  }) {
    return _db
        .into(_db.subscriptions)
        .insert(
          SubscriptionsCompanion.insert(
            name: name.trim(),
            amountCents: amountCents,
            dayOfMonth: dayOfMonth,
            categoryId: categoryId,
            startMonth: monthOf(fromMonth),
          ),
        );
  }

  /// Modifie le nom, le jour ou la catégorie. Le prix se change mois par
  /// mois avec [setPrice].
  Future<void> update(
    int id, {
    required String name,
    required int dayOfMonth,
    required int categoryId,
  }) {
    return (_db.update(_db.subscriptions)..where((s) => s.id.equals(id))).write(
      SubscriptionsCompanion(
        name: Value(name.trim()),
        dayOfMonth: Value(dayOfMonth),
        categoryId: Value(categoryId),
      ),
    );
  }

  /// Change le prix de [month]. Le mois d'avant garde son ancien prix ;
  /// pour le mois en cours ou un mois à venir, le nouveau prix vaut aussi
  /// pour les mois suivants. Si le mois était coché, sa dépense suit.
  Future<void> setPrice(
    int id,
    DateTime month,
    int amountCents, {
    DateTime? now,
  }) async {
    month = monthOf(month);
    final previous = addMonths(month, -1);
    await _db.transaction(() async {
      final sub = await _subscription(id);
      if (!sub.startMonth.isAfter(previous)) {
        final old = await _record(id, previous);
        if (old == null) {
          await _db
              .into(_db.subscriptionMonths)
              .insert(
                SubscriptionMonthsCompanion.insert(
                  subscriptionId: id,
                  month: previous,
                  amountCents: await _priceFor(sub, previous),
                ),
              );
        }
      }
      final record = await _record(id, month);
      if (record == null) {
        await _db
            .into(_db.subscriptionMonths)
            .insert(
              SubscriptionMonthsCompanion.insert(
                subscriptionId: id,
                month: month,
                amountCents: amountCents,
              ),
            );
      } else {
        await (_db.update(
          _db.subscriptionMonths,
        )..where((r) => r.id.equals(record.id))).write(
          SubscriptionMonthsCompanion(amountCents: Value(amountCents)),
        );
        if (record.expenseId case final expenseId?) {
          await (_db.update(_db.expenses)..where((e) => e.id.equals(expenseId)))
              .write(ExpensesCompanion(amountCents: Value(amountCents)));
        }
      }
      if (!month.isBefore(monthOf(now ?? DateTime.now()))) {
        await (_db.update(_db.subscriptions)..where((s) => s.id.equals(id)))
            .write(SubscriptionsCompanion(amountCents: Value(amountCents)));
      }
    });
  }

  /// Coche ou décoche [month]. Cocher ajoute la dépense au calendrier, au
  /// jour du prélèvement ; décocher la retire.
  Future<void> setPaid(int id, DateTime month, bool paid) async {
    month = monthOf(month);
    await _db.transaction(() async {
      final sub = await _subscription(id);
      final record = await _record(id, month);
      if (paid) {
        if (record?.expenseId != null) return;
        final amount = record?.amountCents ?? sub.amountCents;
        final day = dueDate(month, sub.dayOfMonth);
        final expenseId = await _expenses.addExpense(
          amountCents: amount,
          reason: sub.name,
          at: DateTime(day.year, day.month, day.day, 12),
          categoryId: sub.categoryId,
        );
        if (record == null) {
          await _db
              .into(_db.subscriptionMonths)
              .insert(
                SubscriptionMonthsCompanion.insert(
                  subscriptionId: id,
                  month: month,
                  amountCents: amount,
                  expenseId: Value(expenseId),
                ),
              );
        } else {
          await (_db.update(_db.subscriptionMonths)
                ..where((r) => r.id.equals(record.id)))
              .write(SubscriptionMonthsCompanion(expenseId: Value(expenseId)));
        }
      } else if (record?.expenseId case final expenseId?) {
        // La suppression de la dépense remet expenseId à null.
        await (_db.delete(
          _db.expenses,
        )..where((e) => e.id.equals(expenseId))).go();
      }
    });
  }

  /// Archive un abonnement (fin d'abonnement) : [month] est son dernier
  /// mois ; il n'apparaît plus ensuite. Les mois cochés restent.
  Future<void> archive(int id, DateTime month) =>
      (_db.update(_db.subscriptions)..where((s) => s.id.equals(id))).write(
        SubscriptionsCompanion(endMonth: Value(addMonths(monthOf(month), 1))),
      );

  /// Remet un abonnement archivé en cours.
  Future<void> reactivate(int id) =>
      (_db.update(_db.subscriptions)..where((s) => s.id.equals(id))).write(
        const SubscriptionsCompanion(endMonth: Value(null)),
      );

  /// Supprime un abonnement pour de bon, avec ses prix mois par mois. Les
  /// dépenses déjà ajoutées au calendrier restent.
  Future<void> delete(int id) =>
      (_db.delete(_db.subscriptions)..where((s) => s.id.equals(id))).go();

  /// Les abonnements terminés au plus tard en [month], du plus récent au
  /// plus ancien, avec leur catégorie.
  Stream<List<(Subscription, Category)>> watchArchived(DateTime month) {
    final s = _db.subscriptions;
    final query =
        _db.select(s).join([
            innerJoin(
              _db.categories,
              _db.categories.id.equalsExp(s.categoryId),
            ),
          ])
          ..where(s.endMonth.isSmallerOrEqualValue(monthOf(month)))
          ..orderBy([OrderingTerm.desc(s.endMonth), OrderingTerm.asc(s.name)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (row.readTable(s), row.readTable(_db.categories)),
      ],
    );
  }

  /// Les prélèvements pas encore cochés, de [from] à [until] (inclus),
  /// avec leur prix : pour les rappels.
  Future<List<({Subscription subscription, DateTime due, int amountCents})>>
  unpaidDueDates(DateTime from, DateTime until) async {
    final result =
        <({Subscription subscription, DateTime due, int amountCents})>[];
    final subs = await _db.select(_db.subscriptions).get();
    for (
      var month = monthOf(from);
      !month.isAfter(until);
      month = addMonths(month, 1)
    ) {
      for (final sub in subs) {
        if (sub.startMonth.isAfter(month)) continue;
        if (sub.endMonth case final end? when !end.isAfter(month)) continue;
        final due = dueDate(month, sub.dayOfMonth);
        if (due.isBefore(DateTime(from.year, from.month, from.day)) ||
            due.isAfter(until)) {
          continue;
        }
        final record = await _record(sub.id, month);
        if (record?.expenseId == null) {
          result.add((
            subscription: sub,
            due: due,
            amountCents: record?.amountCents ?? sub.amountCents,
          ));
        }
      }
    }
    return result;
  }

  Future<Subscription> _subscription(int id) => (_db.select(
    _db.subscriptions,
  )..where((s) => s.id.equals(id))).getSingle();

  Future<SubscriptionMonth?> _record(int id, DateTime month) =>
      (_db.select(_db.subscriptionMonths)
            ..where((r) => r.subscriptionId.equals(id) & r.month.equals(month)))
          .getSingleOrNull();

  Future<int> _priceFor(Subscription sub, DateTime month) async =>
      (await _record(sub.id, month))?.amountCents ?? sub.amountCents;

  /// Se déclenche à chaque changement des abonnements, de leurs mois ou
  /// des dépenses (une dépense supprimée peut décocher un mois).
  Stream<void> watchChanges() => _db.tableUpdates(
    TableUpdateQuery.onAllTables([
      _db.subscriptions,
      _db.subscriptionMonths,
      _db.expenses,
    ]),
  );
}
