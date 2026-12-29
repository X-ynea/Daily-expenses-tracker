import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../expenses/categorizer.dart';

/// Couleurs proposées pour une catégorie : douces, dans les tons de l'app.
const categoryPalette = <int>[
  0xFF7E5F4C,
  0xFFA3B18A,
  0xFFD9AE85,
  0xFF8FA6AE,
  0xFFC96F53,
  0xFFB89BB3,
  0xFFCDB89A,
  0xFFE0B458,
  0xFFD99199,
  0xFF7FA39A,
  0xFFA497C4,
  0xFFA8714F,
];

/// Pourquoi une catégorie n'a pas pu être enregistrée.
class CategoryNameException implements Exception {
  const CategoryNameException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Ajouter, modifier et supprimer des catégories. « Autre » (la catégorie
/// de repli) reste toujours là, et toujours en dernier.
class CategoryRepository {
  CategoryRepository(this._db);

  final AppDatabase _db;

  /// Ajoute une catégorie en fin de liste (avant « Autre »). Son nom sert
  /// aussi de mot-clé : « Animaux » range d'office les dépenses « animaux ».
  Future<Category> add(String name, int color) async {
    final clean = await _checkName(name);
    return _db.transaction(() async {
      final last = await (_db.selectOnly(
        _db.categories,
      )..addColumns([_db.categories.position.max()])).getSingle();
      final position = (last.read(_db.categories.position.max()) ?? -1) + 1;
      final id = await _db
          .into(_db.categories)
          .insert(
            CategoriesCompanion.insert(
              name: clean,
              color: color,
              position: Value(position),
            ),
          );
      await _addNameKeyword(clean, id);
      return (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(id))).getSingle();
    });
  }

  /// Renomme une catégorie et/ou change sa couleur.
  Future<void> update(
    int id, {
    required String name,
    required int color,
  }) async {
    final clean = await _checkName(name, except: id);
    await _db.transaction(() async {
      await (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(name: Value(clean), color: Value(color)),
      );
      await _addNameKeyword(clean, id);
    });
  }

  /// Le nombre de dépenses rangées dans une catégorie.
  Future<int> expenseCount(int id) async {
    final count = _db.expenses.id.count();
    final row =
        await (_db.selectOnly(_db.expenses)
              ..addColumns([count])
              ..where(_db.expenses.categoryId.equals(id)))
            .getSingle();
    return row.read(count) ?? 0;
  }

  /// Supprime une catégorie : ses dépenses et abonnements passent dans
  /// « Autre », et ses
  /// mots-clés sont oubliés. « Autre » ne peut pas être supprimée.
  Future<void> delete(int id) async {
    await _db.transaction(() async {
      final category = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(id))).getSingle();
      if (category.isFallback) {
        throw StateError('La catégorie de repli ne se supprime pas.');
      }
      final fallback = await (_db.select(
        _db.categories,
      )..where((c) => c.isFallback.equals(true))).getSingle();
      await (_db.update(
        _db.expenses,
      )..where((e) => e.categoryId.equals(id))).write(
        ExpensesCompanion(
          categoryId: Value(fallback.id),
          categorySource: const Value('auto'),
        ),
      );
      await (_db.update(_db.subscriptions)
            ..where((s) => s.categoryId.equals(id)))
          .write(SubscriptionsCompanion(categoryId: Value(fallback.id)));
      await (_db.delete(
        _db.categoryKeywords,
      )..where((k) => k.categoryId.equals(id))).go();
      await (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go();
    });
  }

  /// Une couleur de la palette pas encore prise, si possible.
  Future<int> freeColor() async {
    final used = {
      for (final c in await _db.select(_db.categories).get()) c.color,
    };
    return categoryPalette.firstWhere(
      (c) => !used.contains(c),
      orElse: () => categoryPalette.first,
    );
  }

  Future<String> _checkName(String name, {int? except}) async {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) {
      throw const CategoryNameException('Donne un nom à la catégorie.');
    }
    if (clean.length > 30) {
      throw const CategoryNameException('Le nom est trop long (30 lettres).');
    }
    final key = normalizeReason(clean);
    for (final c in await _db.select(_db.categories).get()) {
      if (c.id != except && normalizeReason(c.name) == key) {
        throw CategoryNameException('« ${c.name} » existe déjà.');
      }
    }
    return clean;
  }

  Future<void> _addNameKeyword(String name, int id) async {
    final keyword = normalizeReason(name);
    if (keyword.isEmpty) return;
    await _db
        .into(_db.categoryKeywords)
        .insert(
          CategoryKeywordsCompanion.insert(keyword: keyword, categoryId: id),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
