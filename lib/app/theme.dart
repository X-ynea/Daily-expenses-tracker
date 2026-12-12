import 'package:material_ui/material_ui.dart';

/// Palette « cozy » : crème chaud en majorité, caramel, et quelques touches
/// de vert sauge (onglet actif, bouton +, bouton Ajouter).
abstract final class Cozy {
  static const background = Color(0xFFF7ECDC);
  static const card = Color(0xFFEEDDC6);
  static const surface = Color(0xFFFFF8EE);
  static const swipe = Color(0xFFEAD6BC);
  static const ink = Color(0xFF4A3B32);
  static const inkDeep = Color(0xFF2E241E);
  static const muted = Color(0xFF6B5747);
  static const disabled = Color(0xFFB9A897);
  static const caramel = Color(0xFFC8956D);
  static const sage = Color(0xFF56633F);
  static const onSage = Color(0xFFF7ECDC);
  static const danger = Color(0xFFB85C42);
  static const inputBorder = Color(0xFFEADCC6);

  static const radiusCard = 28.0;
  static const radiusItem = 22.0;

  static List<BoxShadow> softShadow([double opacity = 0.06]) => [
    BoxShadow(
      color: ink.withValues(alpha: opacity),
      blurRadius: 10,
      offset: const Offset(0, 2),
    ),
  ];
}

/// Les polices sont variables : on règle l'axe `wght` en plus de fontWeight
/// pour que le rendu suive bien la graisse demandée.
TextStyle nunito(double size, {int weight = 400, Color color = Cozy.ink}) {
  return TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    fontVariations: [FontVariation.weight(weight.toDouble())],
    color: color,
  );
}

TextStyle fraunces(double size, {int weight = 600, Color color = Cozy.ink}) {
  return TextStyle(
    fontFamily: 'Fraunces',
    fontSize: size,
    fontWeight: FontWeight.values[(weight ~/ 100) - 1],
    fontVariations: [FontVariation.weight(weight.toDouble())],
    color: color,
    letterSpacing: -0.5,
  );
}

ThemeData buildCozyTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Cozy.caramel,
      surface: Cozy.background,
      primary: Cozy.sage,
      onPrimary: Cozy.onSage,
    ),
    scaffoldBackgroundColor: Cozy.background,
    fontFamily: 'Nunito',
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: Cozy.ink,
      displayColor: Cozy.ink,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Cozy.inkDeep,
      contentTextStyle: nunito(14, weight: 700, color: Cozy.background),
      actionTextColor: Cozy.caramel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Cozy.background,
      headerBackgroundColor: Cozy.card,
      headerForegroundColor: Cozy.ink,
      todayBorder: const BorderSide(color: Cozy.sage, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Cozy.sage,
      selectionHandleColor: Cozy.sage,
    ),
  );
}
