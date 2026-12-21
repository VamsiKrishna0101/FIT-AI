import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/ds_colors.dart';
import '../../core/theme/ds_motion.dart';
import '../onboarding/components/onboarding_coach.dart';

/// Shared black-and-white pieces of Mochi's XP look.

bool mochiLiveMotion(BuildContext context) =>
    OnboardingCoach.liveMotion &&
    !DSMotion.reduced(context) &&
    TickerMode.valuesOf(context).enabled;

/// White XP bar with a soft glow and a slow shine sweeping across it.
class MochiXpBar extends StatefulWidget {
  final double progress;
  final double height;
  const MochiXpBar({super.key, required this.progress, this.height = 8});
  @override
  State<MochiXpBar> createState() => _MochiXpBarState();
}

class _MochiXpBarState extends State<MochiXpBar>
    with SingleTickerProviderStateMixin {
  late final _shine = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!mochiLiveMotion(context)) {
      _shine.stop();
    } else if (!_shine.isAnimating) {
      _shine.repeat();
    }
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: widget.height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.height),
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xFF38383B))),
            FractionallySizedBox(
              widthFactor: widget.progress.clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.height),
                    color: DSColors.silver),
                child: AnimatedBuilder(
                  animation: _shine,
                  builder: (_, __) => FractionalTranslation(
                    translation: Offset(-1 + _shine.value * 2.5, 0),
                    child: const DecoratedBox(
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                      Color(0x00FFFFFF),
                      Color(0x88FFFFFF),
                      Color(0x00FFFFFF)
                    ]))),
                  ),
                ),
              ),
            ),
          ]),
        ),
      );
}

/// The Aura currency mark: a clean white four-point sparkle with a small
/// twin, drawn like the app's other line-weight icons.
class AuraCrystal extends StatelessWidget {
  final double size;
  final Color color;
  const AuraCrystal({super.key, this.size = 18, this.color = DSColors.silver});
  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size, child: CustomPaint(painter: _AuraMarkPainter(color)));
}

class _AuraMarkPainter extends CustomPainter {
  final Color color;
  _AuraMarkPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()..color = color;
    canvas.drawPath(_star(Offset(w * .42, w * .56), w * .42), paint);
    canvas.drawPath(_star(Offset(w * .82, w * .2), w * .16), paint);
  }

  @override
  bool shouldRepaint(covariant _AuraMarkPainter old) => old.color != color;
}

/// Aura balance pill for the right side of a header, styled like Today's
/// calendar button.
class AuraChip extends StatelessWidget {
  final int aura;
  const AuraChip({super.key, required this.aura});
  @override
  Widget build(BuildContext context) => Semantics(
        label: '$aura Aura',
        child: Container(
          height: 34,
          padding: const EdgeInsets.fromLTRB(11, 0, 13, 0),
          decoration: BoxDecoration(
              color: DSColors.bgCard,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: DSColors.border, width: .7)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AuraCrystal(size: 15),
            const SizedBox(width: 7),
            Text('$aura',
                style: const TextStyle(
                    color: DSColors.silver,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
          ]),
        ),
      );
}

Path _star(Offset c, double r) {
  final p = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4 - math.pi / 2;
    final d = i.isEven ? r : r * .3;
    final o = c + Offset(math.cos(a) * d, math.sin(a) * d);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// Four-point sparkle, used for glints.
class MochiSparkle extends StatelessWidget {
  final double size;
  final Color color;
  const MochiSparkle({super.key, this.size = 20, this.color = Colors.white});
  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size, child: CustomPaint(painter: _SparklePainter(color)));
}

class _SparklePainter extends CustomPainter {
  final Color color;
  _SparklePainter(this.color);
  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      _star(size.center(Offset.zero), size.width / 2), Paint()..color = color);
  @override
  bool shouldRepaint(covariant _SparklePainter old) => old.color != color;
}

/// One rank's metal: light, mid and dark tones, its glow and the letter ink.
class RankStyle {
  final Color light, mid, dark, glow, ink;
  final bool prism;
  const RankStyle(this.light, this.mid, this.dark, this.glow, this.ink,
      {this.prism = false});
}

/// Our rank badge: a metal crest shield with the rank letter, E to SS. Each
/// rank has its own metal (iron, bronze, silver, gold, ice, mythic purple);
/// SS is holographic. Ranks are named by letter only.
/// Ranks are the one place outside Mochi that gets colour (founder, 2026-12-19).
class RankBadge extends StatelessWidget {
  final String rank;
  final double size;
  final bool lit;
  const RankBadge(
      {super.key, required this.rank, this.size = 30, this.lit = true});

  static RankStyle styleOf(String rank) => switch (rank) {
        'D' => const RankStyle(Color(0xFFFFD6B0), Color(0xFFD9864C),
            Color(0xFF7A3D1A), Color(0xFFE58A4E), Colors.white),
        'C' => const RankStyle(Color(0xFFFFFFFF), Color(0xFFC9D2DE),
            Color(0xFF75818F), Color(0xFFDCE6F2), Color(0xFF1A1F26)),
        'B' => const RankStyle(Color(0xFFFFF4B8), Color(0xFFF7C443),
            Color(0xFFA06A12), Color(0xFFFFC53D), Color(0xFF3A2500)),
        'A' => const RankStyle(Color(0xFFF0FCFF), Color(0xFF8ED8FF),
            Color(0xFF2B7FD6), Color(0xFF66CCFF), Color(0xFF06264A)),
        'S' => const RankStyle(Color(0xFFFFE0FF), Color(0xFFC57CFF),
            Color(0xFF5E22CF), Color(0xFFC27BFF), Colors.white),
        'SS' => const RankStyle(Color(0xFFFFFFFF), Color(0xFFFF7AD9),
            Color(0xFF6A5CFF), Color(0xFFFF8BE0), Color(0xFF14082A),
            prism: true),
        _ => const RankStyle(Color(0xFFD3D8DF), Color(0xFF7D848E),
            Color(0xFF363B43), Color(0xFF9AA3AE), Colors.white),
      };

  /// "E rank", "SS rank".
  static String labelOf(String rank) => '$rank rank';

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _BadgePainter(rank, styleOf(rank), lit)));
}

class _BadgePainter extends CustomPainter {
  final String rank;
  final RankStyle st;
  final bool lit;
  _BadgePainter(this.rank, this.st, this.lit);

  @override
  void paint(Canvas canvas, Size size) {
    // Ranks not reached yet keep their real colours, dimmed, with no glow,
    // so the road shows what you're chasing.
    if (!lit) {
      canvas.saveLayer(Offset.zero & size,
          Paint()..color = Colors.white.withValues(alpha: .68));
    }
    _paintGem(canvas, size);
    if (!lit) canvas.restore();
  }

  void _paintGem(Canvas canvas, Size size) {
    final s = st;
    // A crest shield drawn on a 40 x 45 grid, centred in the square box.
    final k = size.height / 45;
    final dx = (size.width - 40 * k) / 2;
    Offset p(double x, double y) => Offset(dx + x * k, y * k);
    Path shield(double inset) {
      final t = inset;
      final a = p(20, 2 + t), b = p(36 - t, 7 + t * .7), c = p(36 - t, 20);
      final d = p(20, 43 - t * 1.2), e = p(4 + t, 20), f = p(4 + t, 7 + t * .7);
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy)
        ..lineTo(c.dx, c.dy);
      final c1 = p(36 - t, 31 - t * .4), c2 = p(29 - t * .3, 38 - t * .6);
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, d.dx, d.dy);
      final c3 = p(11 + t * .3, 38 - t * .6), c4 = p(4 + t, 31 - t * .4);
      path
        ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, e.dx, e.dy)
        ..lineTo(f.dx, f.dy)
        ..close();
      return path;
    }

    final box = Offset.zero & size;
    final outline = shield(0);
    // Soft glow in the rank's colour; the top ranks glow wider.
    if (lit) {
      final wide = rank == 'S' || rank == 'SS' || rank == 'A';
      canvas.drawPath(
          outline,
          Paint()
            ..color = s.glow.withValues(alpha: wide ? .5 : .3)
            ..maskFilter = MaskFilter.blur(
                BlurStyle.normal, size.width * (wide ? .14 : .08)));
    }
    // Metal body.
    canvas.drawPath(
        outline,
        Paint()
          ..shader = (s.prism
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                          Color(0xFFFF9AD5),
                          Color(0xFFFFE17A),
                          Color(0xFF8FF0C8),
                          Color(0xFF8FB8FF),
                          Color(0xFFD79BFF),
                        ])
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [s.light, s.mid, s.dark],
                      stops: const [0, .55, 1]))
              .createShader(box));
    // Left half catches the light, right half sits in shade.
    canvas.save();
    canvas.clipPath(outline);
    canvas.drawRect(Rect.fromLTRB(size.width / 2, 0, size.width, size.height),
        Paint()..color = Colors.black.withValues(alpha: .12));
    canvas.restore();
    // Inner bevel line.
    canvas.drawPath(
        shield(3.4),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(.8, size.width * .03)
          ..color = Colors.white.withValues(alpha: .55));
    // Sparkle on the top ranks.
    if (lit && (rank == 'A' || rank == 'S' || rank == 'SS')) {
      canvas.drawPath(
          _star(p(33, 6), size.width * .1), Paint()..color = Colors.white);
    }
    // Rank letter: white with a dark edge in the rank's own shade.
    final fontSize = size.height * (rank.length > 1 ? .3 : .38);
    final letter = TextPainter(
        text: TextSpan(
            text: rank,
            style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                letterSpacing: -.4,
                height: 1,
                shadows: [
                  Shadow(
                      color: (s.prism ? const Color(0xFF5B3B8A) : s.dark)
                          .withValues(alpha: .9),
                      blurRadius: size.width * .04,
                      offset: Offset(0, size.width * .02))
                ])),
        textDirection: TextDirection.ltr)
      ..layout();
    letter.paint(canvas,
        p(20, 22) - Offset(letter.width / 2, letter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _BadgePainter old) =>
      old.rank != rank || old.lit != lit;
}

/// White pill with the level, like the app's selected day.
class MochiLevelPill extends StatelessWidget {
  final int level;
  final double fontSize;
  const MochiLevelPill({super.key, required this.level, this.fontSize = 11});
  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(
            horizontal: fontSize * .75, vertical: fontSize * .2),
        decoration: BoxDecoration(
            color: const Color(0xFFE9E9EC),
            borderRadius: BorderRadius.circular(99)),
        child: Text('LV $level',
            style: TextStyle(
                color: Colors.black,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
                letterSpacing: .3)),
      );
}

/// Mochi inside a ring that fills with XP toward the next level, in the
/// rank's colour. Used by the Today badge and the Mochi screen.
class MochiXpRing extends StatelessWidget {
  final double progress, size, stroke;
  final Color color;
  final Widget child;
  const MochiXpRing(
      {super.key,
      required this.progress,
      required this.size,
      required this.color,
      required this.child,
      this.stroke = 3});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: Stack(children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) =>
                  CustomPaint(painter: _XpRingPainter(v, color, stroke)),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(stroke * 2.2),
              child: ClipOval(
                child: ColoredBox(color: DSColors.bgInset, child: child),
              ),
            ),
          ),
        ]),
      );
}

class _XpRingPainter extends CustomPainter {
  final double progress, stroke;
  final Color color;
  _XpRingPainter(this.progress, this.color, this.stroke);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = Colors.white.withValues(alpha: .12));
    if (progress <= 0) return;
    canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color);
  }

  @override
  bool shouldRepaint(covariant _XpRingPainter old) =>
      old.progress != progress || old.color != color || old.stroke != stroke;
}

/// Back button, centred title and Aura balance: the top of Mochi's screens.
class MochiTopBar extends StatelessWidget {
  final String title;
  final int aura;
  const MochiTopBar({super.key, required this.title, required this.aura});
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 40,
        child: Stack(alignment: Alignment.center, children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.3)),
          Row(children: [
            Semantics(
              button: true,
              label: 'Back',
              child: Material(
                color: DSColors.bgCard,
                shape: const CircleBorder(),
                child: InkWell(
                  key: const ValueKey('mochi-back'),
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.maybePop(context),
                  child: const SizedBox.square(
                      dimension: 36,
                      child: Icon(Icons.arrow_back_ios_new_rounded,
                          color: DSColors.silver, size: 16)),
                ),
              ),
            ),
            const Spacer(),
            AuraChip(key: const ValueKey('mochi-aura'), aura: aura),
          ]),
        ]),
      );
}

/// The Today card surface: dark grey, 18 px corners, hairline border.
class MochiCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool hero;
  const MochiCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.hero = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
            color: DSColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: hero ? DSColors.borderHi : DSColors.border, width: .7)),
        child: child,
      );
}
