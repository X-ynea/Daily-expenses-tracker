import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'seed.dart';

part 'database.g.dart';

@DataClassName('Category')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// Couleur ARGB, ex. 0xFFA3B18A.
  IntColumn get color => integer()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// La catégorie « Autre », utilisée quand rien n'est reconnu.
  BoolColumn get isFallback => boolean().withDefault(const Constant(false))();
}

@DataClassName('CategoryKeyword')
class CategoryKeywords extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get keyword => text().unique()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// true quand le mot-clé vient d'une de tes corrections.
  BoolColumn get learned => boolean().withDefault(const Constant(false))();
}

@DataClassName('Expense')
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Montant en centimes : 1250 = 12,50 €.
  IntColumn get amountCents => integer()();
  TextColumn get reason => text()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// 'auto' (devinée) ou 'manual' (corrigée à la main).
  TextColumn get categorySource => text().withDefault(const Constant('auto'))();
  DateTimeColumn get createdAt => dateTime()();
}

@DataClassName('SmileyLevel')
class SmileyLevels extends Table {
  /// 0 (ravi) … 4 (paniqué).
  IntColumn get level => integer()();

  /// Montant maximum (exclu) en centimes ; null pour le dernier niveau.
  IntColumn get maxCents => integer().nullable()();

  /// Expression choisie dans les réglages.
  IntColumn get faceVariant => integer()();

  @override
  Set<Column<Object>> get primaryKey => {level};
}

@DataClassName('Setting')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [Categories, CategoryKeywords, Expenses, SmileyLevels, Settings],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'depenses_cozy',
              // La popup du widget tourne dans un autre moteur Flutter : les
              // deux partagent la même connexion, et donc les mises à jour.
              native: const DriftNativeOptions(shareAcrossIsolates: true),
            ),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await m.createIndex(
        Index(
          'expenses_created_at',
          'CREATE INDEX expenses_created_at ON expenses (created_at)',
        ),
      );
      await seedDefaults(this);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
