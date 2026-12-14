import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/fitness_copy.dart';
import '../../core/theme/ds_colors.dart';
import '../onboarding/components/coach_mascot.dart';
import 'mochi_tour.dart';

const _glow = DSColors.coral;
const _ink = Color(0xFF151517);
const _move = Duration(milliseconds: 420);

/// The tour sits over the whole app (tab bar included) as its own see-through
/// screen, so prompts that wait for the dashboard stay away while it runs.
class MochiTourRoute extends PageRouteBuilder<void> {
  MochiTourRoute({required List<MochiTourItem> items})
      : super(
            opaque: false,
            barrierDismissible: false,
            transitionDuration: const Duration(milliseconds: 260),
            reverseTransitionDuration: const Duration(milliseconds: 220),
            pageBuilder: (_, __, ___) => MochiTourOverlay(items: items),
            transitionsBuilder: (_, animation, __, child) =>
                FadeTransition(opacity: animation, child: child));
}

/// Dims the screen, lights one box at a time and lets Mochi explain it from
/// just above (or below) the box. Tap anywhere for the next box. When the
/// next stop is on another tab, Mochi points at its button and switches.
class MochiTourOverlay extends StatefulWidget {
  final List<MochiTourItem> items;
  const MochiTourOverlay({super.key, required this.items});

  @override
  State<MochiTourOverlay> createState() => _MochiTourOverlayState();
}

class _MochiTourOverlayState extends State<MochiTourOverlay>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(vsync: this, duration: _move);
  int _index = -1;
  Rect? _from, _to;
  bool _busy = true;

  late final List<MochiTourStep> _steps = [
    for (final item in widget.items) item.step
  ];
  final _marked = <MochiTourTab>{};
  late final int _boxes = _steps.where((s) => s.target != null).length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_show(0)));
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Duration get _duration =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : _move;

  Future<void> _show(int index) async {
    if (!mounted) return;
    if (index >= _steps.length) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _busy = true);
    final item = widget.items[index];
    final step = item.step;
    // A stop on another tab: switch there and wait for it to load.
    final shown = await MochiTourHub.show(item.tab);
    if (!mounted) return;
    if (_marked.add(item.tab)) unawaited(MochiTourStore.markSeen(item.tab));
    Rect? rect;
    if (step.target != null) {
      if (!shown && !MochiTourIds.isNav(step.target!)) return _show(index + 1);
      final top = MediaQuery.paddingOf(context).top;
      rect = await MochiTourHub.reveal(item,
          topRoom: top + 64 + _guideHeight(context) + 26);
      if (!mounted) return;
      if (rect == null) return _show(index + 1);
    }
    _motion.duration = _duration;
    setState(() {
      _from = _current;
      _to = rect;
      _index = index;
    });
    await _motion.forward(from: 0);
    if (mounted) setState(() => _busy = false);
  }

  Rect? get _current {
    final from = _from, to = _to;
    if (from == null && to == null) return null;
    final t = Curves.easeOutCubic.transform(_motion.value);
    return Rect.lerp(from ?? _point(to!), to ?? _point(from!), t);
  }

  static Rect _point(Rect r) =>
      Rect.fromCenter(center: r.center, width: 0, height: 0);

  void _next() {
    if (_busy) return;
    HapticFeedback.selectionClick();
    unawaited(_show(_index + 1));
  }

  void _skip() {
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
  }

  double _guideHeight(BuildContext context) =>
      128 * MediaQuery.textScalerOf(context).scale(15).clamp(15, 24) / 15;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final step = _index < 0 ? null : _steps[_index];
    final box = _to;
    final guide = _guideHeight(context);
    final barBottom = media.padding.top + 64;

    // Mochi stands above the box when there is room, otherwise below it.
    double guideTop;
    bool above = true;
    if (box == null) {
      guideTop = size.height * .4 - guide / 2;
    } else if (box.top - 26 - guide >= barBottom) {
      guideTop = box.top - 26 - guide;
    } else if (size.height - box.bottom - 26 - guide >= 40) {
      above = false;
      guideTop = box.bottom + 26;
    } else {
      guideTop = math.max(barBottom, box.top + 12);
    }

    final boxNumber = step?.target == null
        ? 0
        : _steps.take(_index + 1).where((s) => s.target != null).length;
    final last = _index == _steps.length - 1;

    return PopScope(
      child: Material(
        type: MaterialType.transparency,
        child: Stack(children: [
          Positioned.fill(
              child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _next,
            child: AnimatedBuilder(
                animation: _motion,
                builder: (_, __) =>
                    CustomPaint(painter: _SpotlightPainter(_current))),
          )),
          if (box != null)
            AnimatedPositioned(
                duration: _duration,
                curve: Curves.easeOutCubic,
                left: box.center.dx.clamp(24.0, size.width - 24) - 8,
                top: above ? box.top - 22 : box.bottom + 8,
                child: IgnorePointer(
                    child: CustomPaint(
                        size: const Size(16, 12),
                        painter: _ArrowPainter(down: above)))),
          AnimatedPositioned(
              duration: _duration,
              curve: Curves.easeOutCubic,
              left: 16,
              right: 16,
              top: guideTop,
              height: guide,
              child: GestureDetector(
                  onTap: _next,
                  child: step == null
                      ? const SizedBox.shrink()
                      : _Guide(
                          key: ValueKey(_index),
                          text: fitnessText(context, step.text),
                          above: above || box == null,
                          mood: last ? CoachMood.cheer : CoachMood.listening))),
          Positioned(
              top: media.padding.top + 12,
              left: 18,
              right: 18,
              child: Row(children: [
                Expanded(
                    child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: boxNumber == 0 ? 0 : 1,
                        child: _Progress(
                            current: math.max(boxNumber, 1), total: _boxes))),
                Semantics(
                    button: true,
                    child: TextButton(
                        key: const ValueKey('mochi-tour-skip'),
                        onPressed: _skip,
                        style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFD8D8DD),
                            backgroundColor: Colors.white.withValues(alpha: .1),
                            shape: const StadiumBorder(),
                            minimumSize: const Size(0, 36),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14)),
                        child: Text(fitnessText(context, 'Skip tour'),
                            style: const TextStyle(fontSize: 14)))),
              ])),
          if (box == null ||
              box.bottom < size.height - media.padding.bottom - 70)
            Positioned(
                left: 0,
                right: 0,
                bottom: media.padding.bottom + 28,
                child: IgnorePointer(
                    child: Text(
                        fitnessText(
                            context,
                            last
                                ? 'Tap to finish'
                                : 'Tap anywhere to continue'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFFC7C7CC))))),
        ]),
      ),
    );
  }
}

class _Guide extends StatelessWidget {
  final String text;
  final bool above;
  final CoachMood mood;
  const _Guide(
      {super.key, required this.text, required this.above, required this.mood});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        builder: (_, t, child) => Opacity(
            opacity: t,
            child: Transform.translate(
                offset: Offset(0, (above ? 10 : -10) * (1 - t)), child: child)),
        child: Row(
            crossAxisAlignment:
                above ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              CoachMascot(size: 64, mood: mood, talking: true),
              const SizedBox(width: 6),
              Expanded(
                  child: Align(
                      alignment:
                          above ? Alignment.bottomLeft : Alignment.topLeft,
                      child: Semantics(
                          liveRegion: true,
                          label: 'Mochi: $text',
                          excludeSemantics: true,
                          child: _Bubble(text: text, tailLow: above)))),
            ]),
      );
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool tailLow;
  const _Bubble({required this.text, required this.tailLow});

  @override
  Widget build(BuildContext context) =>
      Stack(clipBehavior: Clip.none, children: [
        Positioned(
            left: -6,
            top: tailLow ? null : 22,
            bottom: tailLow ? 18 : null,
            child: Transform.rotate(
                angle: math.pi / 4,
                child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(3))))),
        Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x66000000),
                      blurRadius: 18,
                      offset: Offset(0, 6))
                ]),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('MOCHI',
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .8,
                          color: Color(0xFFE8785E))),
                  const SizedBox(height: 3),
                  Text(text,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: CoachType.line(size: 15, color: _ink)),
                ])),
      ]);
}

class _Progress extends StatelessWidget {
  final int current, total;
  const _Progress({required this.current, required this.total});

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (total > 8)
              // The full tour is long: a slim bar instead of many dots.
              ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                      width: 132,
                      height: 5,
                      child: TweenAnimationBuilder<double>(
                          tween: Tween(end: current / total),
                          duration: const Duration(milliseconds: 300),
                          builder: (_, value, __) => LinearProgressIndicator(
                              value: value,
                              color: _glow,
                              backgroundColor: const Color(0xFF48484A)))))
            else
              Row(children: [
                for (var i = 1; i <= total; i++)
                  AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      margin: const EdgeInsets.only(right: 6),
                      width: i == current ? 22 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: i == current
                              ? _glow
                              : i < current
                                  ? const Color(0xFF8E8E93)
                                  : const Color(0xFF48484A),
                          borderRadius: BorderRadius.circular(4))),
              ]),
            const SizedBox(height: 6),
            Text(
                fitnessText(context, '{current} of {total}',
                    values: {'current': current, 'total': total}),
                style: const TextStyle(fontSize: 12, color: Color(0xFFAEAEB2))),
          ]);
}

class _SpotlightPainter extends CustomPainter {
  final Rect? hole;
  _SpotlightPainter(this.hole);

  @override
  void paint(Canvas canvas, Size size) {
    final screen = Offset.zero & size;
    final shade = Paint()..color = const Color(0xC7000000);
    final h = hole;
    if (h == null || h.isEmpty) {
      canvas.drawRect(screen, shade);
      return;
    }
    final grow = math.min(8.0, math.min(h.width, h.height) / 2);
    final spot = RRect.fromRectAndRadius(h.inflate(grow),
        Radius.circular(math.min(30, h.shortestSide / 2 + grow)));
    canvas.drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(screen)
          ..addRRect(spot),
        shade);
    if (h.shortestSide < 8) return;
    canvas.drawRRect(
        spot,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = _glow.withValues(alpha: .45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawRRect(
        spot,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = _glow.withValues(alpha: .95));
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) => old.hole != hole;
}

class _ArrowPainter extends CustomPainter {
  final bool down;
  _ArrowPainter({required this.down});

  @override
  void paint(Canvas canvas, Size size) {
    final path = down
        ? (Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close())
        : (Path()
          ..moveTo(0, size.height)
          ..lineTo(size.width, size.height)
          ..lineTo(size.width / 2, 0)
          ..close());
    canvas.drawPath(path, Paint()..color = _glow);
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => old.down != down;
}
