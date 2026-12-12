import 'package:drift/drift.dart';

import '../smiley_scale.dart';
import 'database.dart';

/// Catégories et mots-clés de départ. Tout reste modifiable ensuite.
const _defaults = <(String, int, List<String>)>[
  (
    'Café & boulangerie',
    0xFF7E5F4C,
    [
      'cafe',
      'the',
      'croissant',
      'boulangerie',
      'pain',
      'baguette',
      'viennoiserie',
      'patisserie',
      'chocolatine',
    ],
  ),
  (
    'Courses',
    0xFFA3B18A,
    [
      'courses',
      'supermarche',
      'monoprix',
      'carrefour',
      'franprix',
      'lidl',
      'auchan',
      'leclerc',
      'intermarche',
      'marche',
      'epicerie',
      'biocoop',
    ],
  ),
  (
    'Restos',
    0xFFD9AE85,
    [
      'dej',
      'resto',
      'restaurant',
      'diner',
      'pizza',
      'sushi',
      'burger',
      'brunch',
      'kebab',
      'livraison',
      'apero',
      'bar',
      'verre',
    ],
  ),
  (
    'Transport',
    0xFF8FA6AE,
    [
      'metro',
      'bus',
      'train',
      'sncf',
      'uber',
      'taxi',
      'essence',
      'navigo',
      'peage',
      'parking',
      'velib',
      'trottinette',
    ],
  ),
  ('Cadeaux', 0xFFC96F53, ['cadeau', 'noel', 'anniv', 'anniversaire']),
  (
    'Loisirs',
    0xFFB89BB3,
    [
      'cine',
      'cinema',
      'concert',
      'livre',
      'jeu',
      'musee',
      'expo',
      'sport',
      'piscine',
      'theatre',
    ],
  ),
  ('Maison', 0xFFCDB89A, ['maison', 'deco', 'plante', 'ikea', 'bricolage']),
  ('Autre', 0xFFCDBFAE, []),
];

Future<void> seedDefaults(AppDatabase db) async {
  await db.batch((batch) {
    for (final (i, (name, color, _)) in _defaults.indexed) {
      batch.insert(
        db.categories,
        CategoriesCompanion.insert(
          id: Value(i + 1),
          name: name,
          color: color,
          position: Value(i),
          isFallback: Value(name == 'Autre'),
        ),
      );
    }
    for (final (i, (_, _, keywords)) in _defaults.indexed) {
      for (final keyword in keywords) {
        batch.insert(
          db.categoryKeywords,
          CategoryKeywordsCompanion.insert(keyword: keyword, categoryId: i + 1),
        );
      }
    }
    for (final mood in Mood.values) {
      batch.insert(
        db.smileyLevels,
        SmileyLevelsCompanion.insert(
          level: Value(mood.index),
          maxCents: Value(
            mood.index < defaultExpenseThresholds.length
                ? defaultExpenseThresholds[mood.index]
                : null,
          ),
          faceVariant: mood.index,
        ),
      );
    }
  });
}
