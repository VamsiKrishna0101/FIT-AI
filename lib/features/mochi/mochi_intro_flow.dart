import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/localization/fitness_copy.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/theme/ds_motion.dart';
import '../onboarding/components/coach_mascot.dart';
import '../onboarding/components/onboarding_coach.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';
import 'mochi_ride_bar.dart';
import 'mochi_visuals.dart';

enum _Step { pick, name, hello }

/// The first onboarding screens: pick a Mochi flavour, name it, then Mochi
/// says hello at level 1 before the plan questions start.
class MochiIntroFlow extends StatefulWidget {
  /// Shown above the picker: the mark and language button.
  final Widget topBar;
  final VoidCallback? onLogIn;

  /// Runs after the hello; continues into the plan questions.
  final Future<void> Function() onDone;
  final bool busy;
  const MochiIntroFlow(
      {super.key,
      required this.topBar,
      required this.onDone,
      this.onLogIn,
      this.busy = false});

  @override
  State<MochiIntroFlow> createState() => _MochiIntroFlowState();
}

class _MochiIntroFlowState extends State<MochiIntroFlow> {
  var _step = _Step.pick;
  late MochiFlavour _flavour = MochiProfile.flavour.value;
  late final _pages = PageController(initialPage: _flavour.index);
  late final _nameField = TextEditingController(text: MochiProfile.name.value);

  /// Keeps the keyboard open when the page switches to scrolling.
  final _nameBox = GlobalKey();
  final _random = math.Random();

  @override
  void dispose() {
    _pages.dispose();
    _nameField.dispose();
    super.dispose();
  }

  void _show(MochiFlavour flavour) {
    if (flavour == _flavour) return;
    setState(() => _flavour = flavour);
    OnboardingCoach.select();
  }

  void _tapFlavour(MochiFlavour flavour) {
    _show(flavour);
    if (DSMotion.reduced(context)) {
      _pages.jumpToPage(flavour.index);
    } else {
      _pages.animateToPage(flavour.index,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic);
    }
  }

  void _go(_Step step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  Future<void> _confirmName() async {
    await MochiProfile.save(_flavour, _nameField.text);
    HapticFeedback.mediumImpact();
    _go(_Step.hello);
  }

  void _back() => _go(_step == _Step.hello ? _Step.name : _Step.pick);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step == _Step.pick,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Stack(fit: StackFit.expand, children: [
          AnimatedContainer(
              duration: DSMotion.reduced(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              color: _sky(_flavour)),
          const CustomPaint(painter: _Hill()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 488),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: _steps(),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _steps() => AnimatedSwitcher(
      duration: DSMotion.reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 320),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
              position: Tween(begin: const Offset(.06, 0), end: Offset.zero)
                  .animate(animation),
              child: child)),
      child: switch (_step) {
        _Step.pick => _pick(),
        _Step.name => _name(),
        _Step.hello => _hello(),
      });

  // ── Step 1: pick a flavour ────────────────────────────────────────────────
  Widget _pick() => _Page(
      key: const ValueKey('mochi-step-pick'),
      top: (compact, roomy) => [
            widget.topBar,
            SizedBox(height: compact ? 0 : 14),
            _Title('Pick your Mochi', size: compact ? 28 : 36),
            // Mochi's words go first when large text needs the room.
            if (roomy) ...[
              SizedBox(height: compact ? 10 : 22),
              _Bubble(flavour: _flavour, compact: compact),
            ],
          ],
      stage: (size) => PageView(
              key: const ValueKey('mochi-flavour-pages'),
              controller: _pages,
              clipBehavior: Clip.none,
              onPageChanged: (i) => _show(MochiFlavour.values[i]),
              children: [
                for (final f in MochiFlavour.values)
                  Center(
                      child: CoachMascot(
                          bright: true,
                          size: size,
                          flavour: f,
                          mood: f == MochiFlavour.matcha
                              ? CoachMood.listening
                              : CoachMood.cheer)),
              ]),
      bottom: (compact) => [
            _FlavourText(flavour: _flavour, compact: compact),
            SizedBox(height: compact ? 10 : 22),
            LayoutBuilder(builder: (context, box) {
              final tile = math.min(76.0, (box.maxWidth - 36) / 4);
              return Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final f in MochiFlavour.values) ...[
                      if (f.index > 0) const SizedBox(width: 12),
                      _FlavourTile(
                          size: tile,
                          flavour: f,
                          selected: f == _flavour,
                          onTap: () => _tapFlavour(f)),
                    ],
                  ]);
            }),
            SizedBox(height: compact ? 12 : 22),
            _Button(
                key: const ValueKey('mochi-pick-continue'),
                title: fitnessText(context, 'Choose {name}',
                    values: {'name': _flavour.label}),
                onPressed: () => _go(_Step.name)),
            if (widget.onLogIn != null)
              TextButton(
                  key: const ValueKey('welcome-sign-in'),
                  onPressed: widget.busy ? null : widget.onLogIn,
                  style: TextButton.styleFrom(
                      foregroundColor: mochiInk,
                      minimumSize: const Size(48, 48)),
                  child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 5,
                      children: [
                        FitnessText('Have an account?',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                letterSpacing: -.15,
                                color: mochiInk.withValues(alpha: .75))),
                        const FitnessText('Log in',
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -.15,
                                color: mochiInk)),
                      ]))
            else
              const SizedBox(height: 12),
          ]);

  // ── Step 2: name it ───────────────────────────────────────────────────────
  Widget _name() => _Page(
      key: const ValueKey('mochi-step-name'),
      maxSize: 270,
      top: (compact, _) => [
            _BackRow(onBack: _back),
            SizedBox(height: compact ? 4 : 14),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _Title('What should we call your Mochi?',
                    size: compact ? 26 : 32)),
          ],
      stage: (size) => Center(
          child: CoachMascot(bright: true, size: size, flavour: _flavour)),
      bottom: (compact) => [
            KeyedSubtree(
                key: _nameBox,
                child: TextField(
                    key: const ValueKey('mochi-name-field'),
                    controller: _nameField,
                    maxLength: MochiProfile.maxNameLength,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _confirmName(),
                    cursorColor: mochiInk,
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.4,
                        color: mochiInk),
                    decoration: InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        counterStyle: TextStyle(
                            color: mochiInk.withValues(alpha: .7),
                            fontSize: 11),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 16),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide:
                                const BorderSide(color: mochiInk, width: 2))))),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final idea in _flavour.nameIdeas)
                _Chip(label: idea, onTap: () => _setName(idea)),
              _Chip(
                  key: const ValueKey('mochi-name-random'),
                  label: 'Random',
                  onTap: _randomName),
            ]),
            const SizedBox(height: 18),
            _Button(
                key: const ValueKey('mochi-name-continue'),
                title: "That's my Mochi",
                onPressed: _confirmName),
            const SizedBox(height: 12),
          ]);

  static const _randomNames = [
    'Mo',
    'Biscuit',
    'Dumpling',
    'Squish',
    'Bun',
    'Pudding',
    'Tofu',
    'Gummy',
    'Rocket',
    'Pebble',
    'Bao',
    'Noodle'
  ];

  void _setName(String value) {
    _nameField.text = value;
    _nameField.selection = TextSelection.collapsed(offset: value.length);
    OnboardingCoach.select();
  }

  void _randomName() =>
      _setName(_randomNames[_random.nextInt(_randomNames.length)]);

  // ── Step 3: hello at level 1 ──────────────────────────────────────────────
  Widget _hello() => _Page(
      key: const ValueKey('mochi-step-hello'),
      top: (_, __) => [_BackRow(onBack: widget.busy ? null : _back)],
      stage: (size) => Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                _Burst(size: size * 1.3),
                CoachHero(
                    child: CoachMascot(
                        bright: true, size: size, mood: CoachMood.cheer)),
              ]),
      bottom: (compact) => [
            Text("Hi! I'm ${MochiProfile.name.value} 👋",
                key: const ValueKey('mochi-hello-title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 32,
                    height: 1.1,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -1,
                    color: mochiInk)),
            const SizedBox(height: 6),
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                    'Your ${_flavour.coachWord} coach. Train with me and watch me grow.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 16,
                        height: 1.4,
                        letterSpacing: -.15,
                        color: mochiInk.withValues(alpha: .8)))),
            SizedBox(height: compact ? 0 : 8),
            MochiRideBar(progress: .02, flavour: _flavour),
            const SizedBox(height: 10),
            const _LevelRow(),
            SizedBox(height: compact ? 14 : 24),
            _Button(
                key: const ValueKey('welcome-get-started'),
                title: "Let's build my plan",
                loading: widget.busy,
                onPressed: widget.busy ? null : widget.onDone),
            const SizedBox(height: 12),
          ]);
}

// ── Pieces ───────────────────────────────────────────────────────────────────

/// The soft colour behind each flavour; Mochi's own colour stands out on it.
Color _sky(MochiFlavour flavour) => switch (flavour) {
      MochiFlavour.peach => const Color(0xFFCFE0FF),
      MochiFlavour.matcha => const Color(0xFFF3E3CF),
      MochiFlavour.ube => const Color(0xFFE3DAFF),
      MochiFlavour.mango => const Color(0xFFFFE3AE),
    };

/// A pale hill along the bottom of the screen.
class _Hill extends CustomPainter {
  const _Hill();
  @override
  void paint(Canvas canvas, Size size) => canvas.drawOval(
      Rect.fromCenter(
          center: Offset(size.width / 2, size.height * 1.02),
          width: size.width * 2.1,
          height: size.height * .72),
      Paint()..color = Colors.white.withValues(alpha: .3));
  @override
  bool shouldRepaint(_Hill old) => false;
}

/// Words above, words below, and the largest Mochi that fits between them.
/// Scrolls instead when large text or the keyboard leaves no room for Mochi.
class _Page extends StatelessWidget {
  final double maxSize;
  final List<Widget> Function(bool compact, bool roomy) top;
  final Widget Function(double size) stage;
  final List<Widget> Function(bool compact) bottom;
  const _Page(
      {super.key,
      required this.top,
      required this.stage,
      required this.bottom,
      this.maxSize = 350});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final room =
            box.maxHeight / MediaQuery.textScalerOf(context).scale(16) * 16;
        final compact = room < 640;
        Widget column(Widget middle, {bool fill = false}) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  ...top(compact, room > 505),
                  middle,
                  ...bottom(compact),
                ]);
        if (room < 440) {
          return SingleChildScrollView(
              child: column(SizedBox(height: 150, child: stage(150))));
        }
        return column(
            fill: true,
            Expanded(
                child: LayoutBuilder(
                    builder: (context, box) => stage(math.min(
                        maxSize, math.min(box.maxHeight, box.maxWidth))))));
      });
}

/// What the picked Mochi says.
class _Bubble extends StatelessWidget {
  final MochiFlavour flavour;
  final bool compact;
  const _Bubble({required this.flavour, required this.compact});
  @override
  Widget build(BuildContext context) => Center(
      child: AnimatedSwitcher(
          duration: DSMotion.reduced(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          child: Container(
              key: ValueKey(flavour),
              padding: EdgeInsets.fromLTRB(
                  20, compact ? 9 : 13, 20, (compact ? 9 : 13) + _tail),
              decoration: const ShapeDecoration(
                  color: Colors.white, shape: _BubbleShape()),
              child: FitnessText(flavour.line,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: compact ? 15 : 17,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.3,
                      color: mochiInk)))));
  static const _tail = 9.0;
}

class _BubbleShape extends ShapeBorder {
  const _BubbleShape();
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final box = Rect.fromLTRB(
        rect.left, rect.top, rect.right, rect.bottom - _Bubble._tail);
    final x = box.center.dx, y = box.bottom;
    return Path.combine(
        PathOperation.union,
        Path()
          ..addRRect(RRect.fromRectAndRadius(box, const Radius.circular(24))),
        Path()
          ..moveTo(x - 13, y - 4)
          ..lineTo(x - 3, y + 7)
          ..quadraticBezierTo(x, y + 10, x + 3, y + 7)
          ..lineTo(x + 13, y - 4)
          ..close());
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}
  @override
  ShapeBorder scale(double t) => this;
}

class _Title extends StatelessWidget {
  final String text;
  final double size;
  const _Title(this.text, {required this.size});
  @override
  Widget build(BuildContext context) => FitnessText(text,
      textAlign: TextAlign.center,
      style: TextStyle(
          fontSize: size,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: size * -.035,
          color: mochiInk));
}

class _Button extends StatelessWidget {
  final String title;
  final VoidCallback? onPressed;
  final bool loading;
  const _Button(
      {super.key, required this.title, this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) => FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          backgroundColor: mochiInk,
          foregroundColor: Colors.white,
          disabledBackgroundColor: mochiInk.withValues(alpha: .7),
          disabledForegroundColor: Colors.white,
          shape: const StadiumBorder()),
      child: FitnessText(loading ? 'Continuing…' : title,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -.3)));
}

class _BackRow extends StatelessWidget {
  final VoidCallback? onBack;
  const _BackRow({required this.onBack});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
              button: true,
              label: 'Back',
              child: InkResponse(
                  key: const ValueKey('mochi-back'),
                  onTap: onBack,
                  radius: 24,
                  child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: .6)),
                      child: const Icon(Icons.chevron_left_rounded,
                          color: mochiInk))))));
}

/// The picked Mochi's name and what it is like.
class _FlavourText extends StatelessWidget {
  final MochiFlavour flavour;
  final bool compact;
  const _FlavourText({required this.flavour, this.compact = false});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
      duration: DSMotion.reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: Column(key: ValueKey('mochi-card-${flavour.name}'), children: [
        Text(flavour.label,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: compact ? 22 : 28,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: -1,
                color: mochiInk)),
        SizedBox(height: compact ? 2 : 4),
        FitnessText(flavour.personality,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: compact ? 15 : 16,
                height: 1.35,
                letterSpacing: -.15,
                color: mochiInk.withValues(alpha: .8))),
      ]));
}

/// A small Mochi in its colour; the picked one sits on white with a dark ring.
class _FlavourTile extends StatelessWidget {
  final double size;
  final MochiFlavour flavour;
  final bool selected;
  final VoidCallback onTap;
  const _FlavourTile(
      {required this.size,
      required this.flavour,
      required this.selected,
      required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      selected: selected,
      label: flavour.label,
      child: GestureDetector(
          key: ValueKey('mochi-flavour-${flavour.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
              duration: DSMotion.reduced(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * .34),
                  color: Colors.white.withValues(alpha: selected ? 1 : .42),
                  border: Border.all(
                      width: 3,
                      color: mochiInk.withValues(alpha: selected ? 1 : 0))),
              child: OverflowBox(
                  maxWidth: size,
                  maxHeight: size * 1.2,
                  child: MochiStill(
                      outfit: MochiDrawing.bare,
                      flavour: flavour,
                      width: size * .86)))));
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Chip({super.key, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.white.withValues(alpha: .6),
      shape: const StadiumBorder(),
      child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.2,
                      color: mochiInk)))));
}

class _LevelRow extends StatelessWidget {
  const _LevelRow();
  @override
  Widget build(BuildContext context) => DefaultTextStyle.merge(
      style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: -.2,
          color: mochiInk),
      child: const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text('Level 1')),
            Flexible(child: Text('0 of 50 XP', textAlign: TextAlign.end)),
          ]));
}

/// Light rays and sparkles that pop out behind Mochi on the hello screen.
class _Burst extends StatefulWidget {
  final double size;
  const _Burst({required this.size});
  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with TickerProviderStateMixin {
  late final _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  late final _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 24));
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!OnboardingCoach.liveMotion || DSMotion.reduced(context)) {
      _pop.value = 1;
      return;
    }
    _pop.forward();
    _spin.repeat();
  }

  @override
  void dispose() {
    _pop.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: SizedBox.square(
          dimension: widget.size,
          child: CustomPaint(painter: _BurstPainter(pop: _pop, spin: _spin))));
}

class _BurstPainter extends CustomPainter {
  final Animation<double> pop, spin;
  _BurstPainter({required this.pop, required this.spin})
      : super(repaint: Listenable.merge([pop, spin]));

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width;
    final p = Curves.easeOutBack.transform(pop.value.clamp(0.0, 1.0));
    final rays = Paint()
      ..color = Colors.white.withValues(alpha: .6 * pop.value)
      ..strokeWidth = s * .008
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = i / 16 * math.pi * 2 + spin.value * math.pi * 2;
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * s * .3 * p,
          c + Offset(math.cos(a), math.sin(a)) * s * .48 * p, rays);
    }
    const colors = [
      Colors.white,
      Color(0xFFFFE08A),
      Color(0xFFFF9FB6),
    ];
    const spots = [
      Offset(-.36, -.2),
      Offset(.38, -.26),
      Offset(-.3, .26),
      Offset(.34, .22),
      Offset(.02, -.42),
      Offset(-.44, .02),
      Offset(.46, .04)
    ];
    for (var i = 0; i < spots.length; i++) {
      final twinkle =
          .7 + .3 * math.sin((spin.value * 12 + i * .7) * math.pi * 2);
      final r = s * (i.isEven ? .028 : .02) * p * twinkle;
      final centre = c + spots[i] * s;
      final star = Path();
      for (var k = 0; k < 8; k++) {
        final a = k * math.pi / 4;
        final len = k.isEven ? r : r * .32;
        final pt = centre + Offset(math.cos(a), math.sin(a)) * len;
        k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
          star..close(), Paint()..color = colors[i % colors.length]);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false;
}
