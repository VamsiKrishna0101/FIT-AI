import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/ds_motion.dart';
import '../../mochi/mochi_drawing.dart';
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

/// Mochi: one round, squishy coach in the flavour the user picked (or
/// [flavour] when given), wearing [outfit] when it has one on.
/// It breathes, blinks and glances around, hops when the user chooses
/// something, thinks while a plan is built and cheers when it is ready.
class CoachMascot extends StatefulWidget {
  final double size;
  final CoachMood mood;

  /// Mochi waves and opens its mouth while "speaking".
  final bool talking;

  /// Draws this flavour instead of the user's own Mochi (the picker uses it).
  final MochiFlavour? flavour;

  /// Mochi stands on a light colour instead of the app's black: a softer
  /// shadow and no glow.
  final bool bright;

  /// The outfit Mochi wears, by its shop id. Plain Mochi by default.
  final String outfit;

  /// Where Mochi's feet touch the floor, as a fraction of [size].
  static const groundLine = .926;

  /// Drawing units to widget size: Mochi is about 72% as wide as its box.
  static const unit = .34 * 2.12 / 228;
  const CoachMascot(
      {super.key,
      this.size = 64,
      this.mood = CoachMood.listening,
      this.talking = false,
      this.bright = false,
      this.outfit = MochiDrawing.bare,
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
                          bright: widget.bright,
                          outfit: widget.outfit,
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
  final bool talking, bright;
  final String outfit;
  final MochiFlavour flavour;
  _RepPainter(
      {required this.idle,
      required this.hop,
      required this.mood,
      required this.talking,
      required this.bright,
      required this.outfit,
      required this.flavour})
      : super(repaint: Listenable.merge([idle, hop]));

  late final _mochi = MochiDrawing.of(outfit, flavour);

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
    final breath = wave * .02;
    final lift = (breath + jump * .17 + bounce) * s;

    _haloAndShadow(canvas, s, r, lift);
    _figure(canvas, s, r, t, lift, wave, happy, cheering);

    if (mood == CoachMood.thinking) _thinkingDots(canvas, s, t);
    if (mood == CoachMood.sleepy ||
        (!happy &&
            mood == CoachMood.listening &&
            _mochi.restingFace == MochiFace.sleepy)) {
      _sleepZs(canvas, s, t);
    }
    if (cheering || jump > 0) _sparkles(canvas, s, cheering ? t : h);
  }

  void _haloAndShadow(Canvas canvas, double s, double r, double lift) {
    // A faint glow behind Mochi, so it lifts off the black background.
    if (!bright) {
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
    }

    final shadowScale = 1 - (lift / s).clamp(-.1, .3);
    canvas.drawOval(
        Rect.fromCenter(
            center: Offset(s * .5, s * .95),
            width: s * .52 * shadowScale,
            height: s * .07 * shadowScale),
        Paint()
          ..color = Colors.black.withValues(alpha: bright ? .26 : .55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .02));
  }

  void _figure(Canvas canvas, double s, double r, double t, double lift,
      double wave, bool happy, bool cheering) {
    canvas.save();
    canvas.translate(s * .5, s * .6 - lift);
    canvas.rotate(wave * .03 +
        (mood == CoachMood.thinking
            ? .07
            : mood == CoachMood.sleepy
                ? -.1
                : 0));
    canvas.scale(s * CoachMascot.unit);
    // Feet on the ground line, whatever Mochi wears.
    canvas.translate(
        -MochiDrawing.size.width / 2,
        (CoachMascot.groundLine - .6) / CoachMascot.unit - MochiDrawing.ground);
    _mochi.paint(canvas, _pose(t, happy, cheering));
    canvas.restore();
  }

  MochiPose _pose(double t, bool happy, bool cheering) {
    final thinking = mood == CoachMood.thinking;
    final sleepy = mood == CoachMood.sleepy && !happy;
    // Two blinks per idle cycle, the second a quick double blink.
    double open = 1;
    for (final at in const [.31, .78, .84]) {
      final d = (t - at).abs();
      if (d < .025) open = math.min(open, d / .025);
    }
    // A little wave while Mochi talks.
    final waving = talking && !cheering;
    return MochiPose(
        face: happy
            ? MochiFace.happy
            : sleepy
                ? MochiFace.sleepy
                : thinking
                    ? MochiFace.calm
                    : null,
        open: open,
        gaze: thinking
            ? const Offset(8, -8)
            : sleepy
                ? Offset.zero
                : Offset(math.sin(t * math.pi * 4) * 4, 0),
        talking: talking,
        left: cheering ? 1 : 0,
        right: cheering || waving ? 1 : 0,
        wobble: cheering
            ? math.sin(t * math.pi * 8) * .2
            : waving
                ? math.sin(t * math.pi * 12) * .25
                : math.sin(t * math.pi * 2) * .06);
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
      old.mood != mood || old.talking != talking || old.bright != bright || old.outfit != outfit || old.flavour != flavour;
}
