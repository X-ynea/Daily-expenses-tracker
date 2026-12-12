import 'package:depenses_cozy/core/db/database.dart';
import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:depenses_cozy/features/settings/settings_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });

  tearDown(() => db.close());

  test('par défaut : ronds et seuils par défaut', () async {
    expect(await repo.watchStyle().first, SmileyStyle.ronds);
    for (final scale in ThresholdScale.values) {
      expect(await repo.watchThresholds(scale).first, scale.defaults);
    }
  });

  test('le style choisi est enregistré', () async {
    await repo.setStyle(SmileyStyle.chats);
    expect(await repo.watchStyle().first, SmileyStyle.chats);
  });

  test('chaque échelle garde ses propres seuils', () async {
    expect(
      await repo.setThresholds(ThresholdScale.expense, [300, 1000, 3000, 8000]),
      isTrue,
    );
    expect(
      await repo.setThresholds(ThresholdScale.month, [
        40000,
        80000,
        120000,
        160000,
      ]),
      isTrue,
    );
    expect(await repo.watchThresholds(ThresholdScale.expense).first, [
      300,
      1000,
      3000,
      8000,
    ]);
    expect(
      await repo.watchThresholds(ThresholdScale.day).first,
      defaultDayThresholds,
    );
    expect(await repo.watchThresholds(ThresholdScale.month).first, [
      40000,
      80000,
      120000,
      160000,
    ]);
  });

  test('des seuils qui ne montent pas sont refusés', () async {
    expect(
      await repo.setThresholds(ThresholdScale.day, [2000, 1000, 10000, 20000]),
      isFalse,
    );
    expect(await repo.setThresholds(ThresholdScale.day, [0, 1, 2, 3]), isFalse);
    expect(
      await repo.watchThresholds(ThresholdScale.day).first,
      defaultDayThresholds,
    );
  });
}
