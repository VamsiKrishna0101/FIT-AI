import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/ds_motion.dart';
import '../onboarding/components/onboarding_coach.dart';

/// Shared pieces of Mochi's screens.

bool mochiLiveMotion(BuildContext context) =>
    OnboardingCoach.liveMotion &&
    !DSMotion.reduced(context) &&
    TickerMode.valuesOf(context).enabled;

/// What Mochi gets to wear at each rank.
String mochiRankReward(String rank) => switch (rank) {
      'D' => 'First medal',
      'C' => 'Red cape',
      'B' => 'Gold crown',
      'A' => 'Blue glow',
      'S' => 'Angel wings',
      'SS' => 'Rainbow ring',
      _ => 'Just hatched',
    };

/// Each rank's stand on the road.
Color mochiRankColour(String rank) => Color(switch (rank) {
      'D' => 0xFFF2B27E,
      'C' => 0xFFD9DEEA,
      'B' => 0xFFFFD773,
      'A' => 0xFFA6DCFF,
      'S' => 0xFFC39BFF,
      'SS' => 0xFFFFB6D0,
      _ => 0xFFC5C8D4,
    });

/// Text and buttons on Mochi's coloured scenes.
const mochiInk = Color(0xFF2B1522);

/// Aura in Mochi's shop: a soft pink-to-blue sparkle.
class AuraGem extends StatelessWidget {
  final double size;
  const AuraGem({super.key, this.size = 20});
  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size, child: const CustomPaint(painter: _AuraGemPainter()));
}

class _AuraGemPainter extends CustomPainter {
  const _AuraGemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final gem = Path()
      ..moveTo(12, .8)
      ..quadraticBezierTo(13.8, 10.2, 23.2, 12)
      ..quadraticBezierTo(13.8, 13.8, 12, 23.2)
      ..quadraticBezierTo(10.2, 13.8, .8, 12)
      ..quadraticBezierTo(10.2, 10.2, 12, .8)
      ..close();
    final paint = Paint()
      ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFC2DA), Color(0xFFB9A2FF), Color(0xFF7FB4FF)])
          .createShader(const Rect.fromLTWH(0, 0, 24, 24));
    canvas.drawPath(gem, paint);
    canvas.drawPath(
        gem,
        paint
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.5);
    canvas.drawPath(
        Path()
          ..moveTo(12, 5)
          ..quadraticBezierTo(12.5, 9.5, 9, 12),
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.6);
  }

  @override
  bool shouldRepaint(_AuraGemPainter old) => false;
}

/// The Aura balance on Mochi's coloured scenes.
class MochiAuraPill extends StatelessWidget {
  final int aura;
  const MochiAuraPill({super.key, required this.aura});

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$aura Aura',
        excludeSemantics: true,
        child: Container(
          constraints: const BoxConstraints(minHeight: 42),
          padding: const EdgeInsets.fromLTRB(11, 0, 15, 0),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(21)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AuraGem(size: 20),
            const SizedBox(width: 7),
            Text('$aura',
                style: const TextStyle(
                    color: mochiInk,
                    fontSize: 16,
                    letterSpacing: -.2,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

/// A full-width round button on Mochi's screens.
class MochiWideButton extends StatelessWidget {
  final String label;
  final Color fill, ink;
  final VoidCallback onTap;
  const MochiWideButton(
      {super.key,
      required this.label,
      required this.fill,
      required this.ink,
      required this.onTap});
  @override
  Widget build(BuildContext context) => FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: fill,
          foregroundColor: ink,
          shape: const StadiumBorder()),
      child: Text(label,
          style: const TextStyle(
              fontSize: 17, letterSpacing: -.3, fontWeight: FontWeight.w600)));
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
