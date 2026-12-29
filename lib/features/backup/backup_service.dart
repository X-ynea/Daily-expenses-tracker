import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart';

import '../../core/db/database.dart';

/// Ce qu'on sait d'un fichier de sauvegarde avant de le restaurer.
class BackupInfo {
  const BackupInfo({
    required this.createdAt,
    required this.expenseCount,
    required this.data,
  });

  final DateTime createdAt;
  final int expenseCount;
  final Map<String, dynamic> data;
}

/// Sauvegarde et restauration de toute la base dans un fichier JSON :
/// dépenses, catégories, mots-clés appris, seuils et réglages.
class BackupService {
  BackupService(this.db);

  final AppDatabase db;

  static const formatName = 'depenses-cozy';

  /// v2 : abonnements. Une sauvegarde v1 se restaure sans abonnement.
  static const formatVersion = 2;

  /// Le contenu complet de la base, prêt à écrire dans un fichier.
  Future<Uint8List> export({DateTime? now}) async {
    final expenses = await db.select(db.expenses).get();
    final json = {
      'format': formatName,
      'version': formatVersion,
      'createdAt': (now ?? DateTime.now()).toIso8601String(),
      'categories': [
        for (final c in await db.select(db.categories).get()) c.toJson(),
      ],
      'categoryKeywords': [
        for (final k in await db.select(db.categoryKeywords).get()) k.toJson(),
      ],
      'expenses': [for (final e in expenses) e.toJson()],
      'smileyLevels': [
        for (final l in await db.select(db.smileyLevels).get()) l.toJson(),
      ],
      'settings': [
        for (final s in await db.select(db.settings).get()) s.toJson(),
      ],
      'subscriptions': [
        for (final s in await db.select(db.subscriptions).get()) s.toJson(),
      ],
      'subscriptionMonths': [
        for (final m in await db.select(db.subscriptionMonths).get())
          m.toJson(),
      ],
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent(' ').convert(json)),
    );
  }

  /// Lit un fichier de sauvegarde ; [FormatException] s'il n'en est pas un.
  static BackupInfo parse(Uint8List bytes) {
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw const FormatException('Ce fichier n’est pas une sauvegarde.');
    }
    if (decoded is! Map<String, dynamic> || decoded['format'] != formatName) {
      throw const FormatException('Ce fichier n’est pas une sauvegarde.');
    }
    final version = decoded['version'];
    if (version is! int || version > formatVersion) {
      throw const FormatException(
        'Cette sauvegarde vient d’une version plus récente de l’app.',
      );
    }
    for (final key in const [
      'categories',
      'categoryKeywords',
      'expenses',
      'smileyLevels',
      'settings',
    ]) {
      if (decoded[key] is! List) {
        throw const FormatException('Cette sauvegarde est incomplète.');
      }
    }
    for (final key in const ['subscriptions', 'subscriptionMonths']) {
      final value = decoded[key];
      if (version >= 2 && value is! List) {
        throw const FormatException('Cette sauvegarde est incomplète.');
      }
      decoded[key] = value ?? const [];
    }
    final createdAt = DateTime.tryParse('${decoded['createdAt']}');
    if (createdAt == null) {
      throw const FormatException('Cette sauvegarde est incomplète.');
    }
    return BackupInfo(
      createdAt: createdAt,
      expenseCount: (decoded['expenses'] as List).length,
      data: decoded,
    );
  }

  /// Remplace toutes les données par celles de la sauvegarde. Tout ou rien :
  /// si une ligne est invalide, la base reste comme avant.
  Future<void> restore(BackupInfo backup) async {
    List<T> rows<T>(String key, T Function(Map<String, dynamic>) fromJson) => [
      for (final row in backup.data[key] as List)
        fromJson(Map<String, dynamic>.from(row as Map)),
    ];

    final categories = rows('categories', Category.fromJson);
    final keywords = rows('categoryKeywords', CategoryKeyword.fromJson);
    final expenses = rows('expenses', Expense.fromJson);
    final levels = rows('smileyLevels', SmileyLevel.fromJson);
    final settings = rows('settings', Setting.fromJson);
    final subscriptions = rows('subscriptions', Subscription.fromJson);
    final months = rows('subscriptionMonths', SubscriptionMonth.fromJson);

    await db.transaction(() async {
      await db.delete(db.subscriptionMonths).go();
      await db.delete(db.subscriptions).go();
      await db.delete(db.expenses).go();
      await db.delete(db.categoryKeywords).go();
      await db.delete(db.categories).go();
      await db.delete(db.smileyLevels).go();
      await db.delete(db.settings).go();
      await db.batch((b) {
        b.insertAll(db.categories, categories);
        b.insertAll(db.categoryKeywords, keywords);
        b.insertAll(db.expenses, expenses);
        b.insertAll(db.smileyLevels, levels);
        b.insertAll(db.settings, settings);
        b.insertAll(db.subscriptions, subscriptions);
        b.insertAll(db.subscriptionMonths, months);
      });
    });
  }
}
