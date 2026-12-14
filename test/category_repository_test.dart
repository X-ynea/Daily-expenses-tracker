import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/features/categories/category_repository.dart';
import 'package:depenses_cozy/features/expenses/expense_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late CategoryRepository categories;
  late ExpenseRepository expenses;
  final at = DateTime(2026, 12, 14, 9);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    categories = CategoryRepository(db);
    expenses = ExpenseRepository(db);
  });

  tearDown(() => db.close());

  test('une catégorie ajoutée se place avant « Autre »', () async {
    final color = await categories.freeColor();
    final animaux = await categories.add('  Animaux ', color);
    expect(animaux.name, 'Animaux');
    final names = [
      for (final c in await expenses.watchCategories().first) c.name,
    ];
    expect(names.last, 'Autre');
    expect(names[names.length - 2], 'Animaux');
    // La couleur proposée n'était pas déjà prise.
    expect(
      (await expenses.watchCategories().first).where((c) => c.color == color),
      hasLength(1),
    );
  });

  test('le nom de la catégorie sert de mot-clé', () async {
    final animaux = await categories.add('Animaux', 0xFFE0B458);
    final id = await expenses.addExpense(
      amountCents: 1599,
      reason: 'Croquettes animaux',
      at: at,
    );
    final day = await expenses.watchDay(at).first;
    expect(day.singleWhere((e) => e.expense.id == id).category.id, animaux.id);
  });

  test('pas de nom vide ni de doublon', () async {
    expect(
      () => categories.add('   ', 0xFFE0B458),
      throwsA(isA<CategoryNameException>()),
    );
    expect(
      () => categories.add('courses', 0xFFE0B458),
      throwsA(isA<CategoryNameException>()),
    );
    expect(
      () => categories.add('Cafe & Boulangerie', 0xFFE0B458),
      throwsA(isA<CategoryNameException>()),
    );
  });

  test('renommer et changer la couleur', () async {
    final c = await categories.add('Animaux', 0xFFE0B458);
    await categories.update(c.id, name: 'Chat', color: 0xFFD99199);
    final all = await expenses.watchCategories().first;
    final updated = all.singleWhere((x) => x.id == c.id);
    expect(updated.name, 'Chat');
    expect(updated.color, 0xFFD99199);
    // Garder son propre nom n'est pas un doublon.
    await categories.update(c.id, name: 'chat', color: 0xFFD99199);
  });

  test('supprimer range ses dépenses dans « Autre »', () async {
    final c = await categories.add('Animaux', 0xFFE0B458);
    await expenses.addExpense(
      amountCents: 800,
      reason: 'Litière',
      at: at,
      categoryId: c.id,
    );
    expect(await categories.expenseCount(c.id), 1);

    await categories.delete(c.id);

    final day = await expenses.watchDay(at).first;
    expect(day.single.category.name, 'Autre');
    // La correction apprise vers « Animaux » est oubliée.
    expect((await expenses.guessCategory('Litière')).name, 'Autre');
    expect(
      (await expenses.watchCategories().first).map((x) => x.name),
      isNot(contains('Animaux')),
    );
  });

  test('« Autre » ne se supprime pas', () async {
    final autre = (await expenses.watchCategories().first).last;
    expect(autre.isFallback, isTrue);
    expect(() => categories.delete(autre.id), throwsStateError);
  });
}
