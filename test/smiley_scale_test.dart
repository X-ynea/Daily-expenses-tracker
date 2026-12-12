import 'package:depenses_cozy/core/smiley_scale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const t = defaultExpenseThresholds; // 5, 15, 40, 100 €

  test('chaque seuil fait passer au smiley suivant', () {
    expect(moodFor(280, t), Mood.ravi);
    expect(moodFor(499, t), Mood.ravi);
    expect(moodFor(500, t), Mood.content);
    expect(moodFor(1390, t), Mood.content);
    expect(moodFor(3620, t), Mood.bof);
    expect(moodFor(8900, t), Mood.inquiet);
    expect(moodFor(10000, t), Mood.panique);
    expect(moodFor(250000, t), Mood.panique);
  });

  test('respecte des seuils personnalisés', () {
    expect(moodFor(1000, [2000, 3000, 4000, 5000]), Mood.ravi);
    expect(moodFor(4500, [2000, 3000, 4000, 5000]), Mood.inquiet);
  });
}
