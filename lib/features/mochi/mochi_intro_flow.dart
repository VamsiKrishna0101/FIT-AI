import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/components/liquid_chrome_button.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/theme/ds_motion.dart';
import '../onboarding/components/coach_mascot.dart';
import '../onboarding/components/onboarding_coach.dart';
import 'mochi_flavour.dart';

enum _Step { pick, name, hello }

/// The first onboarding screens: pick a Mochi flavour, name it, then Mochi
/// says hello at level 1 before the plan questions start.
class MochiIntroFlow extends StatefulWidget {
  /// Shown above the picker: the wordmark and language button.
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
    final accent = _flavour.accent;
    return PopScope(
      canPop: _step == _Step.pick,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Stack(children: [
        // The screen glows in the flavour's colour.
        Positioned.fill(
            child: IgnorePointer(
                child: AnimatedContainer(
                    duration: const Duration(milliseconds: 420),
                    decoration: BoxDecoration(
                        gradient: RadialGradient(
                            center: const Alignment(0, -.2),
                            radius: .85,
                            colors: [
                          accent.withValues(
                              alpha: _step == _Step.hello ? .3 : .2),
                          accent.withValues(alpha: 0)
                        ]))))),
        AnimatedSwitcher(
            duration: DSMotion.reduced(context)
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                    position: Tween(
                            begin: const Offset(.06, 0), end: Offset.zero)
                        .animate(animation),
                    child: child)),
            child: switch (_step) {
              _Step.pick => _pick(),
              _Step.name => _name(),
              _Step.hello => _hello(),
            }),
      ]),
    );
  }

  // ── Step 1: pick a flavour ────────────────────────────────────────────────
  Widget _pick() => LayoutBuilder(
      key: const ValueKey('mochi-step-pick'),
      builder: (context, box) {
        // Small phones drop the subtitle and use smaller flavour buttons so
        // Mochi keeps enough room.
        final compact = box.maxHeight < 640;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            widget.topBar,
            SizedBox(height: compact ? 2 : 10),
            const _Kicker('MEET YOUR COACH'),
            const _Title('Pick your Mochi'),
            if (!compact) ...[
              const SizedBox(height: 6),
              const _Muted(
                  'Your Mochi coaches you and levels up every time you train.'),
            ],
            Expanded(
                child: LayoutBuilder(
                    builder: (context, box) => PageView(
                            key: const ValueKey('mochi-flavour-pages'),
                            controller: _pages,
                            onPageChanged: (i) =>
                                _show(MochiFlavour.values[i]),
                            children: [
                              for (final f in MochiFlavour.values)
                                Center(
                                    child: CoachMascot(
                                        size: math.min(box.maxHeight, 230),
                                        flavour: f,
                                        talking: f == _flavour)),
                            ]))),
            _FlavourCard(flavour: _flavour, compact: compact),
            SizedBox(height: compact ? 10 : 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final f in MochiFlavour.values)
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _FlavourThumb(
                        flavour: f,
                        size: compact ? 48 : 58,
                        selected: f == _flavour,
                        onTap: () => _tapFlavour(f))),
            ]),
            SizedBox(height: compact ? 12 : 18),
            _Button(
                key: const ValueKey('mochi-pick-continue'),
                title: 'Choose ${_flavour.label} Mochi',
                onPressed: () => _go(_Step.name)),
            if (widget.onLogIn != null)
              TextButton(
                  key: const ValueKey('welcome-sign-in'),
                  onPressed: widget.busy ? null : widget.onLogIn,
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFA0A0AA),
                      minimumSize: const Size(48, 44)),
                  child: const FitnessText('Log in',
                      style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          fontStyle: FontStyle.italic)))
            else
              const SizedBox(height: 12),
          ]);
      });

  // ── Step 2: name it ───────────────────────────────────────────────────────
  Widget _name() => Column(
          key: const ValueKey('mochi-step-name'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BackRow(onBack: _back),
            const SizedBox(height: 14),
            const _Kicker('NAME YOUR COACH'),
            const _Title('What should we call your Mochi?'),
            Expanded(
                child: LayoutBuilder(
                    builder: (context, box) => Center(
                        child: CoachMascot(
                            size: math.min(box.maxHeight, 210),
                            flavour: _flavour)))),
            TextField(
                key: const ValueKey('mochi-name-field'),
                controller: _nameField,
                maxLength: MochiProfile.maxNameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _confirmName(),
                cursorColor: _flavour.accent,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white),
                decoration: InputDecoration(
                    filled: true,
                    fillColor: const Color(0xFF1A1A1A),
                    counterStyle:
                        const TextStyle(color: Color(0xFF777777), fontSize: 11),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Color(0xFF2A2A2A))),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide:
                            BorderSide(color: _flavour.accent, width: 1.5)))),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final idea in _flavour.nameIdeas)
                _Chip(label: idea, onTap: () => _setName(idea)),
              _Chip(
                  key: const ValueKey('mochi-name-random'),
                  label: '🎲 Random',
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
    'Mo', 'Biscuit', 'Dumpling', 'Squish', 'Bun', 'Pudding', 'Tofu', 'Gummy',
    'Rocket', 'Pebble', 'Bao', 'Noodle'
  ];

  void _setName(String value) {
    _nameField.text = value;
    _nameField.selection = TextSelection.collapsed(offset: value.length);
    OnboardingCoach.select();
  }

  void _randomName() =>
      _setName(_randomNames[_random.nextInt(_randomNames.length)]);

  // ── Step 3: hello at level 1 ──────────────────────────────────────────────
  Widget _hello() => Column(
          key: const ValueKey('mochi-step-hello'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _BackRow(onBack: widget.busy ? null : _back),
            Expanded(
                child: LayoutBuilder(builder: (context, box) {
              final size = math.min(box.maxHeight * .8, 220.0);
              return Stack(alignment: Alignment.center, children: [
                _Burst(color: _flavour.accent, size: size * 1.9),
                CoachHero(
                    child: CoachMascot(size: size, mood: CoachMood.cheer)),
              ]);
            })),
            Text("Hi! I'm ${MochiProfile.name.value} 👋",
                key: const ValueKey('mochi-hello-title'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            const SizedBox(height: 6),
            Text(
                'Your ${_flavour.coachWord} coach. Train with me and watch me grow.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 15, height: 1.35, color: Color(0xFF969696))),
            const SizedBox(height: 14),
            Center(child: _LevelBadge(color: _flavour.accent)),
            const SizedBox(height: 12),
            Center(
                child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                        width: 210,
                        height: 7,
                        child: Stack(children: [
                          Container(color: const Color(0xFF222222)),
                          FractionallySizedBox(
                              widthFactor: .06,
                              child: Container(
                                  decoration: const BoxDecoration(
                                      gradient: LinearGradient(colors: [
                                Color(0xFF9A9AA0),
                                Color(0xFFFFFFFF)
                              ])))),
                        ])))),
            const SizedBox(height: 24),
            _Button(
                key: const ValueKey('welcome-get-started'),
                title: "Let's build my plan",
                loading: widget.busy,
                onPressed: widget.busy ? null : widget.onDone),
            const SizedBox(height: 12),
          ]);
}

// ── Pieces ───────────────────────────────────────────────────────────────────

class _Kicker extends StatelessWidget {
  final String text;
  const _Kicker(this.text);
  @override
  Widget build(BuildContext context) => FitnessText(text,
      style: const TextStyle(
          fontSize: 11,
          letterSpacing: 1.4,
          color: Color(0xFF969696),
          fontWeight: FontWeight.w600));
}

class _Title extends StatelessWidget {
  final String text;
  const _Title(this.text);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: FitnessText(text,
          style: const TextStyle(
              fontSize: 28,
              height: 1.15,
              fontWeight: FontWeight.w700,
              color: Colors.white)));
}

class _Muted extends StatelessWidget {
  final String text;
  const _Muted(this.text);
  @override
  Widget build(BuildContext context) => FitnessText(text,
      style:
          const TextStyle(fontSize: 15, height: 1.35, color: Color(0xFF969696)));
}

class _Button extends StatelessWidget {
  final String title;
  final VoidCallback? onPressed;
  final bool loading;
  const _Button(
      {super.key, required this.title, this.onPressed, this.loading = false});
  @override
  Widget build(BuildContext context) => LiquidChromeButton(
      title: title,
      loadingTitle: 'Continuing…',
      solid: true,
      pill: true,
      showArrow: false,
      height: 54,
      isLoading: loading,
      textStyle: const TextStyle(
          fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: .1),
      onPressed: onPressed);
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
                          color: const Color(0xFF1A1A1A),
                          border: Border.all(color: const Color(0xFF2A2A2A))),
                      child: const Icon(Icons.chevron_left_rounded,
                          color: Color(0xFFBBBBBB)))))));
}

class _FlavourCard extends StatelessWidget {
  final MochiFlavour flavour;
  final bool compact;
  const _FlavourCard({required this.flavour, this.compact = false});
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
      duration: DSMotion.reduced(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: Column(
          key: ValueKey('mochi-card-${flavour.name}'),
          children: [
            Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                decoration: BoxDecoration(
                    color: flavour.accent,
                    borderRadius: BorderRadius.circular(99)),
                child: Text(flavour.label.toUpperCase(),
                    style: const TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.black))),
            const SizedBox(height: 6),
            Text(flavour.title,
                style: TextStyle(
                    fontSize: compact ? 20 : 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
            SizedBox(height: compact ? 6 : 10),
            Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1E),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF2A2A2A))),
                child: Text('“${flavour.line}”',
                    textAlign: TextAlign.center,
                    style: CoachType.line(size: 14, color: Colors.white))),
          ]));
}

class _FlavourThumb extends StatelessWidget {
  final MochiFlavour flavour;
  final bool selected;
  final double size;
  final VoidCallback onTap;
  const _FlavourThumb(
      {required this.flavour,
      required this.selected,
      required this.onTap,
      this.size = 58});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      selected: selected,
      label: '${flavour.label} Mochi',
      child: GestureDetector(
          key: ValueKey('mochi-flavour-${flavour.name}'),
          onTap: onTap,
          child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: size,
              height: size,
              decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF1D1D1D)
                      : const Color(0xFF161616),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: selected ? flavour.accent : const Color(0xFF262626),
                      width: 1.5),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                              color: flavour.accent.withValues(alpha: .28),
                              spreadRadius: 3)
                        ]
                      : null),
              alignment: Alignment.center,
              child: CoachMascot(size: size * .8, flavour: flavour))));
}

class _Chip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _Chip({super.key, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
      color: const Color(0xFF1A1A1A),
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFF2A2A2A))),
      child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFDDDDDD))))));
}

class _LevelBadge extends StatelessWidget {
  final Color color;
  const _LevelBadge({required this.color});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
      decoration: BoxDecoration(
          color: const Color(0xFF161616),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: const Color(0xFF2A2A2A))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(99)),
            child: const Text('LV 1',
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.black))),
        const SizedBox(width: 8),
        const FitnessText('E RANK · 0 / 50 XP',
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
      ]));
}

/// Light rays and sparkles that pop out behind Mochi on the hello screen.
class _Burst extends StatefulWidget {
  final Color color;
  final double size;
  const _Burst({required this.color, required this.size});
  @override
  State<_Burst> createState() => _BurstState();
}

class _BurstState extends State<_Burst> with TickerProviderStateMixin {
  late final _pop = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));
  late final _spin = AnimationController(
      vsync: this, duration: const Duration(seconds: 24));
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
          child: CustomPaint(
              painter: _BurstPainter(
                  pop: _pop, spin: _spin, color: widget.color))));
}

class _BurstPainter extends CustomPainter {
  final Animation<double> pop, spin;
  final Color color;
  _BurstPainter({required this.pop, required this.spin, required this.color})
      : super(repaint: Listenable.merge([pop, spin]));

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width;
    final p = Curves.easeOutBack.transform(pop.value.clamp(0.0, 1.0));
    final rays = Paint()
      ..color = color.withValues(alpha: .2 * pop.value)
      ..strokeWidth = s * .008
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final a = i / 16 * math.pi * 2 + spin.value * math.pi * 2;
      canvas.drawLine(c + Offset(math.cos(a), math.sin(a)) * s * .3 * p,
          c + Offset(math.cos(a), math.sin(a)) * s * .48 * p, rays);
    }
    const colors = [
      Color(0xFFE9EAEE),
      Colors.white,
      Color(0xFFFF8FA3),
      Color(0xFFC9CCD3),
      Color(0xFFA28BFA)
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
      canvas.drawPath(star..close(), Paint()..color = colors[i % colors.length]);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.color != color;
}
