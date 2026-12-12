import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../smiley_scale.dart';

/// Un smiley dessiné (pas un emoji), dont la couleur et la bouche
/// dépendent de l'humeur.
class Smiley extends StatelessWidget {
  const Smiley({super.key, required this.mood, this.size = 40});

  final Mood mood;
  final double size;

  static const backgrounds = {
    Mood.ravi: Color(0xFFD5E0BE),
    Mood.content: Color(0xFFEAE2B8),
    Mood.bof: Color(0xFFF1D8B2),
    Mood.inquiet: Color(0xFFEDC0A2),
    Mood.panique: Color(0xFFE3998A),
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Smiley ${mood.label.toLowerCase()}',
      child: CustomPaint(
        size: Size.square(size),
        painter: _SmileyPainter(mood),
      ),
    );
  }
}

class _SmileyPainter extends CustomPainter {
  _SmileyPainter(this.mood);

  final Mood mood;

  @override
  void paint(Canvas canvas, Size size) {
    // Dessiné dans un repère 40×40, mis à l'échelle.
    final s = size.width / 40;
    canvas.scale(s);

    canvas.drawCircle(
      const Offset(20, 20),
      19,
      Paint()..color = Smiley.backgrounds[mood]!,
    );

    final ink = Paint()..color = Cozy.ink;
    final eye = mood == Mood.panique ? 2.6 : 2.0;
    canvas.drawCircle(const Offset(14.5, 16), eye, ink);
    canvas.drawCircle(const Offset(25.5, 16), eye, ink);

    final mouth = Path();
    switch (mood) {
      case Mood.ravi:
        mouth
          ..moveTo(13, 23)
          ..quadraticBezierTo(20, 30, 27, 23);
      case Mood.content:
        mouth
          ..moveTo(14, 24)
          ..quadraticBezierTo(20, 28, 26, 24);
      case Mood.bof:
        mouth
          ..moveTo(14, 26)
          ..lineTo(26, 26);
      case Mood.inquiet:
        mouth
          ..moveTo(14, 28)
          ..quadraticBezierTo(20, 23, 26, 28);
      case Mood.panique:
        mouth
          ..moveTo(13, 29)
          ..quadraticBezierTo(20, 21, 27, 29);
    }
    canvas.drawPath(
      mouth,
      Paint()
        ..color = Cozy.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SmileyPainter old) => old.mood != mood;
}
