import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/ds_motion.dart';
import '../onboarding/components/coach_mascot.dart';
import 'mochi_confetti.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';
import 'mochi_outfit.dart';
import 'mochi_shop.dart';
import 'mochi_visuals.dart';

/// "Shark hoodie is yours": Mochi shows off an outfit or a transformation that
/// was just bought.
class MochiNewOutfitView extends StatefulWidget {
  final MochiShopItem item;
  final MochiFlavour flavour;
  final String rank;

  /// Aura left after buying it.
  final int aura;
  const MochiNewOutfitView(
      {super.key,
      required this.item,
      required this.flavour,
      required this.aura,
      this.rank = 'E'});

  /// True when the user wants to wear it now.
  static Future<bool> show(BuildContext context,
          {required MochiShopItem item,
          required MochiFlavour flavour,
          required String rank,
          required int aura}) async =>
      await Navigator.of(context, rootNavigator: true).push(
          PageRouteBuilder<bool>(
              transitionDuration: const Duration(milliseconds: 220),
              reverseTransitionDuration: const Duration(milliseconds: 220),
              pageBuilder: (_, __, ___) =>
                  MochiNewOutfitView(
                      item: item, flavour: flavour, rank: rank, aura: aura),
              transitionsBuilder: (_, a, __, child) =>
                  FadeTransition(opacity: a, child: child))) ??
      false;

  @override
  State<MochiNewOutfitView> createState() => _MochiNewOutfitViewState();
}

class _MochiNewOutfitViewState extends State<MochiNewOutfitView>
    with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_t.isAnimating || _t.isCompleted) return;
    DSMotion.reduced(context) ? _t.value = 1 : _t.forward();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final enter = CurvedAnimation(
        parent: _t, curve: const Interval(0, .5, curve: Curves.easeOutBack));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: item.night
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: item.colour,
        body: Stack(fit: StackFit.expand, children: [
          // The scene starts below the words.
          ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [.24, .4],
                  colors: [Color(0x00FFFFFF), Colors.white]).createShader(r),
              child: MochiSceneView(outfit: item.id, tall: true)),
          IgnorePointer(
              child: RepaintBoundary(
                  child: CustomPaint(painter: MochiConfetti(_t)))),
          SafeArea(
            minimum: const EdgeInsets.only(bottom: 14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                Expanded(
                  child: LayoutBuilder(builder: (context, box) {
                    final size =
                        math.min(box.maxWidth + 16, box.maxHeight * .62);
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(children: [
                                Semantics(
                                  header: true,
                                  child: Text('${item.name} is yours',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: item.ink,
                                          fontSize: 36,
                                          height: 1.06,
                                          letterSpacing: -1.7,
                                          fontWeight: FontWeight.w700)),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                    item.form
                                        ? 'Finish a workout to see it.\n${widget.aura} Aura left'
                                        : '${widget.aura} Aura left',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        height: 1.4,
                                        color: item.ink.withValues(alpha: .8),
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500)),
                              ]),
                              ScaleTransition(
                                alignment: const Alignment(0, .8),
                                scale: enter,
                                child: SizedBox(
                                  height: size * .9,
                                  child: OverflowBox(
                                    maxWidth: size,
                                    maxHeight: size,
                                    child: MochiFullBody(
                                        look: MochiLook('', item.id, const {},
                                            rank: widget.rank),
                                        flavour: widget.flavour,
                                        mood: CoachMood.cheer,
                                        size: size),
                                  ),
                                ),
                              ),
                            ]),
                      ),
                    );
                  }),
                ),
                MochiWideButton(
                    key: const ValueKey('mochi-new-outfit-wear'),
                    label: item.form ? 'Use it' : 'Wear it now',
                    fill: item.ink,
                    ink: item.night ? mochiInk : Colors.white,
                    onTap: () => Navigator.pop(context, true)),
                const SizedBox(height: 4),
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: item.ink),
                    child: const Text('Keep shopping',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600))),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
