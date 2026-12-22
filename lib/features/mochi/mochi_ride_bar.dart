import 'package:flutter/material.dart';

import '../../core/theme/ds_motion.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';

/// XP toward the next level: a glossy peach bar with a small Mochi riding the
/// end of it.
class MochiRideBar extends StatelessWidget {
  final double progress;
  final MochiFlavour flavour;

  /// Glides to a new value. Off when the caller animates [progress] itself.
  final bool glide;
  const MochiRideBar(
      {super.key,
      required this.progress,
      required this.flavour,
      this.glide = true});

  static const height = 26.0, _rider = 66.0;

  /// Room for the rider's head above the bar.
  static const headroom = 26.0;

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    return Semantics(
      label: 'XP',
      value: '${(p * 100).round()}%',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: headroom),
        child: SizedBox(
          height: height,
          child: glide
              ? TweenAnimationBuilder<double>(
                  tween: Tween(end: p),
                  duration: DSMotion.reduced(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => _bar(v))
              : _bar(p),
        ),
      ),
    );
  }

  Widget _bar(double p) => LayoutBuilder(builder: (context, box) {
        final fill = (box.maxWidth * p).clamp(height, box.maxWidth);
        final radius = BorderRadius.circular(height / 2);
        return Stack(clipBehavior: Clip.none, children: [
          Positioned.fill(
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: const Color(0xFF2A2A2D), borderRadius: radius))),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: fill,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [
                        0,
                        .38,
                        1
                      ],
                      colors: [
                        Colors.white,
                        Color(0xFFFFE3D8),
                        Color(0xFFFFB49E)
                      ]),
                  boxShadow: const [
                    BoxShadow(color: Color(0x80FFB49E), blurRadius: 22)
                  ]),
            ),
          ),
          if (fill > 70)
            Positioned(
              left: 11,
              top: 5,
              width: fill - 45,
              height: 5,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .85),
                      borderRadius: BorderRadius.circular(3))),
            ),
          Positioned(
            // Its body stays on the bar, even at the very start and end.
            left: (fill - 38).clamp(-10, box.maxWidth - _rider + 12),
            bottom: -1,
            child: MochiStill(
                outfit: MochiDrawing.bare,
                flavour: flavour,
                face: MochiFace.happy,
                width: _rider),
          ),
        ]);
      });
}
