import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paper bits that fall in once and settle around Mochi, clear of the words.
class MochiConfetti extends CustomPainter {
  final Animation<double> t;
  final List<Color> colours;
  MochiConfetti(this.t,
      {this.colours = const [
        Colors.white,
        Color(0xFFFFE08A),
        Color(0xFF8DB0E2),
        Color(0xFFFF7F9C)
      ]})
      : super(repaint: t);

  static double _random(int i, int k) {
    final x = math.sin(i * 91.7 + k * 37.3) * 43758.5;
    return x - x.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 40; i++) {
      final late = _random(i, 7) * .3;
      final p =
          Curves.easeOutCubic.transform(((t.value - late) / .7).clamp(0, 1));
      if (p == 0) continue;
      final end = Offset(
          _random(i, 1) * size.width, size.height * (.3 + _random(i, 2) * .48));
      final at = end - Offset(0, (1 - p) * size.height * .5);
      final paint = Paint()
        ..color = colours[i % colours.length]
            .withValues(alpha: math.min(1, p * 2));
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(_random(i, 6) * math.pi + (1 - p) * 5);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset.zero,
                  width: 6 + _random(i, 4) * 5,
                  height: 10 + _random(i, 5) * 6),
              const Radius.circular(3)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MochiConfetti old) => old.colours != colours;
}
