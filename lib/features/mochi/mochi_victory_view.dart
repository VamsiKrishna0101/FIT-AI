import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../onboarding/components/coach_mascot.dart';
import 'mochi_confetti.dart';
import 'mochi_drawing.dart';
import 'mochi_outfit.dart';
import 'mochi_repository.dart';
import 'mochi_ride_bar.dart';
import 'mochi_transform.dart';
import 'mochi_visuals.dart';

/// What the finished workout did. Optional: XP that arrives on Today has no
/// workout attached.
class VictoryStats {
  /// The workout's name, like "Push day".
  final String? name;
  final int minutes, sets;
  final double volumeKg;
  const VictoryStats(
      {this.name,
      required this.minutes,
      required this.sets,
      required this.volumeKg});
}

/// Workout finished: Mochi eats one glowing orb per reward while the XP bar
/// fills, then turns into the transformation this account uses. A new rank
/// follows on its own page.
///
/// One controller drives the first page, so every frame is a pure function of
/// time: a tap skips to the end, and reduced motion shows the end at once.
class MochiVictoryView extends StatefulWidget {
  final MochiCelebration celebration;
  final VictoryStats? stats;
  const MochiVictoryView({super.key, required this.celebration, this.stats});

  /// Tests turn motion off app-wide; frame previews switch it back on here.
  @visibleForTesting
  static bool forceMotion = false;

  static Future<void> show(BuildContext context, MochiCelebration c,
          {VictoryStats? stats}) =>
      Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
          opaque: true,
          barrierDismissible: false,
          transitionDuration: const Duration(milliseconds: 260),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (_, __, ___) =>
              MochiVictoryView(celebration: c, stats: stats),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child)));

  @override
  State<MochiVictoryView> createState() => _MochiVictoryViewState();
}

/// When each beat happens, in milliseconds.
class _Timeline {
  static const landAt = 250, landEnd = 800, orbsAt = 700, eatAt = 1350;
  static const orbGap = 90, eatGap = 620, flight = 420;
  final int orbs;
  final bool level, form;
  const _Timeline(this.orbs, this.level, this.form);

  /// The moment orb [i] reaches Mochi.
  int bite(int i) => eatAt + i * eatGap + flight;
  int get eaten => orbs == 0 ? eatAt : bite(orbs - 1) + 260;
  int get levelAt => eaten + 120;
  int get changeAt => level ? levelAt + 900 : eaten + 150;
  int get changeEnd =>
      changeAt + (form ? MochiTransform.duration.inMilliseconds : 0);
  int get doneAt => changeEnd + 100;
  int get total => doneAt + 500;
}

class _Orb {
  final String label;
  final int xp;
  final Color light, deep;
  const _Orb(this.label, this.xp, this.light, this.deep);

  static List<_Orb> of(List<MochiReward> rewards) {
    final out = [
      for (final r in rewards)
        switch (r.quest) {
          'WORKOUT' => _Orb('Workout', r.xp, const Color(0xFFFFC9B8),
              const Color(0xFFF98F7C)),
          'EXERCISES' => _Orb(
              '${(r.xp / 5).round()} ${r.xp == 5 ? 'exercise' : 'exercises'}',
              r.xp,
              const Color(0xFFD9CCFF),
              const Color(0xFFA78BEA)),
          'PR' => _Orb('New best', r.xp, const Color(0xFFFFE9A6),
              const Color(0xFFFBB53F)),
          'PHOTO' => _Orb('Photo', r.xp, const Color(0xFFC6E6FF),
              const Color(0xFF6FB2F5)),
          'CHECK_IN' => _Orb('Check-in', r.xp, const Color(0xFFFFC6D9),
              const Color(0xFFF77BA5)),
          _ => _Orb(r.label, r.xp, const Color(0xFFE3E6F2),
              const Color(0xFFA9B1CE)),
        }
    ];
    // The new best last, so the row ends on a high.
    out.sort((a, b) =>
        (a.label == 'New best' ? 1 : 0) - (b.label == 'New best' ? 1 : 0));
    return out.take(4).toList();
  }
}

class _MochiVictoryViewState extends State<MochiVictoryView>
    with SingleTickerProviderStateMixin {
  late final MochiCelebration c = widget.celebration;
  late final MochiLook look = c.state.look ?? MochiLook.starter;
  late final String? form =
      look.form != null && MochiDrawing.has(look.form!) ? look.form : null;
  late final List<_Orb> orbs = _Orb.of(c.rewards);
  late final tl = _Timeline(orbs.length, c.levelledUp, form != null);
  late final _t = AnimationController(
      vsync: this, duration: Duration(milliseconds: tl.total));
  final _fired = <int>{};
  bool _rank = false;

  /// The rank bonus is shown on the rank page.
  late final int _aura = c.auraGained -
      MochiState.rankLadder
          .where((r) => r.level > c.levelBefore && r.level <= c.levelAfter)
          .fold(0, (sum, r) => sum + r.aura);

  @override
  void initState() {
    super.initState();
    _t.addListener(_haptics);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MochiVictoryView.forceMotion && !mochiLiveMotion(context)) {
      _skip();
    } else if (!_t.isAnimating && _t.value == 0) {
      _t.forward();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  void _haptics() {
    final ms = _t.value * tl.total;
    void once(int id, num at, void Function() buzz) {
      if (ms >= at && _fired.add(id)) buzz();
    }

    once(0, _Timeline.landAt + 260, HapticFeedback.mediumImpact);
    for (var i = 0; i < orbs.length; i++) {
      once(1 + i, tl.bite(i), HapticFeedback.lightImpact);
    }
    if (c.levelledUp) once(10, tl.levelAt, HapticFeedback.heavyImpact);
    if (form != null) {
      once(11, tl.changeAt + 780, HapticFeedback.heavyImpact);
    }
  }

  void _skip() {
    if (_t.value >= 1) return;
    _fired.addAll(List.generate(16, (i) => i));
    _t.value = 1;
  }

  void _continue() => c.rankedUp
      ? setState(() => _rank = true)
      : unawaited(Navigator.of(context).maybePop());

  /// 0→1 between two moments, eased.
  static double _seg(double ms, num from, num to,
          [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Material(
          color: Colors.black,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: AnimatedSwitcher(
              duration: Duration(
                  milliseconds: MochiVictoryView.forceMotion ||
                          mochiLiveMotion(context)
                      ? 300
                      : 0),
              child: _rank
                  ? _RankUp(celebration: c, look: look)
                  : GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _skip,
                      child: LayoutBuilder(builder: (context, box) {
                        final pad = MediaQuery.paddingOf(context);
                        return AnimatedBuilder(
                            animation: _t,
                            builder: (context, _) =>
                                _frame(_t.value * tl.total, box.biggest, pad));
                      }),
                    ),
            ),
          ),
        ),
      );

  /// XP eaten so far, 0 to 1. Each bite is worth its orb.
  double _eaten(double ms) {
    if (orbs.isEmpty) return _seg(ms, _Timeline.eatAt, tl.eaten);
    final all = orbs.fold(0, (s, o) => s + o.xp);
    if (all <= 0) return ms >= tl.eaten ? 1 : 0;
    var sum = 0.0;
    for (final (i, o) in orbs.indexed) {
      sum += o.xp * _seg(ms, tl.bite(i), tl.bite(i) + 260);
    }
    return sum / all;
  }

  Widget _frame(double ms, Size box, EdgeInsets pad) {
    final w = box.width, h = box.height;
    final k = math.min(1.0, math.min(w / 393, h / 800));

    // ---- where things go, from the bottom up ----
    final buttonAt = math.max(pad.bottom, 14.0) + 10;
    final barAt = buttonAt + 56 + 22 * k;
    final orbsAt = barAt + 76 + 24 * k;
    final gainAt = orbsAt + 84 * k + 14 * k;
    final titleAt = pad.top + 26 * k;
    final mochiTop = titleAt + 84 * k;
    final mochiRoom = h - gainAt - 48 * k - mochiTop;
    // CoachMascot leaves air around Mochi, so its box may be a bit larger.
    final mochiSize = math.min(w * .74, mochiRoom * 1.02);
    final mochi = Offset(w / 2, mochiTop + mochiRoom / 2);

    // ---- numbers ----
    final eaten = _eaten(ms);
    final before = MochiState.levelOf(c.xpBefore);
    final after = MochiState.levelOf(c.xpAfter);
    final crossed = c.levelledUp && ms >= tl.levelAt;
    final level = crossed ? after.$1 : before.$1;
    final need = MochiState.xpForLevel(level).toDouble();
    final double into;
    if (!c.levelledUp) {
      into = before.$2 + (after.$2 - before.$2) * eaten;
    } else if (!crossed) {
      into = before.$2 + (need - before.$2) * eaten;
    } else {
      into = after.$2 * _seg(ms, tl.levelAt + 200, tl.levelAt + 800);
    }
    final maxed = level >= MochiState.maxLevel;

    final stats = widget.stats;
    final title = stats == null
        ? 'Nice work'
        : stats.name == null
            ? 'Workout done'
            : '${stats.name} done';
    final swap = c.levelledUp ? _seg(ms, tl.levelAt, tl.levelAt + 360) : 0.0;

    return Stack(clipBehavior: Clip.hardEdge, children: [
      Positioned.fill(
        child: DecoratedBox(
            decoration: BoxDecoration(
                gradient: RadialGradient(
                    center: Alignment(0, mochi.dy / h * 2 - 1),
                    radius: 1.15,
                    stops: const [
              0,
              .52,
              1
            ],
                    colors: const [
              Color(0xFF4B3A86),
              Color(0xFF1B1536),
              Colors.black
            ]))),
      ),
      if (ms > _Timeline.landAt)
        Positioned.fill(
            child: CustomPaint(
                painter: _Stars(
                    mochi: mochi,
                    reach: mochiSize * .62,
                    show: _seg(ms, _Timeline.landEnd, 1400),
                    turn: ms / 1000,
                    burst: c.levelledUp
                        ? _seg(ms, tl.levelAt, tl.levelAt + 900, Curves.linear)
                        : 0))),
      Positioned(
        left: 24,
        right: 24,
        top: titleAt,
        height: 76 * k,
        child: Stack(alignment: Alignment.topCenter, children: [
          Opacity(
              opacity: _seg(ms, 100, 500) * (1 - swap),
              child: _heading(title, _summary(stats), k)),
          if (swap > 0)
            Opacity(
              opacity: swap,
              child: Transform.scale(
                scale: 1.5 - .5 * Curves.easeOutBack.transform(swap),
                child: _heading(
                    'Level ${after.$1}',
                    'You levelled up',
                    k,
                    key: const ValueKey('mochi-victory-levelup')),
              ),
            ),
        ]),
      ),
      Positioned(
        left: mochi.dx - mochiSize / 2,
        top: mochi.dy - mochiSize / 2,
        width: mochiSize,
        height: mochiSize,
        child: _mochi(ms, mochiSize),
      ),
      Positioned(
        left: 16,
        right: 16,
        bottom: gainAt,
        child: Opacity(
            opacity: _seg(ms, _Timeline.orbsAt, _Timeline.orbsAt + 300),
            child: _gain(eaten, k)),
      ),
      for (final (i, o) in orbs.indexed) ..._orb(ms, i, o, w, h, k, orbsAt, mochi),
      Positioned(
        left: 20,
        right: 20,
        bottom: barAt,
        child: Opacity(
          opacity: _seg(ms, _Timeline.orbsAt, _Timeline.orbsAt + 300),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text('Level $level',
                  key: const ValueKey('mochi-victory-level'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      letterSpacing: -.3,
                      fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(
                  maxed ? 'Max level' : '${into.round()} of ${need.round()} XP',
                  style: const TextStyle(
                      color: _lilac,
                      fontSize: 15,
                      letterSpacing: -.3,
                      fontWeight: FontWeight.w500)),
            ]),
            MochiRideBar(
                progress: maxed ? 1 : into / need,
                flavour: c.state.flavour,
                glide: false),
          ]),
        ),
      ),
      Positioned(
        left: 20,
        right: 20,
        bottom: buttonAt,
        child: _doneButton(ms),
      ),
    ]);
  }

  Widget _doneButton(double ms) {
    final done = _seg(ms, tl.doneAt, tl.total);
    if (done <= 0) {
      return SizedBox(
        height: 56,
        child: Center(
          child: Opacity(
            opacity: _seg(ms, 900, 1300),
            child: const Text('Tap to skip',
                style: TextStyle(
                    color: Color(0xFF9A93B0),
                    fontSize: 14,
                    letterSpacing: -.15,
                    fontWeight: FontWeight.w500)),
          ),
        ),
      );
    }
    return IgnorePointer(
      ignoring: done < 1,
      child: Opacity(
        opacity: done,
        child: MochiWideButton(
            key: const ValueKey('mochi-victory-continue'),
            label: 'Continue',
            fill: Colors.white,
            ink: const Color(0xFF111111),
            onTap: _continue),
      ),
    );
  }

  String? _summary(VictoryStats? s) {
    if (s == null) return null;
    final kg = NumberFormat.decimalPattern().format(s.volumeKg.round());
    return [
      if (s.minutes > 0) '${s.minutes} min',
      '${s.sets} ${s.sets == 1 ? 'set' : 'sets'}',
      if (s.volumeKg > 0) '$kg kg lifted',
    ].join(', ');
  }

  static Widget _heading(String title, String? detail, double k, {Key? key}) =>
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(children: [
          Text(title,
              key: key,
              maxLines: 1,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 34 * k,
                  height: 1.15,
                  letterSpacing: -1.5 * k,
                  fontWeight: FontWeight.w700)),
          if (detail != null) ...[
            SizedBox(height: 5 * k),
            Text(detail,
                maxLines: 1,
                style: TextStyle(
                    color: _lilac,
                    fontSize: math.max(14, 16 * k),
                    letterSpacing: -.3,
                    fontWeight: FontWeight.w500)),
          ],
        ]),
      );

  Widget _mochi(double ms, double size) {
    if (form != null && ms >= tl.changeAt && ms < tl.changeEnd) {
      return CustomPaint(
          painter: MochiTransformPainter(
              from: look.art,
              to: form!,
              flavour: c.state.flavour,
              t: (ms - tl.changeAt) / (tl.changeEnd - tl.changeAt)));
    }
    final changed = form != null && ms >= tl.changeEnd;
    // Drops in with one squash, then a gulp for every orb.
    final land = _seg(ms, _Timeline.landAt, _Timeline.landEnd, Curves.linear);
    var squash = 0.0;
    if (land > .45 && land < 1) {
      squash = math.sin((land - .45) / .55 * math.pi * 2.2) * (1 - land) * .4;
    }
    var chewing = false;
    for (var i = 0; i < orbs.length; i++) {
      final since = ms - tl.bite(i);
      if (since >= 0 && since < 320) {
        squash += math.sin(since / 320 * math.pi * 2) * .07;
      }
      if (since > -220 && since < 260) chewing = true;
    }
    final drop = Curves.easeInCubic.transform((land / .45).clamp(0, 1));
    return Opacity(
      opacity: ms < _Timeline.landAt ? 0 : 1,
      child: Transform.translate(
        offset: Offset(0, -(1 - drop) * size * 1.6),
        child: Transform(
          alignment: const Alignment(0, .84),
          transform: Matrix4.diagonal3Values(1 + squash, 1 - squash, 1),
          child: CoachMascot(
              // A new life after the change, so it cheers as the new Mochi.
              key: ValueKey(changed),
              size: size,
              flavour: c.state.flavour,
              outfit: changed ? form! : look.art,
              mood: chewing || ms >= tl.eaten
                  ? CoachMood.cheer
                  : CoachMood.listening),
        ),
      ),
    );
  }

  Widget _gain(double eaten, double k) {
    TextStyle number(double size) => TextStyle(
        color: Colors.white,
        fontSize: size * k,
        height: 1.1,
        letterSpacing: -2 * k,
        fontFeatures: const [FontFeature.tabularFigures()],
        fontWeight: FontWeight.w700);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('+${(c.gained * eaten).round()}',
            key: const ValueKey('mochi-victory-xp'), style: number(42)),
        SizedBox(width: 6 * k),
        Text('XP',
            style: TextStyle(
                color: Colors.white,
                fontSize: 19 * k,
                letterSpacing: -.4,
                fontWeight: FontWeight.w600)),
        if (_aura > 0) ...[
          SizedBox(width: 26 * k),
          AuraGem(size: 32 * k),
          SizedBox(width: 8 * k),
          Text('+${(_aura * eaten).round()}',
              key: const ValueKey('mochi-victory-aura'),
              semanticsLabel: '+${(_aura * eaten).round()} Aura',
              style: number(42)),
        ],
      ]),
    );
  }

  /// One reward on its spot, and its glow flying to Mochi's mouth.
  List<Widget> _orb(double ms, int i, _Orb o, double w, double h, double k,
      double bottom, Offset mochi) {
    final show = _seg(ms, _Timeline.orbsAt + i * _Timeline.orbGap,
        _Timeline.orbsAt + i * _Timeline.orbGap + 360, Curves.easeOutBack);
    if (show <= 0) return const [];
    final step = math.min(88 * k, (w - 24) / orbs.length);
    final x = w / 2 + (i - (orbs.length - 1) / 2) * step;
    final size = 54 * k;
    final eaten = ms >= tl.bite(i) - _Timeline.flight;
    final fly = _seg(ms, tl.bite(i) - _Timeline.flight, tl.bite(i),
        Curves.easeInCubic);
    final start = Offset(x, h - bottom - 84 * k + size / 2);
    final mouth = mochi + Offset(0, 10 * k);
    final at = Offset.lerp(start, mouth, fly)! +
        Offset(math.sin(fly * math.pi) * (i.isEven ? -34 : 34) * k, 0);
    return [
      Positioned(
        left: x - step / 2,
        bottom: bottom,
        width: step,
        height: 84 * k,
        child: Transform.scale(
          scale: show,
          child: Column(children: [
            Opacity(
              // Its spot stays behind, softer once Mochi has eaten it.
              opacity: eaten
                  ? .25 + .75 * _seg(ms, tl.bite(i) + 80, tl.bite(i) + 420)
                  : 1,
              child: _OrbBall(o, size, k),
            ),
            SizedBox(height: 6 * k),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(o.label,
                    maxLines: 1,
                    style: TextStyle(
                        color: _lilac,
                        fontSize: math.max(12, 13 * k),
                        letterSpacing: -.15,
                        fontWeight: FontWeight.w500)),
              ),
            ),
          ]),
        ),
      ),
      if (eaten && fly < 1)
        Positioned(
          left: at.dx - size / 2,
          top: at.dy - size / 2,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Transform.scale(
                  scale: 1 - .72 * fly, child: _OrbBall(o, size, k)),
            ),
          ),
        ),
    ];
  }
}

const _lilac = Color(0xFFCFC6E6);

class _OrbBall extends StatelessWidget {
  final _Orb orb;
  final double size, k;
  const _OrbBall(this.orb, this.size, this.k);
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
                center: const Alignment(-.32, -.52),
                radius: .95,
                stops: const [.06, .3, 1],
                colors: [Colors.white, orb.light, orb.deep]),
            boxShadow: [
              BoxShadow(color: orb.deep.withValues(alpha: .45), blurRadius: 20)
            ]),
        child: Text('+${orb.xp}',
            style: TextStyle(
                color: mochiInk,
                fontSize: 16 * k,
                letterSpacing: -.4,
                fontWeight: FontWeight.w700)),
      );
}

/// Soft sparkles around Mochi, and a ring of them when it levels up.
class _Stars extends CustomPainter {
  final Offset mochi;
  final double reach, show, turn, burst;
  const _Stars(
      {required this.mochi,
      required this.reach,
      required this.show,
      required this.turn,
      required this.burst});

  static const _spots = [
    (-.88, -.6, 13.0), (.9, -.68, 11.0), (-.98, .02, 8.0), //
    (1.0, -.02, 9.0), (-.6, -.76, 7.0), (.52, -.78, 7.0),
  ];

  static void _spark(Canvas canvas, Offset c, double r, Paint paint) {
    final n = r * .16;
    canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy - r)
          ..quadraticBezierTo(c.dx + n, c.dy - n, c.dx + r, c.dy)
          ..quadraticBezierTo(c.dx + n, c.dy + n, c.dx, c.dy + r)
          ..quadraticBezierTo(c.dx - n, c.dy + n, c.dx - r, c.dy)
          ..quadraticBezierTo(c.dx - n, c.dy - n, c.dx, c.dy - r)
          ..close(),
        paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final (i, (x, y, r)) in _spots.indexed) {
      final twinkle = .7 + .3 * math.sin(turn * 2.4 + i * 1.7);
      paint.color = Colors.white.withValues(alpha: show * twinkle * .95);
      _spark(canvas, mochi + Offset(x, y) * reach, r * twinkle, paint);
    }
    if (burst <= 0 || burst >= 1) return;
    final out = Curves.easeOutCubic.transform(burst);
    for (var i = 0; i < 16; i++) {
      final a = i / 16 * math.pi * 2;
      paint.color = (i.isEven ? const Color(0xFFFFE9A6) : Colors.white)
          .withValues(alpha: 1 - burst);
      _spark(
          canvas,
          mochi +
              Offset(math.cos(a), math.sin(a)) *
                  reach *
                  (.5 + out * (i.isEven ? .95 : .7)),
          i.isEven ? 11 : 7,
          paint);
    }
  }

  @override
  bool shouldRepaint(_Stars old) =>
      old.turn != turn ||
      old.show != show ||
      old.burst != burst ||
      old.mochi != mochi;
}

/// "C rank": Mochi in what the new rank earned, ready to put on.
class _RankUp extends StatefulWidget {
  final MochiCelebration celebration;
  final MochiLook look;
  const _RankUp({required this.celebration, required this.look});
  @override
  State<_RankUp> createState() => _RankUpState();
}

class _RankUpState extends State<_RankUp>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600));
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t.isAnimating || _t.isCompleted) return;
    MochiVictoryView.forceMotion || mochiLiveMotion(context)
        ? _t.forward()
        : _t.value = 1;
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  static String _earned(String rank) => switch (rank) {
        'D' => 'your first medal',
        'C' => 'the red cape',
        'B' => 'the gold crown',
        'A' => 'the blue glow',
        'S' => 'angel wings',
        'SS' => 'the rainbow ring',
        _ => 'a new look',
      };

  static String _action(String rank) => switch (rank) {
        'D' => 'Put on the medal',
        'C' => 'Put on the cape',
        'B' => 'Put on the crown',
        'S' => 'Put on the wings',
        _ => 'Wear it now',
      };

  void _close() => unawaited(Navigator.of(context).maybePop());

  Future<void> _wear() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await MochiRepository.shared.equip('rank');
      if (mounted) _close();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Mochi could not change. Find it later in the shop.')));
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.celebration;
    final rank = MochiState.rankFor(c.levelAfter);
    final bonus = MochiState.rankLadder
        .where((r) => r.level > c.levelBefore && r.level <= c.levelAfter)
        .fold(0, (sum, r) => sum + r.aura);
    // Already in the rank look: it simply got better.
    final wearing = widget.look.outfit == 'rank' || widget.look.version != 'v2';
    final enter = CurvedAnimation(
        parent: _t, curve: const Interval(0, .5, curve: Curves.easeOutBack));
    return DecoratedBox(
      key: const ValueKey('mochi-victory-rankup'),
      decoration: const BoxDecoration(
          gradient: RadialGradient(
              center: Alignment(0, -.04),
              radius: 1.05,
              stops: [0, .6, 1],
              colors: [Color(0xFF8E3B4C), Color(0xFF2B1430), Colors.black])),
      child: Stack(fit: StackFit.expand, children: [
        IgnorePointer(
            child: RepaintBoundary(
                child: CustomPaint(
                    painter: MochiConfetti(_t, colours: const [
          Color(0xFFFFE08A),
          Colors.white,
          Color(0xFFFF7F9C),
          Color(0xFFC9CEE4)
        ])))),
        SafeArea(
          minimum: const EdgeInsets.only(bottom: 14),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
            child: Column(children: [
              Semantics(
                header: true,
                child: Text(RankBadge.labelOf(rank),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        height: 1.06,
                        letterSpacing: -2.6,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 8),
              Text('Level ${c.levelAfter}. You earned ${_earned(rank)}.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFFE6D6DE),
                      fontSize: 16,
                      height: 1.35,
                      letterSpacing: -.3,
                      fontWeight: FontWeight.w500)),
              Expanded(
                child: LayoutBuilder(builder: (context, box) {
                  final size =
                      math.min(box.maxWidth * .82, box.maxHeight * .96);
                  return Center(
                    child: ScaleTransition(
                      scale: enter,
                      alignment: const Alignment(0, .8),
                      child: CoachMascot(
                          size: size,
                          flavour: c.state.flavour,
                          outfit: 'rank-$rank',
                          mood: CoachMood.cheer),
                    ),
                  );
                }),
              ),
              if (bonus > 0)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const AuraGem(size: 30),
                  const SizedBox(width: 9),
                  Text('+$bonus',
                      semanticsLabel: '+$bonus Aura',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 34,
                          letterSpacing: -1.6,
                          fontWeight: FontWeight.w700)),
                ]),
              const SizedBox(height: 18),
              MochiWideButton(
                  key: const ValueKey('mochi-rank-wear'),
                  label: wearing
                      ? 'Continue'
                      : _busy
                          ? 'One moment…'
                          : _action(rank),
                  fill: Colors.white,
                  ink: const Color(0xFF111111),
                  onTap: wearing ? _close : _wear),
              if (!wearing)
                TextButton(
                    key: const ValueKey('mochi-rank-later'),
                    onPressed: _busy ? null : _close,
                    style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: Colors.white),
                    child: const Text('Not now',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      ]),
    );
  }
}
