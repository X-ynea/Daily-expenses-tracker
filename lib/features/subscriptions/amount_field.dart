import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/money.dart';

/// « 12,5 » ou « 12.50 » → 1250 ; null si la saisie n'est pas un montant.
int? parseEurosText(String text) {
  final clean = text.trim().replaceAll('.', ',').replaceAll(' ', '');
  if (!RegExp(r'^\d{1,6}(,\d{0,2})?$').hasMatch(clean)) return null;
  return parseAmountInput(clean);
}

/// Un champ de saisie crème et arrondi, comme ceux des réglages.
InputDecoration cozyInputDecoration({
  String? hint,
  String? suffix,
  String? error,
}) {
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: nunito(16, weight: 600, color: Cozy.disabled),
    suffixText: suffix,
    suffixStyle: nunito(16, weight: 800, color: Cozy.ink),
    errorText: error,
    counterText: '',
    filled: true,
    fillColor: Cozy.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border(Cozy.inputBorder),
    enabledBorder: border(Cozy.inputBorder),
    focusedBorder: border(Cozy.sage, 1.5),
  );
}

/// Un champ pour un montant en euros.
class EurosField extends StatelessWidget {
  const EurosField({
    super.key,
    required this.controller,
    this.error,
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String? error;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]'))],
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => onSubmitted?.call(),
      style: nunito(16, weight: 800),
      decoration: cozyInputDecoration(hint: '0,00', suffix: '€', error: error),
    );
  }
}
