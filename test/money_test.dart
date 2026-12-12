import 'package:depenses_cozy/core/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatEuros', () {
    test('formate les centimes à la française', () {
      expect(formatEuros(1250), '12,50 €');
      expect(formatEuros(5), '0,05 €');
      expect(formatEuros(0), '0,00 €');
      expect(formatEuros(123456), '1 234,56 €');
    });
  });

  group('parseAmountInput', () {
    test('lit la saisie du pavé', () {
      expect(parseAmountInput(''), 0);
      expect(parseAmountInput('12'), 1200);
      expect(parseAmountInput('12,'), 1200);
      expect(parseAmountInput('12,5'), 1250);
      expect(parseAmountInput('0,05'), 5);
    });
  });

  group('applyKey', () {
    test('construit un montant touche par touche', () {
      var s = '';
      for (final k in ['1', '2', ',', '5', '0']) {
        s = applyKey(s, k);
      }
      expect(s, '12,50');
    });

    test('limite à deux décimales et une seule virgule', () {
      expect(applyKey('3,99', '9'), '3,99');
      expect(applyKey('3,9', ','), '3,9');
    });

    test('virgule en premier donne 0,', () {
      expect(applyKey('', ','), '0,');
    });

    test('remplace le zéro initial et efface', () {
      expect(applyKey('0', '7'), '7');
      expect(applyKey('12', 'del'), '1');
      expect(applyKey('', 'del'), '');
    });
  });

  test('centsToInput préremplit le pavé', () {
    expect(centsToInput(1390), '13,90');
    expect(centsToInput(1200), '12');
    expect(centsToInput(5), '0,05');
    expect(parseAmountInput(centsToInput(98765)), 98765);
  });
}
