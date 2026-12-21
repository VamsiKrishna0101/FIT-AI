import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/ds_motion.dart';
import '../../mochi/mochi_flavour.dart';
import 'onboarding_coach.dart';

enum CoachMood { listening, thinking, cheer, sleepy }

/// Mochi's voice: a rounded, friendly face (Nunito) for everything Mochi says.
abstract final class CoachType {
  static TextStyle line(
          {double size = 15, Color color = const Color(0xFFEDEDF0)}) =>
      TextStyle(
          fontFamily: 'Nunito',
          fontSize: size,
          height: 1.35,
          letterSpacing: .1,
          fontWeight: FontWeight.w700,
          fontVariations: const [FontVariation('wght', 700)],
          color: color);
}

/// Mochi: a squishy gumdrop coach with a glowing Pearl Aura edge, drawn in
/// the flavour the user picked (or [flavour] when given).
/// It breathes, blinks and glances around, hops when the user chooses
/// something, thinks while a plan is built and cheers when it is ready.
class CoachMascot extends StatefulWidget {
  final double size;
  final CoachMood mood;

  /// Mochi waves and opens its mouth while "speaking".
  final bool talking;

  /// Draws this flavour instead of the user's own Mochi (the picker uses it).
  final MochiFlavour? flavour;
  const CoachMascot(
      {super.key,
      this.size = 64,
      this.mood = CoachMood.listening,
      this.talking = false,
      this.flavour});

  @override
  State<CoachMascot> createState() => _CoachMascotState();
}

class _CoachMascotState extends State<CoachMascot>
    with TickerProviderStateMixin {
  late final _idle = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200));
  late final _hop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  Animation<double>? _entrance;

  @override
  void initState() {
    super.initState();
    OnboardingCoach.reactions.addListener(_react);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion();
    _watchEntrance();
  }

  /// Mochi arrives on a new screen mid-jump (see [CoachHero]); it drops down
  /// the rest of its hop once the page has finished entering.
  void _watchEntrance() {
    final entrance = ModalRoute.of(context)?.animation;
    if (entrance == _entrance) return;
    _entrance?.removeStatusListener(_entered);
    _entrance = entrance;
    if (entrance != null && entrance.status == AnimationStatus.forward) {
      entrance.addStatusListener(_entered);
    }
  }

  void _entered(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _entrance?.removeStatusListener(_entered);
    if (mounted && _live) _hop.forward(from: .5);
  }

  @override
  void didUpdateWidget(CoachMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood && widget.mood == CoachMood.cheer) {
      _react();
    }
  }

  bool get _live =>
      OnboardingCoach.liveMotion &&
      !DSMotion.reduced(context) &&
      TickerMode.valuesOf(context).enabled;

  void _updateMotion() {
    if (_live && !_idle.isAnimating) {
      _idle.repeat();
    } else if (!_live) {
      _idle.stop();
    }
  }

  void _react() {
    if (mounted && _live) _hop.forward(from: 0);
  }

  @override
  void dispose() {
    OnboardingCoach.reactions.removeListener(_react);
    _entrance?.removeStatusListener(_entered);
    _idle.dispose();
    _hop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: RepaintBoundary(
          child: SizedBox.square(
              dimension: widget.size,
              child: ValueListenableBuilder<MochiFlavour>(
                  valueListenable: MochiProfile.flavour,
                  builder: (context, own, _) => CustomPaint(
                      painter: _RepPainter(
                          idle: _idle,
                          hop: _hop,
                          mood: widget.mood,
                          talking: widget.talking,
                          flavour: widget.flavour ?? own))))));
}

/// Keeps Mochi on screen between onboarding steps. Like a chat avatar, Mochi
/// stays put while each step dissolves into the next; only when Mochi changes
/// size (the large welcome Mochi becoming the small one beside the first
/// question) does it glide and shrink into place with a little hop.
class CoachHero extends StatelessWidget {
  static const tag = 'onboarding-coach';
  final Widget child;
  const CoachHero({super.key, required this.child});

  static double? _width(BuildContext context) {
    final box = context.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.width : null;
  }

  @override
  Widget build(BuildContext context) => Hero(
      tag: tag,
      transitionOnUserGestures: true,
      flightShuttleBuilder: (context, animation, direction, from, to) {
        final start = _width(from), end = _width(to);
        final travels =
            start != null && end != null && (start - end).abs() > 4;
        return travels
            ? _CoachGlide(animation: animation)
            : LayoutBuilder(
                builder: (context, constraints) =>
                    CoachMascot(size: constraints.biggest.shortestSide));
      },
      child: child);
}

class _CoachGlide extends StatelessWidget {
  final Animation<double> animation;
  const _CoachGlide({required this.animation});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;
        return AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final v = animation.value;
              // A soft hop along the way. Mochi keeps its firm shape.
              final hop = math.sin(v * math.pi);
              return Transform.translate(
                  offset: Offset(0, -hop * size * .22), child: child);
            },
            child: CoachMascot(size: size, mood: CoachMood.cheer));
      });
}

class _RepPainter extends CustomPainter {
  final Animation<double> idle, hop;
  final CoachMood mood;
  final bool talking;
  final MochiFlavour flavour;
  _RepPainter(
      {required this.idle,
      required this.hop,
      required this.mood,
      required this.talking,
      required this.flavour})
      : super(repaint: Listenable.merge([idle, hop]));

  Color get _ink => flavour.ink;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final r = s * .34;
    final t = idle.value;
    final h = hop.value;
    final wave = math.sin(t * math.pi * 2);
    final cheering = mood == CoachMood.cheer;
    final happy = cheering || (h > 0 && h < 1);

    // A clean hop up and back down. Mochi's shape stays fixed: no jelly
    // wobble, squash or rippling edge.
    final jump = h < 1 ? math.sin(h * math.pi) : 0.0;
    final bounce = cheering ? math.sin(t * math.pi * 8).abs() * .07 : 0.0;
    final lift = (wave * .02 + jump * .17 + bounce) * s;

    // The Pearl Aura glow behind Mochi, in the flavour's colour.
    canvas.drawCircle(
        Offset(s * .5, s * .58),
        r * 1.3,
        Paint()
          ..shader = RadialGradient(colors: [
            flavour.halo.withValues(alpha: .1),
            flavour.rim.first.withValues(alpha: .07),
            flavour.halo.withValues(alpha: 0),
          ], stops: const [
            .45,
            .78,
            1
          ]).createShader(
              Rect.fromCircle(center: Offset(s * .5, s * .58), radius: r * 1.3)));

    final shadowScale = 1 - (lift / s).clamp(-.1, .3);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(s * .5, s * .95),
            width: s * .52 * shadowScale,
            height: s * .07 * shadowScale),
        Paint()
          ..color = Colors.black.withValues(alpha: .55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .02));

    canvas.save();
    canvas.translate(s * .5, s * .6 - lift);
    canvas.rotate(wave * .03 +
        (mood == CoachMood.thinking
            ? .07
            : mood == CoachMood.sleepy
                ? -.1
                : 0));
    _feetAndArms(canvas, r, t, cheering);
    _body(canvas, r, t);
    _face(canvas, r, t, happy);
    canvas.restore();

    if (mood == CoachMood.thinking) _thinkingDots(canvas, s, t);
    if (mood == CoachMood.sleepy) _sleepZs(canvas, s, t);
    if (cheering || jump > 0) _sparkles(canvas, s, cheering ? t : h);
  }

  Path _blob(double r, double t) {
    final path = Path();
    const n = 72;
    for (var i = 0; i <= n; i++) {
      final a = i / n * math.pi * 2;
      var x = math.cos(a) * r * 1.04;
      var y = math.sin(a) * r * .94;
      // Slightly fuller, flatter bottom like a gumdrop.
      if (y > 0) {
        x *= 1 + .08 * (y / r);
        y *= .9;
      }
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }

  void _body(Canvas canvas, double r, double t) {
    final c = flavour.body;
    final blob = _blob(r, t);
    final bounds = Rect.fromCircle(center: Offset.zero, radius: r * 1.1);
    canvas.drawPath(
        blob,
        Paint()
          ..shader = RadialGradient(
                  center: const Alignment(-.32, -.52),
                  radius: 1.08,
                  colors: c,
                  stops: const [0, .45, .85, 1])
              .createShader(bounds));
    // Soft shade where Mochi sits, so the body feels round and heavy.
    canvas.save();
    canvas.clipPath(blob);
    canvas.drawRect(
        Rect.fromLTRB(-r * 1.3, 0, r * 1.3, r * 1.1),
        Paint()
          ..shader = RadialGradient(
                  center: const Alignment(0, 1),
                  radius: .9,
                  colors: [c[3].withValues(alpha: .55), c[3].withValues(alpha: 0)])
              .createShader(Rect.fromLTRB(-r * 1.3, 0, r * 1.3, r * 1.1)));
    canvas.restore();
    // The Pearl Aura edge.
    canvas.drawPath(
        blob,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .05
          ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: flavour.rim)
              .createShader(bounds));
    // Soft sheen plus a crisp glint.
    canvas.save();
    canvas.translate(-r * .44, -r * .5);
    canvas.rotate(-.42);
    canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: r * .6, height: r * .28),
        Paint()
          ..color = Colors.white.withValues(alpha: .5)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .07));
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(-r * .06, r * .04), width: r * .21, height: r * .09),
        Paint()..color = Colors.white.withValues(alpha: .85));
    canvas.restore();
    _topPiece(canvas, r);
  }

  /// Peach curl, Matcha sprout, Ube star or Mango flame.
  void _topPiece(Canvas canvas, double r) {
    final c = flavour.body;
    final light = Paint()
      ..shader = LinearGradient(colors: [c[0], c[1]])
          .createShader(Rect.fromLTRB(-r * .3, -r * 1.4, r * .4, -r * .8));
    final stem = Paint()
      ..color = flavour.feet[1]
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .07;
    switch (flavour) {
      case MochiFlavour.peach:
        canvas.drawPath(
            Path()
              ..moveTo(-r * .02, -r * .86)
              ..quadraticBezierTo(r * .02, -r * 1.16, r * .24, -r * 1.1)
              ..quadraticBezierTo(r * .08, -r * 1.04, r * .11, -r * .86)
              ..close(),
            light);
      case MochiFlavour.matcha:
        canvas.drawPath(
            Path()
              ..moveTo(0, -r * .86)
              ..quadraticBezierTo(-r * .02, -r * 1.0, 0, -r * 1.1),
            stem);
        canvas.drawPath(
            Path()
              ..moveTo(0, -r * 1.06)
              ..quadraticBezierTo(-r * .18, -r * 1.3, -r * .34, -r * 1.18)
              ..quadraticBezierTo(-r * .2, -r * 1.0, 0, -r * 1.06)
              ..close(),
            light);
        canvas.drawPath(
            Path()
              ..moveTo(0, -r * 1.08)
              ..quadraticBezierTo(r * .2, -r * 1.36, r * .4, -r * 1.24)
              ..quadraticBezierTo(r * .24, -r * 1.02, 0, -r * 1.08)
              ..close(),
            light);
      case MochiFlavour.ube:
        canvas.drawPath(
            Path()
              ..moveTo(0, -r * .86)
              ..quadraticBezierTo(-r * .04, -r * 1.0, r * .04, -r * 1.12),
            stem);
        final star = Path();
        const centre = Offset(0.06, -1.3);
        for (var k = 0; k < 10; k++) {
          final a = -math.pi / 2 + k * math.pi / 5;
          final len = k.isEven ? r * .2 : r * .085;
          final p = Offset(centre.dx * r, centre.dy * r) +
              Offset(math.cos(a) * len, math.sin(a) * len);
          k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
        }
        star.close();
        canvas.drawPath(star, Paint()..color = const Color(0xFFFFE27A));
        canvas.drawPath(
            star,
            Paint()
              ..color = const Color(0xFFF4B73A)
              ..style = PaintingStyle.stroke
              ..strokeJoin = StrokeJoin.round
              ..strokeWidth = r * .025);
      case MochiFlavour.mango:
        final flame = Path()
          ..moveTo(-r * .14, -r * .84)
          ..quadraticBezierTo(-r * .26, -r * 1.06, -r * .1, -r * 1.22)
          ..quadraticBezierTo(-r * .1, -r * 1.08, 0, -r * 1.04)
          ..quadraticBezierTo(-r * .04, -r * 1.24, r * .12, -r * 1.38)
          ..quadraticBezierTo(r * .1, -r * 1.16, r * .24, -r * 1.1)
          ..quadraticBezierTo(r * .3, -r * 1.22, r * .28, -r * 1.28)
          ..quadraticBezierTo(r * .46, -r * 1.04, r * .2, -r * .84)
          ..close();
        canvas.drawPath(
            flame,
            Paint()
              ..shader = const LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                    Color(0xFFFF6A3D),
                    Color(0xFFFFB84D),
                    Color(0xFFFFE08A)
                  ],
                      stops: [
                    0,
                    .6,
                    1
                  ])
                  .createShader(Rect.fromLTRB(-r * .3, -r * 1.4, r * .5, -r * .84)));
        canvas.drawPath(
            Path()
              ..moveTo(0, -r * .88)
              ..quadraticBezierTo(-r * .07, -r * 1.0, r * .02, -r * 1.12)
              ..quadraticBezierTo(r * .04, -r * 1.0, r * .14, -r * .98)
              ..quadraticBezierTo(r * .16, -r * .92, r * .09, -r * .86)
              ..close(),
            Paint()..color = const Color(0xFFFFF2C8).withValues(alpha: .9));
    }
  }

  void _feetAndArms(Canvas canvas, double r, double t, bool cheering) {
    final f = flavour.feet;
    final feet = Paint()
      ..shader = LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: f)
          .createShader(Rect.fromLTRB(-r, r * .76, r, r * .96));
    for (final x in [-r * .4, r * .4]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x, r * .86), width: r * .38, height: r * .2),
          feet);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x - r * .05, r * .8), width: r * .15, height: r * .05),
          Paint()..color = Colors.white.withValues(alpha: .25));
    }
    final arm = Paint()..color = Color.lerp(f[0], f[1], .25)!;
    for (final side in [-1.0, 1.0]) {
      final double angle;
      if (cheering) {
        angle = -1.25 + math.sin(t * math.pi * 8) * .2;
      } else if (talking && side > 0) {
        angle = -1.0 + math.sin(t * math.pi * 12) * .35; // A little wave.
      } else {
        angle = .35 + math.sin(t * math.pi * 2 + side) * .08;
      }
      canvas.save();
      canvas.translate(side * r * .92, r * .18);
      canvas.rotate(side * -angle);
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(side * r * .12, 0),
              width: r * .3,
              height: r * .18),
          arm);
      canvas.restore();
    }
  }

  void _face(Canvas canvas, double r, double t, bool happy) {
    final thinking = mood == CoachMood.thinking;
    final sleepy = mood == CoachMood.sleepy && !happy;
    final gaze = Offset(
        thinking
            ? r * .07
            : sleepy
                ? 0
                : math.sin(t * math.pi * 4) * r * .04,
        thinking ? -r * .07 : 0);
    // Two blinks per idle cycle, the second a quick double blink.
    double open = 1;
    for (final at in const [.31, .78, .84]) {
      final d = (t - at).abs();
      if (d < .025) open = math.min(open, d / .025);
    }
    final ink = Paint()..color = _ink;
    Paint line(double width) => Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * width;

    final blush = Paint()
      ..color = flavour.blush.withValues(alpha: happy ? .85 : .65)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .03);
    for (final x in [-r * .58, r * .58]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: Offset(x, r * .2), width: r * .3, height: r * .17),
          blush);
    }

    // Matcha rests with calm, closed eyes; Ube has big round eyes; Mango
    // frowns with determined brows; Peach is the classic Mochi face.
    final calm = flavour == MochiFlavour.matcha && !thinking;
    final fierce = flavour == MochiFlavour.mango && !sleepy;
    final eyeW = flavour == MochiFlavour.ube
        ? .34
        : fierce
            ? .24
            : .3;
    final eyeH = flavour == MochiFlavour.ube
        ? .44
        : fierce
            ? .3
            : .4;

    for (final side in [-1.0, 1.0]) {
      final c = Offset(side * r * .3, -r * .12) + gaze;
      if (happy) {
        // Smiling, upward-curved eyes.
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - r * .13, c.dy + r * .05)
              ..quadraticBezierTo(
                  c.dx, c.dy - r * .16, c.dx + r * .13, c.dy + r * .05),
            line(.075));
      } else if (sleepy || calm || open < .25) {
        canvas.drawPath(
            Path()
              ..moveTo(c.dx - r * .12, c.dy)
              ..quadraticBezierTo(c.dx, c.dy + r * .1, c.dx + r * .12, c.dy),
            line(.075));
      } else {
        canvas.drawOval(
            Rect.fromCenter(
                center: c, width: r * eyeW, height: r * eyeH * open),
            ink);
        // Big and small sparkle highlights.
        canvas.drawCircle(
            c + Offset(-r * eyeW * .18, -r * eyeH * .21 * open),
            r * eyeW * .27,
            Paint()..color = Colors.white);
        canvas.drawCircle(c + Offset(r * eyeW * .2, r * eyeH * .2 * open),
            r * eyeW * .12, Paint()..color = Colors.white.withValues(alpha: .85));
      }
      if (fierce) {
        // Outer end high, inner end low: a determined frown.
        canvas.drawLine(Offset(c.dx + side * r * .17, c.dy - r * .34),
            Offset(c.dx - side * r * .1, c.dy - r * .22), line(.07));
      }
    }

    final m = Offset(0, r * .24) + gaze * .4;
    if (thinking) {
      canvas.drawOval(
          Rect.fromCenter(
              center: m + Offset(r * .06, r * .02),
              width: r * .1,
              height: r * .12),
          ink);
    } else if (happy || talking) {
      // Open smile with a little tongue.
      final mouth = Path()
        ..moveTo(m.dx - r * .17, m.dy - r * .02)
        ..quadraticBezierTo(
            m.dx, m.dy + r * .32, m.dx + r * .17, m.dy - r * .02)
        ..close();
      canvas.drawPath(mouth, ink);
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(
          Rect.fromCenter(
              center: m + Offset(0, r * .16), width: r * .2, height: r * .12),
          Paint()..color = const Color(0xFFFF6F8E));
      canvas.restore();
    } else if (fierce) {
      // A confident smirk.
      canvas.drawPath(
          Path()
            ..moveTo(m.dx - r * .12, m.dy + r * .02)
            ..quadraticBezierTo(
                m.dx + r * .02, m.dy + r * .12, m.dx + r * .14, m.dy - r * .03),
          line(.06));
    } else {
      canvas.drawPath(
          Path()
            ..moveTo(m.dx - r * .09, m.dy)
            ..quadraticBezierTo(m.dx, m.dy + r * .08, m.dx + r * .09, m.dy),
          line(.06));
    }
  }

  void _sleepZs(Canvas canvas, double s, double t) {
    for (var i = 0; i < 3; i++) {
      final phase = (t * 2 + i / 3) % 1;
      final painter = TextPainter(
          text: TextSpan(
              text: 'z',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontWeight: FontWeight.w800,
                  fontVariations: const [FontVariation('wght', 800)],
                  fontSize: s * (.1 + phase * .07),
                  color: Colors.white
                      .withValues(alpha: math.sin(phase * math.pi) * .8))),
          textDirection: TextDirection.ltr)
        ..layout();
      painter.paint(canvas,
          Offset(s * (.68 + phase * .16), s * (.26 - phase * .24)));
      painter.dispose();
    }
  }

  void _thinkingDots(Canvas canvas, double s, double t) {
    for (var i = 0; i < 3; i++) {
      final phase = (t * 3 - i * .25) % 1;
      final rise = math.sin(phase * math.pi).clamp(0.0, 1.0);
      canvas.drawCircle(
          Offset(s * (.74 + i * .09), s * (.18 - rise * .06)),
          s * .028,
          Paint()..color = Colors.white.withValues(alpha: .35 + .6 * rise));
    }
  }

  void _sparkles(Canvas canvas, double s, double v) {
    final colors = [const Color(0xFFE9EAEE), Colors.white, flavour.accent];
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi / 2 + (i - 2) * .55;
      final phase = (v * 2 + i * .17) % 1;
      final distance = s * (.42 + phase * .16);
      final center = Offset(s * .5 + math.cos(angle) * distance,
          s * .52 + math.sin(angle) * distance);
      final r = s * .038 * math.sin(phase * math.pi);
      if (r <= 0) continue;
      final star = Path();
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        final len = k.isEven ? r : r * .35;
        final p = center + Offset(math.cos(a) * len, math.sin(a) * len);
        k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(star..close(), Paint()..color = colors[i % 3]);
    }
  }

  @override
  bool shouldRepaint(_RepPainter old) =>
      old.mood != mood || old.talking != talking || old.flavour != flavour;
}
