import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A small picture of a binary pair: two stars, each with its own name, drawn
/// the way they sit next to each other in the sky (north up, east left).
///
/// In the sky view the two stars are usually too close together to tell
/// apart, so this is where it becomes obvious that two stars carry a name.
class BinaryPairDiagram extends StatelessWidget {
  final String nameA;
  final String nameB;

  /// Direction from star A to star B in degrees, from north through east.
  /// Without it the stars are drawn side by side.
  final double? positionAngle;

  final double? magnitudeA;
  final double? magnitudeB;

  final Color color;

  const BinaryPairDiagram({
    super.key,
    required this.nameA,
    required this.nameB,
    this.positionAngle,
    this.magnitudeA,
    this.magnitudeB,
    this.color = const Color(0xFFFBBF24),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$nameA, $nameB',
      child: SizedBox(
        height: 132,
        width: double.infinity,
        child: CustomPaint(
          painter: _PairPainter(
            nameA: nameA,
            nameB: nameB,
            offsetB: pairDirection(positionAngle),
            radiusA: starRadius(magnitudeA, fallback: 7),
            radiusB: starRadius(magnitudeB, fallback: 5),
            color: color,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    );
  }

  /// Unit vector from star A to star B on screen (y pointing down), for a
  /// position angle measured from north (up) through east (left).
  static Offset pairDirection(double? positionAngle) {
    if (positionAngle == null || !positionAngle.isFinite) {
      return const Offset(1, 0);
    }
    final rad = positionAngle * math.pi / 180;
    return Offset(-math.sin(rad), -math.cos(rad));
  }

  /// Dot size for a star: brighter stars (smaller magnitude) are bigger.
  static double starRadius(double? magnitude, {required double fallback}) {
    if (magnitude == null || !magnitude.isFinite) return fallback;
    return (9.5 - magnitude * 0.8).clamp(3.5, 9.0).toDouble();
  }
}

class _PairPainter extends CustomPainter {
  final String nameA;
  final String nameB;
  final Offset offsetB;
  final double radiusA;
  final double radiusB;
  final Color color;
  final TextDirection textDirection;

  _PairPainter({
    required this.nameA,
    required this.nameB,
    required this.offsetB,
    required this.radiusA,
    required this.radiusB,
    required this.color,
    required this.textDirection,
  });

  /// Distance between the two dots
  static const double _spread = 64;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final a = center - offsetB * (_spread / 2);
    final b = center + offsetB * (_spread / 2);

    // The line that ties the two stars together
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );

    _drawStar(canvas, a, radiusA);
    _drawStar(canvas, b, radiusB);

    // Names go on the outer side of each star so they never cross the line.
    // When the stars sit above each other both names go to the right.
    final stacked = offsetB.dx.abs() < 0.35;
    final aIsLeft = offsetB.dx >= 0;
    _drawName(canvas, size, nameA, a, radiusA,
        toTheRight: stacked || !aIsLeft);
    _drawName(canvas, size, nameB, b, radiusB, toTheRight: stacked || aIsLeft);
  }

  void _drawStar(Canvas canvas, Offset at, double radius) {
    canvas.drawCircle(
      at,
      radius * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: at, radius: radius * 2.4)),
    );
    canvas.drawCircle(at, radius, Paint()..color = Colors.white);
  }

  void _drawName(Canvas canvas, Size size, String name, Offset star,
      double radius,
      {required bool toTheRight}) {
    const gap = 10.0;
    final room = toTheRight
        ? size.width - (star.dx + radius + gap)
        : star.dx - radius - gap;
    final painter = TextPainter(
      text: TextSpan(
        text: name,
        style: TextStyle(
          color: color,
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: textDirection,
    )..layout(maxWidth: math.max(room, 0));
    final dx = toTheRight
        ? star.dx + radius + gap
        : star.dx - radius - gap - painter.width;
    painter.paint(canvas, Offset(dx, star.dy - painter.height / 2));
  }

  @override
  bool shouldRepaint(_PairPainter old) =>
      old.nameA != nameA ||
      old.nameB != nameB ||
      old.offsetB != offsetB ||
      old.radiusA != radiusA ||
      old.radiusB != radiusB ||
      old.color != color;
}
