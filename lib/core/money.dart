/// Les montants sont toujours manipulés en centimes (entiers) pour éviter
/// les erreurs d'arrondi des nombres à virgule.
library;

/// 1250 → « 12,50 € »
String formatEuros(int cents) {
  final negative = cents < 0;
  final abs = cents.abs();
  final euros = abs ~/ 100;
  final rest = (abs % 100).toString().padLeft(2, '0');
  final grouped = _groupThousands(euros.toString());
  return '${negative ? '-' : ''}$grouped,$rest €';
}

/// 14640 → « 146 € » (arrondi à l'euro, pour les cases du calendrier).
String formatEurosShort(int cents) => '${(cents / 100).round()} €';

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Saisie du pavé numérique, ex. « 12,5 » → 1250. Chaîne vide → 0.
int parseAmountInput(String input) {
  if (input.isEmpty) return 0;
  final parts = input.split(',');
  final euros = int.tryParse(parts[0].isEmpty ? '0' : parts[0]) ?? 0;
  var cents = 0;
  if (parts.length > 1 && parts[1].isNotEmpty) {
    cents = int.parse(parts[1].padRight(2, '0').substring(0, 2));
  }
  return euros * 100 + cents;
}

/// Inverse de [parseAmountInput], pour préremplir le pavé : 1390 → « 13,90 ».
String centsToInput(int cents) {
  final euros = cents ~/ 100;
  final rest = cents % 100;
  return rest == 0 ? '$euros' : '$euros,${rest.toString().padLeft(2, '0')}';
}

/// Applique une touche du pavé numérique à la saisie en cours.
/// Touches : '0'…'9', ',' et 'del'. Max 2 décimales et 6 chiffres avant la virgule.
String applyKey(String input, String key) {
  if (key == 'del') {
    return input.isEmpty ? input : input.substring(0, input.length - 1);
  }
  if (key == ',') {
    if (input.contains(',')) return input;
    return '${input.isEmpty ? '0' : input},';
  }
  if (input.contains(',')) {
    if (input.split(',')[1].length >= 2) return input;
    return input + key;
  }
  if (input == '0') return key;
  if (input.length >= 6) return input;
  return input + key;
}
