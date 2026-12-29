import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/features/categories/category_repository.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:depenses_cozy/features/subscriptions/subscription_reminders.dart';
import 'package:depenses_cozy/features/subscriptions/subscription_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SubscriptionRepository subs;
  late ExpenseRepository expenses;
  late Category loisirs;
  final dec = DateTime(2026, 12);
  final jan = DateTime(2027, 1);
  final feb = DateTime(2027, 2);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    subs = SubscriptionRepository(db);
    expenses = ExpenseRepository(db);
    loisirs = (await expenses.watchCategories().first).firstWhere(
      (c) => c.name == 'Loisirs',
    );
  });

  tearDown(() => db.close());

  Future<int> netflix({int day = 5, DateTime? from}) => subs.add(
    name: 'Netflix',
    amountCents: 1399,
    dayOfMonth: day,
    categoryId: loisirs.id,
    fromMonth: from ?? dec,
  );

  test('un abonnement apparaît à partir de son premier mois', () async {
    await netflix();
    expect(await subs.watchMonth(DateTime(2026, 11)).first, isEmpty);
    final lines = await subs.watchMonth(jan).first;
    expect(lines.single.subscription.name, 'Netflix');
    expect(lines.single.amountCents, 1399);
    expect(lines.single.paid, isFalse);
    expect(lines.single.previousCents, isNull);
  });

  test('ceux pas encore cochés en haut, puis par date', () async {
    Future<int> add(String name, int day) => subs.add(
      name: name,
      amountCents: 1000,
      dayOfMonth: day,
      categoryId: loisirs.id,
      fromMonth: dec,
    );
    final forfait = await add('Forfait', 2);
    await add('Spotify', 20);
    final salle = await add('Salle', 10);
    await add('Netflix', 5);
    await subs.setPaid(forfait, dec, true);
    await subs.setPaid(salle, dec, true);

    final names = [
      for (final l in await subs.watchMonth(dec).first) l.subscription.name,
    ];
    expect(names, ['Netflix', 'Spotify', 'Forfait', 'Salle']);
  });

  test('cocher ajoute la dépense au jour du prélèvement', () async {
    final id = await netflix();
    await subs.setPaid(id, dec, true);

    final day = await expenses.watchDay(DateTime(2026, 12, 5)).first;
    expect(day.single.expense.reason, 'Netflix');
    expect(day.single.expense.amountCents, 1399);
    expect(day.single.category.id, loisirs.id);
    expect((await subs.watchMonth(dec).first).single.paid, isTrue);

    // Décocher la retire.
    await subs.setPaid(id, dec, false);
    expect(await expenses.watchDay(DateTime(2026, 12, 5)).first, isEmpty);
    expect((await subs.watchMonth(dec).first).single.paid, isFalse);
  });

  test('un prélèvement du 31 tombe le dernier jour des mois courts', () async {
    final id = await netflix(day: 31);
    await subs.setPaid(id, feb, true);
    final day = await expenses.watchDay(DateTime(2027, 2, 28)).first;
    expect(day.single.expense.reason, 'Netflix');
    expect(dueDate(DateTime(2028, 2), 31), DateTime(2028, 2, 29));
  });

  test('supprimer la dépense ailleurs décoche le mois', () async {
    final id = await netflix();
    await subs.setPaid(id, dec, true);
    final expenseId = (await subs.watchMonth(dec).first).single.expenseId!;
    await expenses.deleteExpense(expenseId);
    expect((await subs.watchMonth(dec).first).single.paid, isFalse);
  });

  test('un nouveau prix : le mois d’avant garde l’ancien', () async {
    final id = await netflix();
    await subs.setPrice(id, jan, 1599, now: DateTime(2027, 1, 3));

    expect((await subs.watchMonth(dec).first).single.amountCents, 1399);
    final january = (await subs.watchMonth(jan).first).single;
    expect(january.amountCents, 1599);
    expect(january.previousCents, 1399);
    // Les mois suivants prennent le nouveau prix, sans ancien prix affiché.
    final february = (await subs.watchMonth(feb).first).single;
    expect(february.amountCents, 1599);
    expect(february.previousCents, isNull);
  });

  test('corriger le prix d’un mois passé ne change que ce mois', () async {
    final id = await netflix();
    await subs.setPrice(id, dec, 1299, now: DateTime(2027, 1, 10));
    expect((await subs.watchMonth(dec).first).single.amountCents, 1299);
    expect((await subs.watchMonth(jan).first).single.amountCents, 1399);
  });

  test('changer le prix d’un mois coché met sa dépense à jour', () async {
    final id = await netflix();
    await subs.setPaid(id, dec, true);
    await subs.setPrice(id, dec, 1499, now: DateTime(2026, 12, 6));
    final day = await expenses.watchDay(DateTime(2026, 12, 5)).first;
    expect(day.single.expense.amountCents, 1499);
  });

  test(
    'archiver : le mois choisi est le dernier, les cochés restent',
    () async {
      final id = await netflix();
      await subs.setPaid(id, dec, true);
      await subs.archive(id, dec);

      expect((await subs.watchMonth(dec).first).single.paid, isTrue);
      expect(await subs.watchMonth(jan).first, isEmpty);
      expect(await subs.watchArchived(dec).first, isEmpty);
      final archived = await subs.watchArchived(jan).first;
      expect(archived.single.$1.name, 'Netflix');
      expect(archived.single.$2.id, loisirs.id);

      // Plus de rappel après la fin.
      final dues = await subs.unpaidDueDates(
        DateTime(2027, 1, 1),
        DateTime(2027, 3, 31),
      );
      expect(dues, isEmpty);

      // Réactiver le remet en cours.
      await subs.reactivate(id);
      expect(await subs.watchMonth(feb).first, hasLength(1));
      expect(await subs.watchArchived(feb).first, isEmpty);
    },
  );

  test('supprimer pour de bon : les dépenses restent', () async {
    final id = await netflix();
    await subs.setPaid(id, dec, true);
    await subs.setPrice(id, jan, 1599, now: DateTime(2026, 12, 15));
    await subs.archive(id, jan);
    await subs.delete(id);

    expect(await db.select(db.subscriptions).get(), isEmpty);
    expect(await db.select(db.subscriptionMonths).get(), isEmpty);
    expect(await expenses.watchDay(DateTime(2026, 12, 5)).first, hasLength(1));
  });

  test('supprimer sa catégorie range l’abonnement dans « Autre »', () async {
    final animaux = await CategoryRepository(db).add('Animaux', 0xFFE0B458);
    await subs.add(
      name: 'Croquettes',
      amountCents: 2500,
      dayOfMonth: 2,
      categoryId: animaux.id,
      fromMonth: dec,
    );
    await CategoryRepository(db).delete(animaux.id);
    expect((await subs.watchMonth(dec).first).single.category.name, 'Autre');
  });

  test('les rappels : prélèvements pas encore cochés', () async {
    final id = await netflix();
    await subs.add(
      name: 'Spotify',
      amountCents: 1199,
      dayOfMonth: 20,
      categoryId: loisirs.id,
      fromMonth: dec,
    );
    await subs.setPaid(id, dec, true);
    await subs.setPrice(id, jan, 1599, now: DateTime(2026, 12, 15));

    final dues = await subs.unpaidDueDates(
      DateTime(2026, 12, 1),
      DateTime(2027, 1, 31),
    );
    expect(
      [for (final d in dues) (d.subscription.name, d.due, d.amountCents)],
      unorderedEquals([
        ('Spotify', DateTime(2026, 12, 20), 1199),
        ('Netflix', DateTime(2027, 1, 5), 1599),
        ('Spotify', DateTime(2027, 1, 20), 1199),
      ]),
    );

    expect(reminderTime(DateTime(2026, 12, 31)), DateTime(2027, 1, 1, 10));
    final text = reminderText('Spotify', 1199);
    expect(text.title, 'Abonnement Spotify');
    expect(text.body, contains('11,99 €'));
  });
}
