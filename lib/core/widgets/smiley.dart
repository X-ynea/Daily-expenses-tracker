import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../smiley_scale.dart';

/// Un smiley dessiné (pas un emoji). Sans [style], il prend le style choisi
/// dans les réglages.
class Smiley extends ConsumerWidget {
  const Smiley({super.key, required this.mood, this.size = 40, this.style});

  final Mood mood;
  final double size;
  final SmileyStyle? style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s =
        style ?? ref.watch(smileyStyleProvider).value ?? SmileyStyle.ronds;
    return Semantics(
      label: 'Smiley ${mood.label.toLowerCase()}',
      child: CustomPaint(
        size: Size.square(size),
        painter: SmileyPainter(mood, s),
      ),
    );
  }
}

/// Le smiley d'un montant, selon les seuils réglés pour son échelle.
class AmountSmiley extends ConsumerWidget {
  const AmountSmiley({
    super.key,
    required this.cents,
    required this.scale,
    this.size = 40,
  });

  final int cents;
  final ThresholdScale scale;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      Smiley(mood: moodFor(cents, currentThresholds(ref, scale)), size: size);
}

/// Dessine les smileys dans un repère 40×40, mis à l'échelle.
class SmileyPainter extends CustomPainter {
  SmileyPainter(this.mood, this.style);

  final Mood mood;
  final SmileyStyle style;

  static const _roundColors = [
    Color(0xFFD5E0BE),
    Color(0xFFEAE2B8),
    Color(0xFFF1D8B2),
    Color(0xFFEDC0A2),
    Color(0xFFE3998A),
  ];
  static const _leafColors = [
    Color(0xFFB9CF94),
    Color(0xFFCFD79C),
    Color(0xFFE7D28E),
    Color(0xFFDDAA70),
    Color(0xFFBE8B60),
  ];
  static const _catColors = [
    Color(0xFFF0D3A8),
    Color(0xFFEEDAB8),
    Color(0xFFE9D7C0),
    Color(0xFFE3C3A8),
    Color(0xFFDDA58C),
  ];
  static const _starColors = [
    Color(0xFFF2C95E),
    Color(0xFFEFD487),
    Color(0xFFE7D6AE),
    Color(0xFFD9C7AE),
    Color(0xFFC7B6A6),
  ];

  int get _m => mood.index;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    switch (style) {
      case SmileyStyle.ronds:
        _round(canvas);
      case SmileyStyle.feuilles:
        _leaf(canvas);
      case SmileyStyle.chats:
        _cat(canvas);
      case SmileyStyle.etoiles:
        _star(canvas);
    }
  }

  static Paint _fill(Color c) => Paint()..color = c;

  static Paint _stroke(Color c, double width) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  /// Yeux et bouche, centrés sur [cx], mis à l'échelle [s].
  void _face(
    Canvas canvas, {
    double cx = 20,
    double ey = 16,
    double my = 24,
    double s = 1,
    double eye = 2,
  }) {
    final ink = _fill(Cozy.ink);
    final dx = 5.5 * s;
    final r = (_m == 4 ? 2.6 : eye) * s;
    canvas
      ..drawCircle(Offset(cx - dx, ey), r, ink)
      ..drawCircle(Offset(cx + dx, ey), r, ink);
    final w = 6 * s;
    final mouth = Path();
    switch (mood) {
      case Mood.ravi:
        mouth
          ..moveTo(cx - 7 * s, my - s)
          ..quadraticBezierTo(cx, my + 6 * s, cx + 7 * s, my - s);
      case Mood.content:
        mouth
          ..moveTo(cx - w, my)
          ..quadraticBezierTo(cx, my + 4 * s, cx + w, my);
      case Mood.bof:
        mouth
          ..moveTo(cx - w, my + 2 * s)
          ..lineTo(cx + w, my + 2 * s);
      case Mood.inquiet:
        mouth
          ..moveTo(cx - w, my + 4 * s)
          ..quadraticBezierTo(cx, my - s, cx + w, my + 4 * s);
      case Mood.panique:
        mouth
          ..moveTo(cx - 7 * s, my + 5 * s)
          ..quadraticBezierTo(cx, my - 3 * s, cx + 7 * s, my + 5 * s);
    }
    canvas.drawPath(mouth, _stroke(Cozy.ink, 2.4 * s));
  }

  void _round(Canvas canvas) {
    canvas.drawCircle(const Offset(20, 20), 19, _fill(_roundColors[_m]));
    _face(canvas);
  }

  /// Feuille : verte et droite quand c'est pas cher, puis elle jaunit,
  /// brunit, se penche et se tache.
  void _leaf(Canvas canvas) {
    const rotations = [0.0, -6.0, 8.0, 18.0, 32.0];
    canvas
      ..save()
      ..translate(20, 38)
      ..rotate(rotations[_m] * math.pi / 180)
      ..translate(-20, -38);
    canvas.drawLine(
      const Offset(20, 36),
      const Offset(20, 39.5),
      _stroke(const Color(0xFF8A6A4E), 2),
    );
    final leaf = Path()
      ..moveTo(20, 2.5)
      ..cubicTo(31, 7, 36, 17, 33.5, 26)
      ..cubicTo(31, 33, 25, 36.5, 20, 36.5)
      ..cubicTo(15, 36.5, 9, 33, 6.5, 26)
      ..cubicTo(4, 17, 9, 7, 20, 2.5)
      ..close();
    canvas.drawPath(leaf, _fill(_leafColors[_m]));
    if (mood == Mood.panique) {
      final spot = _fill(const Color(0xFF9A6B45));
      canvas
        ..drawCircle(const Offset(28.5, 11), 2.3, spot)
        ..drawCircle(const Offset(11, 28.5), 1.7, spot)
        ..drawCircle(const Offset(30.5, 29), 1.3, spot);
    }
    final vein = _m < 2 ? const Color(0xFFFFFFFF) : const Color(0xFFF6E7CF);
    canvas.drawLine(
      const Offset(20, 6),
      const Offset(20, 11),
      _stroke(vein.withValues(alpha: 0.7), 1.4),
    );
    _face(canvas, ey: 18, my: 25, s: 0.95);
    canvas.restore();
  }

  /// Chat : les oreilles s'aplatissent à mesure que ça coûte cher.
  void _cat(Canvas canvas) {
    final color = _catColors[_m];
    const ears = [
      [8.0, 17.0, 9.0, 3.0, 18.0, 10.0],
      [8.0, 17.0, 9.0, 3.5, 18.0, 10.0],
      [8.0, 17.0, 7.5, 5.0, 17.0, 10.5],
      [8.0, 17.0, 4.5, 7.0, 16.0, 11.0],
      [8.5, 17.0, 1.5, 11.5, 15.0, 12.0],
    ];
    const innerEars = [
      [10.0, 14.0, 10.5, 6.5, 15.5, 10.5],
      [10.0, 14.0, 10.5, 6.5, 15.5, 10.5],
      [10.0, 14.0, 10.5, 6.5, 15.5, 10.5],
      [10.0, 14.0, 7.5, 9.0, 14.5, 11.5],
      [10.0, 14.5, 5.0, 12.5, 13.5, 12.6],
    ];
    Path mirrored(List<double> p) {
      final path = Path();
      for (final sign in [1, -1]) {
        double x(double v) => sign == 1 ? v : 40 - v;
        path
          ..moveTo(x(p[0]), p[1])
          ..lineTo(x(p[2]), p[3])
          ..lineTo(x(p[4]), p[5])
          ..close();
      }
      return path;
    }

    final earPath = mirrored(ears[_m]);
    canvas
      ..drawPath(earPath, _fill(color))
      ..drawPath(earPath, _stroke(color, 2))
      ..drawPath(
        mirrored(innerEars[_m]),
        _fill(const Color(0xFFE9A99A).withValues(alpha: 0.7)),
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(20, 23), width: 31, height: 27),
        _fill(color),
      );

    final ink = _fill(Cozy.ink);
    switch (mood) {
      case Mood.ravi:
        canvas.drawPath(
          Path()
            ..moveTo(12.5, 21)
            ..quadraticBezierTo(15, 18, 17.5, 21)
            ..moveTo(22.5, 21)
            ..quadraticBezierTo(25, 18, 27.5, 21),
          _stroke(Cozy.ink, 2.2),
        );
      case Mood.panique:
        final white = _fill(Cozy.surface);
        canvas
          ..drawCircle(const Offset(14.5, 20.5), 3.4, white)
          ..drawCircle(const Offset(25.5, 20.5), 3.4, white)
          ..drawCircle(const Offset(14.5, 20.8), 1.7, ink)
          ..drawCircle(const Offset(25.5, 20.8), 1.7, ink);
      default:
        canvas
          ..drawCircle(const Offset(14.5, 20.5), 2, ink)
          ..drawCircle(const Offset(25.5, 20.5), 2, ink);
    }
    canvas.drawPath(
      Path()
        ..moveTo(18.8, 24.8)
        ..lineTo(21.2, 24.8)
        ..lineTo(20, 26.2)
        ..close(),
      _fill(const Color(0xFFC97F6E)),
    );
    final mouth = switch (mood) {
      Mood.ravi =>
        Path()
          ..moveTo(16, 27)
          ..quadraticBezierTo(18, 30, 20, 27)
          ..quadraticBezierTo(22, 30, 24, 27),
      Mood.content =>
        Path()
          ..moveTo(16.5, 27.5)
          ..quadraticBezierTo(18.2, 29.5, 20, 27.5)
          ..quadraticBezierTo(21.8, 29.5, 23.5, 27.5),
      Mood.bof =>
        Path()
          ..moveTo(17, 28.5)
          ..lineTo(23, 28.5),
      Mood.inquiet =>
        Path()
          ..moveTo(16.5, 30)
          ..quadraticBezierTo(20, 26.5, 23.5, 30),
      Mood.panique => null,
    };
    if (mouth != null) {
      canvas.drawPath(mouth, _stroke(Cozy.ink, 1.8));
    } else {
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(20, 29.5), width: 5.2, height: 6),
        ink,
      );
    }
    final whisker = _stroke(const Color(0xFF8A6A4E).withValues(alpha: 0.55), 1);
    for (final (a, b) in const [
      (Offset(4.5, 24), Offset(11, 25)),
      (Offset(5, 28.5), Offset(11, 27)),
      (Offset(35.5, 24), Offset(29, 25)),
      (Offset(35, 28.5), Offset(29, 27)),
    ]) {
      canvas.drawLine(a, b, whisker);
    }
    if (mood == Mood.panique) {
      final fur = _stroke(color, 2);
      canvas
        ..drawLine(const Offset(20, 9.5), const Offset(19, 6), fur)
        ..drawLine(const Offset(16, 10), const Offset(13.5, 7.5), fur)
        ..drawLine(const Offset(24, 10), const Offset(26.5, 7.5), fur);
    }
  }

  /// Étoile : dorée et scintillante, puis elle pâlit et tombe.
  void _star(Canvas canvas) {
    const rotations = [0.0, 0.0, -6.0, -14.0, -28.0];
    final color = _starColors[_m];
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? 18.5 : 8.8;
      final p = Offset(20 + r * math.cos(a), 21.5 + r * math.sin(a));
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas
      ..save()
      ..translate(20, 22)
      ..rotate(rotations[_m] * math.pi / 180)
      ..translate(-20, -22)
      ..drawPath(star, _fill(color))
      ..drawPath(star, _stroke(color, 3));
    _face(canvas, ey: 20.5, my: 24.2, s: 0.62, eye: 2.4);
    canvas.restore();

    const gold = Color(0xFFE2B13C);
    void sparkle(Offset c, double k, [double opacity = 1]) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - 4 * k)
          ..lineTo(c.dx + k, c.dy - k)
          ..lineTo(c.dx + 4 * k, c.dy)
          ..lineTo(c.dx + k, c.dy + k)
          ..lineTo(c.dx, c.dy + 4 * k)
          ..lineTo(c.dx - k, c.dy + k)
          ..lineTo(c.dx - 4 * k, c.dy)
          ..lineTo(c.dx - k, c.dy - k)
          ..close(),
        _fill(gold.withValues(alpha: opacity)),
      );
    }

    switch (mood) {
      case Mood.ravi:
        sparkle(const Offset(35, 8), 1);
        sparkle(const Offset(5, 33.7), 0.7);
      case Mood.content:
        sparkle(const Offset(35, 8), 0.75, 0.8);
      case Mood.panique:
        final trail = _stroke(const Color(0xFFB8A898), 1.6);
        canvas
          ..drawLine(const Offset(33, 3), const Offset(37, 7), trail)
          ..drawLine(const Offset(29.5, 2), const Offset(31, 4), trail);
      default:
    }
  }

  @override
  bool shouldRepaint(SmileyPainter old) =>
      old.mood != mood || old.style != style;
}
