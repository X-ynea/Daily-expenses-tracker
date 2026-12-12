/// Les 5 humeurs, du plus content au moins content.
enum Mood { ravi, content, bof, inquiet, panique }

extension MoodLabel on Mood {
  String get label => switch (this) {
    Mood.ravi => 'Ravi',
    Mood.content => 'Content',
    Mood.bof => 'Bof',
    Mood.inquiet => 'Inquiet',
    Mood.panique => 'Paniqué',
  };
}

/// Seuils par défaut (en centimes) d'une dépense : < 5 €, < 15 €, < 40 €, < 100 €, au-delà.
const defaultExpenseThresholds = [500, 1500, 4000, 10000];

/// Seuils par défaut du total d'une journée : < 20 €, < 50 €, < 100 €, < 200 €.
const defaultDayThresholds = [2000, 5000, 10000, 20000];

/// Seuils par défaut du total d'un mois (vue année) :
/// < 500 €, < 900 €, < 1 400 €, < 2 000 €.
const defaultMonthThresholds = [50000, 90000, 140000, 200000];

/// Renvoie l'humeur d'un montant : le premier seuil strictement supérieur
/// au montant donne le niveau ; au-delà du dernier, c'est la panique.
Mood moodFor(int cents, List<int> thresholds) {
  for (var i = 0; i < thresholds.length && i < Mood.values.length - 1; i++) {
    if (cents < thresholds[i]) return Mood.values[i];
  }
  return Mood.panique;
}
