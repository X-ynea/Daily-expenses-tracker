import 'package:drift/drift.dart';

import '../../core/db/database.dart';
import '../../core/smiley_scale.dart';

/// Réglages : style des smileys et seuils des trois échelles.
///
/// Les seuils des dépenses sont dans la table smiley_levels (créée dès
/// l'étape 1) ; ceux des jours et des mois, et le style, dans settings.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const styleKey = 'smiley_style';
  static String thresholdsKey(ThresholdScale scale) =>
      'thresholds_${scale.name}';

  Stream<String?> _watchValue(String key) {
    final query = _db.select(_db.settings)..where((s) => s.key.equals(key));
    return query.watchSingleOrNull().map((row) => row?.value);
  }

  Future<void> _setValue(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  Stream<SmileyStyle> watchStyle() =>
      _watchValue(styleKey)
          .map((v) => SmileyStyle.values.asNameMap()[v] ?? SmileyStyle.ronds);

  Future<void> setStyle(SmileyStyle style) => _setValue(styleKey, style.name);

  Stream<List<int>> watchThresholds(ThresholdScale scale) {
    if (scale == ThresholdScale.expense) {
      final query = _db.select(_db.smileyLevels)
        ..orderBy([(l) => OrderingTerm.asc(l.level)]);
      return query.watch().map((levels) {
        final t = [
          for (final l in levels)
            if (l.maxCents != null) l.maxCents!,
        ];
        return validThresholds(t) ? t : scale.defaults;
      });
    }
    return _watchValue(thresholdsKey(scale)).map((v) {
      final t = v?.split(',').map(int.tryParse).whereType<int>().toList();
      return t != null && validThresholds(t) ? t : scale.defaults;
    });
  }

  /// Enregistre des seuils ; refuse (false) s'ils ne sont pas croissants.
  Future<bool> setThresholds(ThresholdScale scale, List<int> thresholds) async {
    if (!validThresholds(thresholds)) return false;
    if (scale == ThresholdScale.expense) {
      await _db.transaction(() async {
        for (final (level, cents) in thresholds.indexed) {
          await (_db.update(_db.smileyLevels)
                ..where((l) => l.level.equals(level)))
              .write(SmileyLevelsCompanion(maxCents: Value(cents)));
        }
      });
    } else {
      await _setValue(thresholdsKey(scale), thresholds.join(','));
    }
    return true;
  }
}
