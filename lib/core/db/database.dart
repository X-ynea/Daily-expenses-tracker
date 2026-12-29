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

/// Un abonnement : prélevé chaque mois le même jour.
class Subscriptions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// Le prix actuel, en centimes : celui des mois sans prix à eux.
  IntColumn get amountCents => integer()();
  IntColumn get categoryId => integer().references(Categories, #id)();

  /// Le jour du prélèvement (1 à 31 ; ramené au dernier jour des mois courts).
  IntColumn get dayOfMonth => integer()();

  /// Premier mois (le 1er du mois) où l'abonnement apparaît.
  DateTimeColumn get startMonth => dateTime()();

  /// Premier mois où il n'apparaît plus (null : toujours en cours).
  DateTimeColumn get endMonth => dateTime().nullable()();
}

/// Un abonnement pour un mois donné : son prix ce mois-là, et la dépense
/// créée quand on le coche.
@DataClassName('SubscriptionMonth')
class SubscriptionMonths extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get subscriptionId =>
      integer().references(Subscriptions, #id, onDelete: KeyAction.cascade)();

  /// Le 1er du mois.
  DateTimeColumn get month => dateTime()();
  IntColumn get amountCents => integer()();

  /// La dépense ajoutée au calendrier (null : pas coché). Si la dépense est
  /// supprimée ailleurs, le mois redevient « pas coché ».
  IntColumn get expenseId => integer().nullable().references(
    Expenses,
    #id,
    onDelete: KeyAction.setNull,
  )();

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {subscriptionId, month},
  ];
}

@DriftDatabase(
  tables: [
    Categories,
    CategoryKeywords,
    Expenses,
    SmileyLevels,
    Settings,
    Subscriptions,
    SubscriptionMonths,
  ],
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
  int get schemaVersion => 2;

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
    onUpgrade: (m, from, to) async {
      // v2 : suivi des abonnements. Les tables existantes ne changent pas.
      if (from < 2) {
        await m.createTable(subscriptions);
        await m.createTable(subscriptionMonths);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
