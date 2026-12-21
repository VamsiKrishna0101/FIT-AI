import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../onboarding/components/coach_mascot.dart';
import 'mochi_repository.dart';
import 'mochi_outfit.dart';
import 'mochi_visuals.dart';

/// What the finished workout did, shown under the XP number. Optional: XP
/// that arrives on Today has no workout attached.
class VictoryStats {
  final int minutes, sets;
  final double volumeKg;
  const VictoryStats(
      {required this.minutes, required this.sets, required this.volumeKg});
}

/// VICTORY: the workout-complete cutscene (approved prototype
/// artifacts/mochi-design/victory-v1.html).
///
/// 1 Impact: flash, VICTORY slams in, Mochi drops and lands with a shockwave.
/// 2 Hero number: XP counts up while particles stream into Mochi.
/// 3 Loot: a chrome card per reward drops in.
/// 4 Rank bar: charges up; a level-up bursts the white aura, a rank-up
///   reveals the new rank's gem.
/// 5 Victory: Mochi cheers, Continue appears.
///
/// One controller drives everything, so every frame is a pure function of
/// time: tap skips to the end, and reduced motion shows the end at once.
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
          opaque: false,
          barrierDismissible: false,
          transitionDuration: const Duration(milliseconds: 200),
          reverseTransitionDuration: const Duration(milliseconds: 220),
          pageBuilder: (_, __, ___) =>
              MochiVictoryView(celebration: c, stats: stats),
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child)));

  @override
  State<MochiVictoryView> createState() => _MochiVictoryViewState();
}

/// When each beat happens, in milliseconds. Depends on how many cards there
/// are and whether a level or rank is crossed.
class _Timeline {
  static const flashAt = 250, dropEnd = 610, xpIn = 1170, countAt = 1470;
  static const countEnd = 2110, lootAt = 2330, cardGap = 260;
  final int cards;
  final bool level, rank;
  _Timeline(this.cards, this.level, this.rank);

  int get barIn => lootAt + cards * cardGap + 260;
  int get chargeAt => barIn + 320;
  int get chargeMs => level ? 1000 : 850;
  int get burstAt => chargeAt + chargeMs;
  int get rankAt => burstAt + 1100;
  int get rankEnd => rankAt + 2300;
  int get victoryAt =>
      rank ? rankEnd : (level ? burstAt + 1300 : burstAt + 150);
  int get total => victoryAt + 700;
}

class _Loot {
  final IconData icon;
  final String label;
  final int xp;
  final bool rare;
  const _Loot(this.icon, this.label, this.xp, {this.rare = false});
}

class _MochiVictoryViewState extends State<MochiVictoryView>
    with SingleTickerProviderStateMixin {
  late final MochiCelebration c = widget.celebration;
  late final List<_Loot> loot = _lootOf(c.rewards);
  late final tl = _Timeline(loot.length, c.levelledUp, c.rankedUp);
  late final _t = AnimationController(
      vsync: this, duration: Duration(milliseconds: tl.total));
  final _fired = <int>{};

  static List<_Loot> _lootOf(List<MochiReward> rewards) {
    final out = <_Loot>[];
    for (final r in rewards) {
      out.add(switch (r.quest) {
        'WORKOUT' => _Loot(Icons.fitness_center_rounded, 'Workout', r.xp),
        'EXERCISES' =>
          _Loot(Icons.bolt_rounded, '${(r.xp / 5).round()} exercises', r.xp),
        'PR' => _Loot(Icons.emoji_events_rounded, 'New PR', r.xp, rare: true),
        'PHOTO' => _Loot(Icons.photo_camera_rounded, 'Photo', r.xp),
        'CHECK_IN' => _Loot(Icons.favorite_rounded, 'Check-in', r.xp),
        _ => _Loot(Icons.star_rounded, r.label, r.xp),
      });
    }
    // The rare ones last, so the row ends on a high.
    out.sort((a, b) => (a.rare ? 1 : 0) - (b.rare ? 1 : 0));
    return out.take(4).toList();
  }

  @override
  void initState() {
    super.initState();
    _t.addListener(_haptics);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MochiVictoryView.forceMotion && !mochiLiveMotion(context)) {
      _fired.addAll(List.generate(64, (i) => i));
      _t.value = 1;
    } else if (!_t.isAnimating && _t.value == 0) {
      _t.forward();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  double get _ms => _t.value * tl.total;

  void _once(int id, double at, void Function() buzz) {
    if (_ms >= at && _fired.add(id)) buzz();
  }

  void _haptics() {
    _once(0, _Timeline.dropEnd.toDouble(), HapticFeedback.heavyImpact);
    for (var i = 0; i < 8; i++) {
      _once(1 + i, _Timeline.countAt + i * 80.0, HapticFeedback.selectionClick);
    }
    for (var i = 0; i < loot.length; i++) {
      _once(
          10 + i,
          _Timeline.lootAt + i * _Timeline.cardGap + 230.0,
          loot[i].rare
              ? HapticFeedback.heavyImpact
              : HapticFeedback.lightImpact);
    }
    if (c.levelledUp) {
      _once(20, tl.burstAt.toDouble(), HapticFeedback.heavyImpact);
    }
    if (c.rankedUp) {
      _once(21, tl.rankAt.toDouble(), HapticFeedback.heavyImpact);
      _once(22, tl.rankAt + 180.0, HapticFeedback.heavyImpact);
    }
    _once(23, tl.victoryAt.toDouble(), HapticFeedback.mediumImpact);
  }

  /// 0→1 between two moments, eased.
  double _seg(double ms, num from, num to,
          [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

  void _skip() {
    if (_t.value >= 1) return;
    _fired.addAll(List.generate(64, (i) => i));
    _t.value = 1;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: LayoutBuilder(builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          final pad = MediaQuery.paddingOf(context);
          final k = math.min(1.0, math.min(w / 390, h / 844));
          final mochiY = h * .335;
          return AnimatedBuilder(
            animation: _t,
            builder: (context, _) => _frame(context, _ms, w, h, k, mochiY, pad),
          );
        }),
      ),
    );
  }

  Widget _frame(BuildContext context, double ms, double w, double h, double k,
      double mochiY, EdgeInsets pad) {
    final fadeIn = _seg(ms, 0, 250);
    final look = c.state.look;
    final workout = widget.stats != null || c.rewards.any((r) => r.quest == 'WORKOUT');
    final xpAfter = c.xpAfter;

    // ---- Mochi: drop, squash-land, idle bob ----
    final dropK =
        _seg(ms, _Timeline.flashAt, _Timeline.dropEnd, Curves.easeInCubic);
    final land = ((ms - _Timeline.dropEnd) / 620).clamp(0.0, 1.0);
    var sx = 1.0, sy = 1.0, lift = 0.0;
    if (ms < _Timeline.dropEnd) {
      sx = .9;
      sy = 1.15;
      lift = -(1 - dropK) * (mochiY + 200);
    } else if (land < 1) {
      // Squash → hop → settle.
      if (land < .4) {
        final p = land / .4;
        sx = _lerp(1.32, .9, p);
        sy = _lerp(.66, 1.12, p);
        lift = -46 * math.sin(p * math.pi / 2);
      } else if (land < .75) {
        final p = (land - .4) / .35;
        sx = _lerp(.9, 1.08, p);
        sy = _lerp(1.12, .93, p);
        lift = -46 * math.cos(p * math.pi / 2);
      } else {
        final p = (land - .75) / .25;
        sx = _lerp(1.08, 1, p);
        sy = _lerp(.93, 1, p);
      }
    } else {
      lift = -7 *
          math.sin((ms - _Timeline.dropEnd - 620) / 1300 * math.pi * 2).abs();
    }
    final victory = ms >= tl.victoryAt;
    final charging =
        ms >= tl.chargeAt && ms < tl.burstAt + (c.levelledUp ? 1300 : 0);

    // ---- screen shake ----
    double shake = 0;
    void addShake(num at, num len, double px) {
      if (ms >= at && ms < at + len) {
        shake += math.sin(ms / 17) * px * (1 - (ms - at) / len);
      }
    }

    addShake(_Timeline.dropEnd, 460, 11);
    if (c.levelledUp) addShake(tl.burstAt, 600, 14);
    if (c.rankedUp) addShake(tl.rankAt, 900, 18);

    // ---- flash ----
    var flash = 0.0;
    if (ms >= _Timeline.flashAt && ms < _Timeline.flashAt + 420) {
      final p = (ms - _Timeline.flashAt) / 420;
      flash =
          math.max(flash, p < .15 ? p / .15 * .9 : .9 * (1 - (p - .15) / .85));
    }
    if (c.levelledUp && ms >= tl.burstAt) {
      flash = math.max(flash, 1 - _seg(ms, tl.burstAt, tl.burstAt + 520));
    }
    if (c.rankedUp && ms >= tl.rankAt - 250) {
      final p = (ms - (tl.rankAt - 250)) / 900;
      if (p < 1) {
        flash = math.max(
            flash,
            p < .2
                ? p / .2
                : p < .32
                    ? 1
                    : 1 - (p - .32) / .68);
      }
    }

    // ---- level-up aura ----
    final auraOn =
        c.levelledUp ? ms >= tl.chargeAt && ms < tl.victoryAt + 600 : false;
    var aura = 0.0;
    if (c.levelledUp) {
      aura = ms < tl.burstAt
          ? .35 * _seg(ms, tl.chargeAt, tl.burstAt)
          : 1 - _seg(ms, tl.victoryAt - 200, tl.victoryAt + 400);
    } else if (ms >= tl.chargeAt) {
      aura = .35 *
          _seg(ms, tl.chargeAt, tl.burstAt) *
          (1 - _seg(ms, tl.burstAt, tl.burstAt + 500));
    }
    final auraScale = c.levelledUp && ms >= tl.burstAt
        ? .6 + .4 * _seg(ms, tl.burstAt, tl.burstAt + 500, Curves.easeOutBack)
        : 1.0;

    // ---- the rank-up gem reveal hides everything else for a moment ----
    final rankOn = c.rankedUp && ms >= tl.rankAt && ms < tl.rankEnd;
    final rankFade = c.rankedUp
        ? _seg(ms, tl.rankAt, tl.rankAt + 200) *
            (1 - _seg(ms, tl.rankEnd - 300, tl.rankEnd))
        : 0.0;
    final dim = 1 - .88 * rankFade;

    // ---- bar numbers ----
    final before = MochiState.levelOf(c.xpBefore);
    final chargeK =
        _seg(ms, tl.chargeAt, tl.burstAt, const Cubic(.2, .6, .35, 1));
    int lv;
    double into, need;
    if (!c.levelledUp) {
      lv = before.$1;
      need = MochiState.xpForLevel(lv).toDouble();
      into = before.$2 + (xpAfter - c.xpBefore) * chargeK;
    } else if (ms < tl.burstAt) {
      lv = before.$1;
      need = MochiState.xpForLevel(lv).toDouble();
      into = before.$2 + (need - before.$2) * chargeK;
    } else {
      final after = MochiState.levelOf(xpAfter);
      lv = after.$1;
      need = MochiState.xpForLevel(lv).toDouble();
      into = after.$2 * _seg(ms, tl.burstAt + 600, tl.burstAt + 1100);
    }
    final rankShown = c.rankedUp && ms >= tl.rankEnd - 300
        ? MochiState.rankFor(c.levelAfter)
        : MochiState.rankFor(c.levelBefore);

    final xpShown = (c.gained *
            _seg(ms, _Timeline.countAt, _Timeline.countEnd, Curves.linear))
        .round();
    final xpPunch = 1 +
        .18 *
            math.sin(_seg(ms, _Timeline.countEnd, _Timeline.countEnd + 260) *
                math.pi);

    return Transform.translate(
      offset: Offset(shake, shake * .4),
      child: Stack(clipBehavior: Clip.none, children: [
        // Backdrop.
        Positioned.fill(
          child: Opacity(
            opacity: fadeIn,
            child: DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(
                        center: Alignment(0, mochiY / h * 2 - 1),
                        radius: 1.2,
                        colors: const [
                  Color(0xFF1A1A1D),
                  Color(0xFF070708),
                  Colors.black
                ],
                        stops: const [
                  0,
                  .55,
                  1
                ]))),
          ),
        ),
        // Light rays turning slowly behind Mochi.
        Positioned.fill(
          child: Opacity(
            opacity: _seg(ms, _Timeline.dropEnd, _Timeline.dropEnd + 900) * dim,
            child: CustomPaint(
                painter: _RaysPainter(
                    center: Offset(w / 2, mochiY), turn: ms / 60000)),
          ),
        ),
        // Kicker + VICTORY.
        Positioned(
          left: 0,
          right: 0,
          top: pad.top + 22 * k,
          child: Opacity(
            opacity:
                _seg(ms, _Timeline.flashAt + 200, _Timeline.flashAt + 600) *
                    dim,
            child: Text('Workout complete',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: const Color(0xFF8D8D93),
                    fontSize: 15 * k,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -.2)),
          ),
        ),
        Positioned(
          left: -40,
          right: -40,
          top: pad.top + 40 * k,
          child: _victoryWord(ms, k, dim),
        ),
        // Aura + Mochi.
        Positioned(
          left: 0,
          right: 0,
          top: mochiY - 230 * k,
          height: 400 * k,
          child: Opacity(
            opacity: dim,
            child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  // Shockwave ring.
                  if (ms >= _Timeline.dropEnd && ms < _Timeline.dropEnd + 650)
                    Positioned(
                      top: 230 * k + 70 * k,
                      child: Builder(builder: (_) {
                        final p = _seg(
                            ms, _Timeline.dropEnd, _Timeline.dropEnd + 650);
                        return Opacity(
                          opacity: .9 * (1 - p),
                          child: Container(
                            width: 120 * k * (.4 + 3.8 * p),
                            height: 120 * k * (.15 + 1.15 * p),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 3)),
                          ),
                        );
                      }),
                    ),
                  if (!(workout && look != null) && aura > 0 && (auraOn || !c.levelledUp))
                    Positioned(
                      top: 0,
                      child: Opacity(
                        opacity: aura.clamp(0, 1),
                        child: Transform.scale(
                          scale: auraScale,
                          child: CustomPaint(
                              size: Size(420 * k, 420 * k),
                              painter: _AuraPainter(frame: (ms / 70).floor())),
                        ),
                      ),
                    ),
                  if (look != null)
                    Positioned(
                      top: (workout ? 46 : 99) * k,
                      child: Opacity(
                        opacity: ms < _Timeline.flashAt ? 0 : 1,
                        child: MochiOutfit(
                          path: look.path(c.state.flavour.name, workout: workout),
                          size: (workout ? 368 : 262) * k,
                          fallback: const CoachMascot(size: 180, mood: CoachMood.cheer),
                        ),
                      ),
                    )
                  else Positioned(
                    top: 230 * k - 95 * k,
                    child: Opacity(
                      opacity: ms < _Timeline.flashAt ? 0 : 1,
                      child: Transform.translate(
                        offset: Offset(0, lift),
                        child: Transform(
                          alignment: Alignment.bottomCenter,
                          transform: Matrix4.diagonal3Values(sx, sy, 1),
                          child: CoachMascot(
                              size: 200 * k,
                              mood:
                                  victory || (c.levelledUp && ms >= tl.burstAt)
                                      ? CoachMood.cheer
                                      : charging
                                          ? CoachMood.listening
                                          : CoachMood.listening),
                        ),
                      ),
                    ),
                  ),
                ]),
          ),
        ),
        // Particles.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
                painter: _FxPainter(
                    ms: ms,
                    tl: tl,
                    mochi: Offset(w / 2, mochiY),
                    barY: h - pad.bottom - 130 * k,
                    barX0: 26 * k + 60 * k,
                    barX1: w - 26 * k,
                    barK: (into / need).clamp(0, 1),
                    rankGlow:
                        RankBadge.styleOf(MochiState.rankFor(c.levelAfter))
                            .glow,
                    k: k)),
          ),
        ),
        // LEVEL UP.
        if (c.levelledUp && ms >= tl.burstAt && ms < tl.rankAt)
          Positioned(
            left: 0,
            right: 0,
            top: pad.top + 78 * k,
            child: Builder(builder: (_) {
              final p =
                  _seg(ms, tl.burstAt, tl.burstAt + 520, Curves.easeOutBack);
              final out = 1 - _seg(ms, tl.victoryAt - 300, tl.victoryAt);
              return Opacity(
                opacity: (p.clamp(0, 1) *
                        (c.rankedUp
                            ? 1 - _seg(ms, tl.rankAt - 250, tl.rankAt)
                            : out))
                    .clamp(0, 1),
                child: Transform.scale(
                  scale: 2.2 - 1.2 * p,
                  child: Column(children: [
                    Text('Level up',
                        key: const ValueKey('mochi-victory-levelup'),
                        style: _hero(58 * k, glow: true)),
                    const SizedBox(height: 6),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(
                          'Level ${c.levelAfter} · +${MochiState.auraPerLevel * (c.levelAfter - c.levelBefore)} ',
                          style: TextStyle(
                              color: const Color(0xFFD8D8DC),
                              fontSize: 17 * k,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -.3)),
                      AuraCrystal(size: 15 * k, color: Colors.white),
                    ]),
                  ]),
                ),
              );
            }),
          ),
        // XP number + stats.
        Positioned(
          left: 0,
          right: 0,
          top: h * .49,
          child: Opacity(
            opacity: _seg(ms, _Timeline.xpIn, _Timeline.xpIn + 300) *
                dim *
                (c.levelledUp && ms >= tl.burstAt && ms < tl.victoryAt
                    ? .18
                    : 1),
            child: Transform.scale(
              scale: (.4 +
                      .6 *
                          _seg(ms, _Timeline.xpIn, _Timeline.xpIn + 300,
                              Curves.easeOutBack)) *
                  xpPunch,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('+$xpShown',
                      key: const ValueKey('mochi-victory-xp'),
                      style: _hero(84 * k, glow: true)),
                  const SizedBox(width: 6),
                  Text('XP',
                      style: _hero(30 * k, color: const Color(0xFFD8D8DC))),
                ],
              ),
            ),
          ),
        ),
        if (widget.stats != null)
          Positioned(
            left: 0,
            right: 0,
            top: h * .49 + 100 * k,
            child: Opacity(
              opacity: _seg(ms, _Timeline.countEnd, _Timeline.countEnd + 360) *
                  dim *
                  (c.levelledUp && ms >= tl.burstAt && ms < tl.victoryAt
                      ? 0
                      : 1),
              child: _statsRow(widget.stats!, k),
            ),
          ),
        // Loot cards.
        Positioned(
          left: 20 * k,
          right: 20 * k,
          top: h * .49 + (widget.stats != null ? 132 : 110) * k,
          child: Opacity(opacity: dim, child: _lootRow(ms, w - 40 * k, k)),
        ),
        // Rank bar.
        Positioned(
          left: 26 * k,
          right: 26 * k,
          bottom: pad.bottom + 100 * k,
          child: Opacity(
            opacity: _seg(ms, tl.barIn, tl.barIn + 320) * dim,
            child: Transform.translate(
              offset: Offset(0, 14 * (1 - _seg(ms, tl.barIn, tl.barIn + 320))),
              child: _rankBar(ms, lv, into, need, rankShown, k),
            ),
          ),
        ),
        // Rank-up gem reveal.
        if (rankOn)
          Positioned.fill(
            child: Opacity(
              opacity: rankFade,
              child: _rankReveal(ms, k),
            ),
          ),
        // Continue.
        Positioned(
          left: 22,
          right: 22,
          bottom: pad.bottom + 24,
          child: Builder(builder: (_) {
            final done = _seg(ms, tl.victoryAt, tl.victoryAt + 420);
            return IgnorePointer(
              ignoring: done < 1,
              child: Opacity(
                opacity: done,
                child: Transform.translate(
                  offset: Offset(0, 24 * (1 - done)),
                  child: SizedBox(
                    height: 56,
                    width: double.infinity,
                    child: FilledButton(
                      key: const ValueKey('mochi-victory-continue'),
                      style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                          textStyle: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.3)),
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Continue'),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        // Skip hint.
        if (ms < tl.victoryAt)
          Positioned(
            left: 0,
            right: 0,
            bottom: pad.bottom + 40,
            child: Opacity(
              opacity: _seg(ms, 900, 1300) * .9,
              child: const Text('Tap to skip',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Color(0xFF6A6A70),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -.1)),
            ),
          ),
        // White flash on top.
        if (flash > 0)
          Positioned.fill(
              child: IgnorePointer(
                  child: ColoredBox(
                      color:
                          Colors.white.withValues(alpha: flash.clamp(0, 1))))),
      ]),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  TextStyle _hero(double size,
          {bool glow = false, Color color = Colors.white}) =>
      TextStyle(
          color: color,
          fontSize: size,
          height: 1,
          fontWeight: FontWeight.w700,
          letterSpacing: -size * .025,
          shadows: glow
              ? const [
                  Shadow(color: Color(0x88FFFFFF), blurRadius: 24),
                ]
              : null);

  Widget _victoryWord(double ms, double k, double dim) {
    final p = _seg(ms, _Timeline.flashAt, _Timeline.flashAt + 420);
    final filled = ms >= _Timeline.flashAt + 520;
    final ghost = filled
        ? 1 - .87 * _seg(ms, _Timeline.flashAt + 520, _Timeline.flashAt + 1020)
        : 1.0;
    final size = 76 * k;
    final style = TextStyle(
        fontSize: size,
        height: 1,
        fontWeight: FontWeight.w700,
        letterSpacing: _lerp(14, -size * .025, p));
    return Opacity(
      opacity: (p *
              ghost *
              dim *
              (c.levelledUp && ms >= tl.burstAt - 100 && ms < tl.victoryAt
                  ? 0
                  : 1))
          .clamp(0, 1),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..scaleByDouble(_lerp(2.4, 1, p), _lerp(2.4, 1, p), 1, 1),
        child: Text('Victory',
            textAlign: TextAlign.center,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.visible,
            style: filled
                ? style.copyWith(color: Colors.white)
                : style.copyWith(
                    foreground: Paint()
                      ..style = PaintingStyle.stroke
                      ..strokeWidth = 2
                      ..color = Colors.white)),
      ),
    );
  }

  Widget _statsRow(VictoryStats s, double k) {
    final kg = NumberFormat.decimalPattern().format(s.volumeKg.round());
    Widget item(IconData icon, String text) =>
        Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14 * k, color: const Color(0xFF9A9AA0)),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 14 * k,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -.2)),
        ]);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      if (s.minutes > 0) item(Icons.timer_outlined, '${s.minutes} min'),
      if (s.minutes > 0) SizedBox(width: 18 * k),
      if (s.volumeKg > 0) item(Icons.fitness_center_rounded, '$kg kg'),
      if (s.volumeKg > 0) SizedBox(width: 18 * k),
      item(Icons.check_rounded, '${s.sets} sets'),
    ]);
  }

  Widget _lootRow(double ms, double width, double k) {
    if (loot.isEmpty) return const SizedBox.shrink();
    const gap = 10.0;
    final cw =
        math.min(104 * k, (width - gap * (loot.length - 1)) / loot.length);
    final tilts = loot.length == 1
        ? [0.0]
        : List.generate(loot.length,
            (i) => (-7 + 14 * i / (loot.length - 1)) * math.pi / 180);
    return SizedBox(
      height: 112 * k,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < loot.length; i++) ...[
          if (i > 0) const SizedBox(width: gap),
          Builder(builder: (_) {
            final at = _Timeline.lootAt + i * _Timeline.cardGap;
            final p = ((ms - at) / 340).clamp(0.0, 1.0);
            if (p <= 0) return SizedBox(width: cw);
            final drop = Curves.easeOutCubic.transform((p / .7).clamp(0, 1));
            final pop = p < .7
                ? 1.25 - .25 * drop
                : 1 + .04 * math.sin((p - .7) / .3 * math.pi);
            final shine = ((ms - at - 230) / 1100).clamp(0.0, 1.0);
            return Opacity(
              opacity: drop,
              child: Transform.translate(
                offset: Offset(0, -90 * (1 - drop)),
                child: Transform.rotate(
                  angle: tilts[i] * (3 - 2 * drop),
                  child: Transform.scale(
                      scale: pop,
                      child: _LootCard(
                          loot: loot[i], width: cw, k: k, shine: shine)),
                ),
              ),
            );
          }),
        ],
      ]),
    );
  }

  Widget _rankBar(
      double ms, int lv, double into, double need, String rank, double k) {
    final p = (into / need).clamp(0.0, 1.0);
    final tipOn = ms >= tl.chargeAt && ms < tl.victoryAt + 400;
    return Row(children: [
      RankBadge(rank: rank, size: 48 * k),
      SizedBox(width: 12 * k),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('LV $lv',
                key: const ValueKey('mochi-victory-level'),
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 14 * k,
                    fontWeight: FontWeight.w600)),
            Text('  ·  ${RankBadge.labelOf(rank)}',
                style: TextStyle(
                    color: const Color(0xFF9A9AA0),
                    fontSize: 13 * k,
                    fontWeight: FontWeight.w500)),
            const Spacer(),
            Text('${into.round()} / ${need.round()}',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 13 * k,
                    fontWeight: FontWeight.w500)),
          ]),
          SizedBox(height: 7 * k),
          LayoutBuilder(builder: (context, box) {
            return SizedBox(
              height: 14 * k,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned.fill(
                  child: DecoratedBox(
                      decoration: BoxDecoration(
                          color: const Color(0xFF1C1C1F),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: const Color(0xFF2C2C30)))),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: box.maxWidth * p,
                  child: const DecoratedBox(
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(99)),
                          gradient: LinearGradient(
                              colors: [Color(0xFF9A9AA0), Colors.white]))),
                ),
                if (tipOn)
                  Positioned(
                    left: box.maxWidth * p - 13 * k,
                    top: 7 * k - 13 * k,
                    child: Container(
                      width: 26 * k,
                      height: 26 * k,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            Colors.white,
                            Color(0x88FFFFFF),
                            Color(0x00FFFFFF)
                          ], stops: [
                            0,
                            .35,
                            1
                          ])),
                    ),
                  ),
              ]),
            );
          }),
        ]),
      ),
    ]);
  }

  Widget _rankReveal(double ms, double k) {
    final rank = MochiState.rankFor(c.levelAfter);
    final from = MochiState.rankFor(c.levelBefore);
    final style = RankBadge.styleOf(rank);
    final p = _seg(ms, tl.rankAt, tl.rankAt + 700, Curves.easeOutBack);
    final spin =
        _seg(ms, tl.rankAt + 700, tl.rankAt + 2300, Curves.easeInOutCubic);
    final bonus = MochiState.rankLadder.firstWhere((r) => r.name == rank).aura;
    return Container(
      color: Colors.black.withValues(alpha: .55),
      alignment: Alignment.center,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Stack(alignment: Alignment.center, children: [
          Container(
            width: 300 * k,
            height: 300 * k,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  style.glow.withValues(alpha: .55),
                  style.glow.withValues(alpha: 0)
                ])),
          ),
          Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateY(spin * math.pi * 2)
              ..rotateZ((1 - p) * -.7)
              ..scaleByDouble(
                  3 - 2 * p.clamp(0, 1.2), 3 - 2 * p.clamp(0, 1.2), 1, 1),
            child: Opacity(
                opacity: _seg(ms, tl.rankAt, tl.rankAt + 300),
                child: RankBadge(rank: rank, size: 170 * k)),
          ),
        ]),
        SizedBox(height: 8 * k),
        Text('Rank up',
            key: const ValueKey('mochi-victory-rankup'),
            style: _hero(46 * k, glow: true)),
        SizedBox(height: 10 * k),
        Row(mainAxisSize: MainAxisSize.min, children: [
          Text(
              '$from → $rank rank · +$bonus ',
              style: TextStyle(
                  color: const Color(0xFFD8D8DC),
                  fontSize: 17 * k,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -.3)),
          AuraCrystal(size: 14 * k, color: Colors.white),
        ]),
      ]),
    );
  }
}

class _LootCard extends StatelessWidget {
  final _Loot loot;
  final double width, k, shine;
  const _LootCard(
      {required this.loot,
      required this.width,
      required this.k,
      required this.shine});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 112 * k,
        padding: EdgeInsets.fromLTRB(10 * k, 12 * k, 10 * k, 10 * k),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18 * k),
          gradient: const LinearGradient(
              begin: Alignment(-.6, -1),
              end: Alignment(.6, 1),
              colors: [
                Color(0xFF3A3A3E),
                Color(0xFF18181A),
                Color(0xFF0E0E10),
                Color(0xFF2A2A2D)
              ],
              stops: [
                0,
                .45,
                .6,
                1
              ]),
          border: Border.all(
              color: loot.rare
                  ? const Color(0xAAFFFFFF)
                  : const Color(0x2AFFFFFF)),
          boxShadow: [
            if (loot.rare)
              const BoxShadow(color: Color(0x40FFFFFF), blurRadius: 24),
            const BoxShadow(
                color: Color(0xCC000000),
                blurRadius: 30,
                offset: Offset(0, 14)),
          ],
        ),
        child: Stack(clipBehavior: Clip.hardEdge, children: [
          if (shine > 0 && shine < 1)
            Positioned.fill(
              child: FractionalTranslation(
                translation: Offset(-1.2 + 2.4 * shine, 0),
                child: const DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                  Color(0x00FFFFFF),
                  Color(0x30FFFFFF),
                  Color(0x00FFFFFF)
                ]))),
              ),
            ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(loot.icon, color: Colors.white, size: 20 * k),
            const Spacer(),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(loot.label,
                  maxLines: 1,
                  style: TextStyle(
                      color: const Color(0xFFA9A9AE),
                      fontSize: 12.5 * k,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -.1)),
            ),
            SizedBox(height: 2 * k),
            Text('+${loot.xp}',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 24 * k,
                    height: 1.05,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.5)),
          ]),
        ]),
      );
}

/// Soft light rays turning behind Mochi.
class _RaysPainter extends CustomPainter {
  final Offset center;
  final double turn;
  _RaysPainter({required this.center, required this.turn});
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.longestSide;
    final shader = const RadialGradient(
            colors: [Color(0x14FFFFFF), Color(0x0AFFFFFF), Color(0x00FFFFFF)],
            stops: [0, .3, .6])
        .createShader(Rect.fromCircle(center: center, radius: r));
    final paint = Paint()..shader = shader;
    const n = 24;
    for (var i = 0; i < n; i++) {
      final a0 = (i / n + turn) * math.pi * 2;
      final a1 = a0 + math.pi * 2 / n * .3;
      canvas.drawPath(
          Path()
            ..moveTo(center.dx, center.dy)
            ..lineTo(center.dx + math.cos(a0) * r, center.dy + math.sin(a0) * r)
            ..lineTo(center.dx + math.cos(a1) * r, center.dy + math.sin(a1) * r)
            ..close(),
          paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RaysPainter old) => old.turn != turn;
}

/// Every particle is a pure function of time: dust and stars at the landing,
/// light streaming into Mochi during the count, sparks at the bar tip, and
/// bursts for a level-up (white) and a rank-up (in the new rank's colour).
class _FxPainter extends CustomPainter {
  final double ms, barY, barX0, barX1, barK, k;
  final _Timeline tl;
  final Offset mochi;
  final Color rankGlow;
  _FxPainter(
      {required this.ms,
      required this.tl,
      required this.mochi,
      required this.barY,
      required this.barX0,
      required this.barX1,
      required this.barK,
      required this.rankGlow,
      required this.k});

  final _p = Paint();

  /// Draws a particle born at [at] (ms) that lives [life] ms.
  void _shot(Canvas canvas, double at, double life, Offset from, Offset v,
      {double gravity = 0,
      double size = 2.5,
      Color color = Colors.white,
      bool star = false}) {
    final t = (ms - at) / 1000;
    if (t < 0 || t * 1000 > life) return;
    const drag = 2.2;
    final travel = (1 - math.exp(-drag * t)) / drag;
    final pos = from + v * travel + Offset(0, .5 * gravity * t * t);
    final fade = (1 - t * 1000 / life).clamp(0.0, 1.0);
    _p.color = color.withValues(alpha: math.min(1, fade * 1.6));
    if (star) {
      canvas.drawPath(_star4(pos, size * (.6 + fade * .6)), _p);
    } else {
      canvas.drawCircle(pos, size * (.4 + fade * .6), _p);
    }
  }

  Path _star4(Offset c, double s) => Path()
    ..moveTo(c.dx, c.dy - s)
    ..lineTo(c.dx + s * .22, c.dy - s * .22)
    ..lineTo(c.dx + s, c.dy)
    ..lineTo(c.dx + s * .22, c.dy + s * .22)
    ..lineTo(c.dx, c.dy + s)
    ..lineTo(c.dx - s * .22, c.dy + s * .22)
    ..lineTo(c.dx - s, c.dy)
    ..lineTo(c.dx - s * .22, c.dy - s * .22)
    ..close();

  void _burst(Canvas canvas, int seed, double at, Offset o, int n, double speed,
      double life,
      {Color color = Colors.white, bool star = false}) {
    final r = math.Random(seed);
    for (var i = 0; i < n; i++) {
      final a = r.nextDouble() * math.pi * 2, v = speed * (.4 + r.nextDouble());
      _shot(canvas, at, life * (.6 + r.nextDouble() * .6), o,
          Offset(math.cos(a), math.sin(a)) * v * k,
          gravity: star ? 0 : 160 * k,
          size:
              (star ? 5 + r.nextDouble() * 5 : 1.5 + r.nextDouble() * 2.5) * k,
          color: color,
          star: star);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Landing dust and stars.
    final land = _Timeline.dropEnd.toDouble();
    final r = math.Random(3);
    final ground = mochi + Offset(0, 100 * k);
    for (var i = 0; i < 26; i++) {
      final side = r.nextBool() ? -1.0 : 1.0;
      _shot(
          canvas,
          land,
          650,
          ground + Offset(side * (30 + r.nextDouble() * 60) * k, 0),
          Offset(side * (120 + r.nextDouble() * 340),
                  -60 - r.nextDouble() * 240) *
              k,
          gravity: 700 * k,
          size: (1.5 + r.nextDouble() * 2.5) * k);
    }
    _burst(canvas, 5, land, mochi, 14, 420, 760, star: true);

    // Light streaming into Mochi while the XP counts.
    final h = math.Random(9);
    for (var i = 0; i < 16; i++) {
      final at = _Timeline.countAt + i * 40.0;
      final t = ((ms - at) / 620).clamp(0.0, 1.0);
      if (ms < at || t >= 1) continue;
      final a = h.nextDouble() * math.pi * 2;
      final from = mochi + Offset(math.cos(a) * 230 * k, math.sin(a) * 300 * k);
      final e = Curves.easeInCubic.transform(t);
      _p.color = Colors.white.withValues(alpha: .9);
      canvas.drawCircle(
          Offset.lerp(from, mochi, e)!, (2 + h.nextDouble() * 1.5) * k, _p);
    }

    // Sparks off the bar tip while it charges.
    if (ms >= tl.chargeAt && ms < tl.burstAt + 200) {
      final s = math.Random(11);
      final tip = Offset(barX0 + (barX1 - barX0) * barK, barY);
      for (var i = 0; i < 18; i++) {
        final at = tl.chargeAt + s.nextDouble() * tl.chargeMs;
        _shot(canvas, at, 400, tip,
            Offset((s.nextDouble() - .5) * 120, -60 - s.nextDouble() * 160) * k,
            gravity: 80 * k, size: 1.6 * k);
      }
    }

    // Level-up: a white blast plus streaks rising past Mochi.
    if (tl.level) {
      final b = tl.burstAt.toDouble();
      _burst(canvas, 13, b, mochi, 60, 900, 900);
      _burst(canvas, 17, b, mochi, 18, 650, 900, star: true);
      final s = math.Random(19);
      for (var i = 0; i < 30; i++) {
        final x = mochi.dx + (s.nextDouble() - .5) * 220 * k;
        final at = b + s.nextDouble() * 500;
        final t = (ms - at) / 700;
        if (t < 0 || t > 1) continue;
        final y = mochi.dy + 120 * k - t * 420 * k;
        _p.color = Colors.white.withValues(alpha: math.sin(t * math.pi));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromLTWH(x - 1.2, y, 2.4, (10 + s.nextDouble() * 22) * k),
                const Radius.circular(2)),
            _p);
      }
    }

    // Rank-up: a burst in the new rank's colour.
    if (tl.rank) {
      final b = tl.rankAt.toDouble();
      final center = Offset(size.width / 2, size.height / 2 - 40 * k);
      _burst(canvas, 23, b, center, 90, 1100, 1300, color: rankGlow);
      _burst(canvas, 29, b, center, 30, 800, 1300, star: true);
    }
  }

  @override
  bool shouldRepaint(covariant _FxPainter old) => old.ms != ms;
}

/// One hand-drawn aura drawing per frame: spiky white flames rising around
/// Mochi. Frames swap every ~70 ms, so it flickers like 2D animation.
class _AuraPainter extends CustomPainter {
  final int frame;
  _AuraPainter({required this.frame});

  Path _flames(int seed, double scale, Size size) {
    final r = math.Random(seed);
    final u = size.width / 420;
    final cx = size.width / 2, cy = size.height * .62;
    const n = 26;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final a = i / n * math.pi * 2 - math.pi / 2;
      final up = math.max(0.0, -math.sin(a)), down = math.max(0.0, math.sin(a));
      final base = 112 * scale * u;
      final outer = base * (1.04 + r.nextDouble() * .2 * (1 - down)) +
          math.pow(up, 1.4) * (80 + r.nextDouble() * 130) * scale * u;
      final inner = base * (.97 + r.nextDouble() * .04);
      final tilt = math.cos(a) * (1 - down) * -26 * scale * u;
      pts.add(Offset(cx + math.cos(a) * outer * .9 + tilt,
          cy + math.sin(a) * outer - (1 - down) * 26 * scale * u));
      final a2 = a + math.pi / n;
      pts.add(Offset(
          cx + math.cos(a2) * inner * .9, cy + math.sin(a2) * inner * .95));
    }
    final p = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (var i = 1; i <= pts.length; i++) {
      final q = pts[(i - 1) % pts.length], o = pts[i % pts.length];
      final m = Offset((o.dx + q.dx) / 2 + (r.nextDouble() - .5) * 10,
          (o.dy + q.dy) / 2 + (r.nextDouble() - .5) * 10);
      p.quadraticBezierTo(m.dx, m.dy, o.dx, o.dy);
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    const seeds = [11, 23, 37, 51, 67, 83];
    const innerSeeds = [5, 9, 13, 17, 29, 31];
    final outer = _flames(seeds[frame % seeds.length], 1, size);
    final inner =
        _flames(innerSeeds[(frame + 2) % innerSeeds.length], .72, size);
    canvas.drawPath(
        outer,
        Paint()
          ..color = const Color(0x66B9BCC4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    canvas.drawPath(outer, Paint()..color = const Color(0x6BD7D9DF));
    canvas.drawPath(
        inner,
        Paint()
          ..color = Colors.white.withValues(alpha: .55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawPath(inner, Paint()..color = Colors.white.withValues(alpha: .5));
  }

  @override
  bool shouldRepaint(covariant _AuraPainter old) => old.frame != frame;
}
