/// Catégorisation automatique d'une dépense à partir de sa raison.
///
/// Les mots-clés appris (issus de tes corrections) passent avant ceux
/// fournis par défaut. Un mot-clé correspond s'il commence un mot de la
/// raison : « caf » trouve « Café crème », mais pas « décaféiné ».
library;

class KeywordRule {
  const KeywordRule({
    required this.keyword,
    required this.categoryId,
    this.learned = false,
  });

  final String keyword;
  final int categoryId;
  final bool learned;
}

/// Minuscules, sans accents, sans ponctuation.
String normalizeReason(String input) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final lower = input.toLowerCase();
  final buffer = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    if (i >= 0) {
      buffer.write(to[i]);
    } else if (RegExp(r'[a-z0-9]').hasMatch(ch)) {
      buffer.write(ch);
    } else {
      buffer.write(' ');
    }
  }
  return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Renvoie l'id de catégorie trouvé, ou null si aucun mot-clé ne correspond.
int? categorize(String reason, List<KeywordRule> rules) {
  final text = normalizeReason(reason);
  if (text.isEmpty) return null;
  final words = text.split(' ');

  bool matches(KeywordRule rule) {
    final keyword = normalizeReason(rule.keyword);
    if (keyword.isEmpty) return false;
    // Une raison apprise entière (« dej avec lea ») doit correspondre telle quelle.
    if (keyword.contains(' ')) return ' $text '.contains(' $keyword ');
    return words.any((w) => w.startsWith(keyword));
  }

  // Les règles apprises d'abord, puis celles par défaut ; dans chaque groupe,
  // le mot-clé le plus long (le plus précis) gagne : « theatre » avant « the ».
  int byLength(KeywordRule a, KeywordRule b) =>
      b.keyword.length.compareTo(a.keyword.length);
  final learned = rules.where((r) => r.learned).toList()..sort(byLength);
  final defaults = rules.where((r) => !r.learned).toList()..sort(byLength);
  for (final rule in [...learned, ...defaults]) {
    if (matches(rule)) return rule.categoryId;
  }
  return null;
}
