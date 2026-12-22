import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/ds_motion.dart';
import '../onboarding/components/coach_mascot.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';

/// Mochi changing from one look into another: it squishes down, spins up in
/// ribbons of light, bursts white and lands as something new.
///
/// Drawn for one moment [t] (0 to 1) in the same box as [CoachMascot], so the
/// two can swap without a jump.
class MochiTransformPainter extends CustomPainter {
  final String from, to;
  final MochiFlavour flavour;
  final double t;
  const MochiTransformPainter(
      {required this.from,
      required this.to,
      required this.flavour,
      required this.t});

  static const _squish = .26, _spin = .62, _burst = .78;

  double _in(double a, double b, [Curve curve = Curves.linear]) =>
      curve.transform(((t - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.save();
    // Drawing units, with Mochi's feet on the same line as CoachMascot.
    canvas.translate(s * .5, s * CoachMascot.groundLine);
    canvas.scale(s * CoachMascot.unit);
    canvas.translate(-200, -MochiDrawing.ground);
    final glow = _in(_squish, _burst) * (1 - _in(_burst, 1));
    if (glow > 0) _light(canvas, glow);
    if (t < _squish) {
      _paintSquish(canvas);
    } else if (t < _spin) {
      _paintSpin(canvas);
    } else {
      _paintLanding(canvas);
    }
    canvas.restore();
  }

  void _mochi(Canvas canvas, String look, double sx, double sy,
      {double lift = 0,
      double turn = 0,
      double white = 0,
      MochiPose pose = const MochiPose()}) {
    canvas.save();
    canvas.translate(200, MochiDrawing.ground - lift);
    canvas.rotate(turn);
    canvas.scale(sx, sy);
    canvas.translate(-200, -MochiDrawing.ground);
    if (white > 0) {
      canvas.saveLayer(
          const Rect.fromLTWH(-60, -80, 520, 480),
          Paint()
            ..colorFilter = ColorFilter.mode(
                Colors.white.withValues(alpha: white), BlendMode.srcATop));
    }
    MochiDrawing.of(look, flavour).paint(canvas, pose);
    if (white > 0) canvas.restore();
    canvas.restore();
  }

  void _paintSquish(Canvas canvas) {
    final p = _in(0, _squish, Curves.easeOutBack);
    _mochi(canvas, from, 1 + .2 * p, 1 - .32 * p,
        pose: const MochiPose(face: MochiFace.sleepy));
    final lines = Paint()
      ..color = Colors.white.withValues(alpha: .85 * _in(.08, _squish))
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in const [
      (Offset(52, 200), Offset(34, 184)),
      (Offset(348, 200), Offset(366, 184)),
      (Offset(112, 142), Offset(98, 122)),
      (Offset(288, 142), Offset(302, 122)),
      (Offset(200, 116), Offset(200, 92)),
    ]) {
      canvas.drawLine(a, b, lines);
    }
  }

  void _paintSpin(Canvas canvas) {
    final p = _in(_squish, _spin);
    final jump = Curves.easeOutCubic.transform(p);
    _ribbons(canvas, p, behind: true);
    _mochi(canvas, from, 1.2 - .46 * jump, .68 + .44 * jump,
        lift: 26 * jump,
        turn: math.sin(p * math.pi * 5) * .16,
        white: Curves.easeInCubic.transform(p),
        pose: const MochiPose(face: MochiFace.happy, left: 1, right: 1));
    _ribbons(canvas, p, behind: false);
  }

  void _paintLanding(Canvas canvas) {
    if (t < _burst) {
      final p = _in(_spin, _burst, Curves.easeOutBack);
      return _mochi(canvas, to, .7 + .4 * p, .7 + .4 * p,
          lift: 26 * (1 - p), white: 1);
    }
    final p = _in(_burst, 1);
    // One squash as it lands.
    final wobble = math.sin(p * math.pi * 2.5) * (1 - p) * .13;
    final settle = 1 + .1 * (1 - Curves.easeOutCubic.transform(p));
    _mochi(canvas, to, settle + wobble, settle - wobble,
        white: 1 - _in(_burst, _burst + .1));
  }

  void _light(Canvas canvas, double glow) {
    canvas.drawCircle(
        const Offset(200, 205),
        190,
        Paint()
          ..shader = RadialGradient(colors: [
            const Color(0xFFFFF2C4).withValues(alpha: .9 * glow),
            const Color(0xFFFFF2C4).withValues(alpha: 0)
          ]).createShader(
              Rect.fromCircle(center: const Offset(200, 205), radius: 190)));
    final rays = _in(_spin - .04, _burst, Curves.easeOutCubic) * glow;
    if (rays <= 0) return;
    final paint = Paint()..color = Colors.white.withValues(alpha: .85 * rays);
    canvas.save();
    canvas.translate(200, 205);
    canvas.rotate(t * 1.2);
    for (var i = 0; i < 12; i++) {
      final tip = 150.0 + (i.isEven ? 62 : 38) * rays;
      canvas.drawPath(
          Path()
            ..moveTo(-4, -140)
            ..lineTo(-6, -tip)
            ..quadraticBezierTo(0, -tip - 14, 6, -tip)
            ..lineTo(4, -140)
            ..close(),
          paint);
      canvas.rotate(math.pi / 6);
    }
    canvas.restore();
  }

  /// Bands of light circling Mochi. The far half is drawn behind it.
  void _ribbons(Canvas canvas, double p, {required bool behind}) {
    final show = math.sin(p * math.pi);
    for (final (y, rx, width, phase) in const [
      (270.0, 162.0, 18.0, 0.0),
      (214.0, 176.0, 11.0, 2.2),
      (146.0, 122.0, 12.0, 4.1),
    ]) {
      final box =
          Rect.fromCenter(center: Offset(200, y), width: rx * 2, height: 74);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width * (behind ? .7 : 1)
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
                colors: [Color(0xFFFFB7D5), Colors.white, Color(0xFFC3B2FF)])
            .createShader(box)
        ..color = Colors.white.withValues(alpha: show * (behind ? .6 : 1));
      final sweep = math.pi * .8 * show;
      final start = (p * math.pi * 4 + phase) % (math.pi * 2);
      canvas.save();
      canvas.clipRect(behind
          ? Rect.fromLTRB(-80, y - 80, 480, y)
          : Rect.fromLTRB(-80, y, 480, y + 80));
      canvas.drawArc(box, start, sweep, false, paint);
      canvas.drawArc(box, start + math.pi, sweep, false, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(MochiTransformPainter old) =>
      old.t != t ||
      old.from != from ||
      old.to != to ||
      old.flavour != flavour;
}

/// Plays the change from [from] to [to] once, then leaves Mochi alive in its
/// new look. A new [to] plays again.
class MochiTransform extends StatefulWidget {
  final String from, to;
  final MochiFlavour flavour;
  final double size;
  const MochiTransform(
      {super.key,
      required this.from,
      required this.to,
      required this.flavour,
      required this.size});

  static const duration = Duration(milliseconds: 1250);

  @override
  State<MochiTransform> createState() => _MochiTransformState();
}

class _MochiTransformState extends State<MochiTransform>
    with SingleTickerProviderStateMixin {
  late final _t =
      AnimationController(vsync: this, duration: MochiTransform.duration);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _play();
  }

  @override
  void didUpdateWidget(MochiTransform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.to != widget.to) _play();
  }

  void _play() => DSMotion.reduced(context) ? _t.value = 1 : _t.forward(from: 0);

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _t,
      builder: (context, _) => _t.value >= 1
          ? CoachMascot(
              size: widget.size, flavour: widget.flavour, outfit: widget.to)
          : ExcludeSemantics(
              child: RepaintBoundary(
                  child: CustomPaint(
                      size: Size.square(widget.size),
                      painter: MochiTransformPainter(
                          from: widget.from,
                          to: widget.to,
                          flavour: widget.flavour,
                          t: _t.value)))));
}
