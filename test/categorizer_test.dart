import 'package:depenses_cozy/features/expenses/categorizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cafe = 1, restos = 3, loisirs = 6, courses = 2;
  const rules = [
    KeywordRule(keyword: 'cafe', categoryId: cafe),
    KeywordRule(keyword: 'the', categoryId: cafe),
    KeywordRule(keyword: 'theatre', categoryId: loisirs),
    KeywordRule(keyword: 'dej', categoryId: restos),
    KeywordRule(keyword: 'courses', categoryId: courses),
  ];

  test('normalise accents, casse et ponctuation', () {
    expect(normalizeReason('  Café-Crème !'), 'cafe creme');
    expect(normalizeReason('Déjeuner'), 'dejeuner');
  });

  test('reconnaît un mot-clé en début de mot', () {
    expect(categorize('Café crème', rules), cafe);
    expect(categorize('Déjeuner avec Léa', rules), restos);
    expect(categorize('Petites courses', rules), courses);
  });

  test('ne reconnaît pas un mot-clé au milieu d\'un mot', () {
    expect(categorize('Décaféiné', rules), isNull);
  });

  test('le mot-clé le plus précis gagne', () {
    expect(categorize('Théâtre', rules), loisirs);
    expect(categorize('Thé vert', rules), cafe);
  });

  test('les mots-clés appris passent avant ceux par défaut', () {
    final withLearned = [
      ...rules,
      const KeywordRule(keyword: 'cafe', categoryId: courses, learned: true),
    ];
    expect(categorize('Café en grains', withLearned), courses);
  });

  test('raison vide ou inconnue : rien', () {
    expect(categorize('', rules), isNull);
    expect(categorize('Pressing', rules), isNull);
  });

  test('une raison apprise en plusieurs mots correspond mot à mot', () {
    final learned = [
      ...rules,
      const KeywordRule(keyword: 'dej avec lea', categoryId: 9, learned: true),
    ];
    expect(categorize('Déj avec Léa', learned), 9);
    expect(categorize('Déj avec Léandre', learned), restos);
  });
}
