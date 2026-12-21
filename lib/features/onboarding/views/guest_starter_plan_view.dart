import 'package:flutter/material.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import '../../../core/components/liquid_chrome_button.dart';
import '../../../core/localization/fitness_text.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/navigation/prepare_authenticated_home.dart';
import '../../../core/storage/onboarding_draft.dart';
import '../../../core/storage/secure_session_store.dart';
import '../../../core/theme/fitness_theme.dart';
import '../../auth/data/auth_repository.dart';
import '../../auth/views/auth_view.dart';
import '../../planner/views/widgets/plan_particle_orb.dart';
import '../components/coach_mascot.dart';
import '../components/coach_speech.dart';
import '../components/onboarding_motion.dart';
import '../components/starter_plan_reveal.dart';
import '../data/starter_plan_repository.dart';
import '../viewmodels/onboarding_controller.dart';

class GuestStarterPlanView extends StatefulWidget {
  final OnboardingController controller;
  final Future<Map<String, dynamic>> Function(OnboardingDraft)? preview;
  const GuestStarterPlanView(
      {super.key, required this.controller, this.preview});

  @override
  State<GuestStarterPlanView> createState() => _GuestStarterPlanViewState();
}

class _GuestStarterPlanViewState extends State<GuestStarterPlanView> {
  final _auth = AuthRepository();
  Map<String, dynamic>? _result;
  String? _error;
  bool _loading = true;
  bool _saving = false;
  bool _presentReady = false;
  int _attempt = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _attempt++;
      _loading = true;
      _error = null;
      _result = null;
      _presentReady = false;
    });
    try {
      await widget.controller.flush();
      final draft = widget.controller.draft;
      final result = widget.preview != null
          ? await widget.preview!(draft)
          : await _preview(draft);
      if (result['token'] is! String || result['preview'] is! Map) {
        throw const AuthFlowException(
            'Could not prepare your plan. Please try again.');
      }
      if (mounted) setState(() => _result = result);
    } catch (error, stack) {
      debugPrint('GuestStarterPlanView preview failed: $error\n$stack');
      if (mounted) setState(() => _error = AuthRepository.messageFor(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Map<String, dynamic>> _preview(OnboardingDraft draft) async {
    var timezone = 'UTC';
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      if (zone.identifier.trim().isNotEmpty) {
        timezone = zone.identifier.trim();
      }
    } catch (_) {
      // Fallback to UTC if platform timezone lookup fails.
    }
    try {
      return await StarterPlanRepository.previewGuest(
          profile: _auth.onboardingPayload(draft), timezone: timezone);
    } on FormatException {
      throw const AuthFlowException(
          'The server returned an incomplete plan. Please retry.');
    }
  }

  Future<void> _continue() async {
    if (_saving || _result == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      widget.controller.draft.starterPlanToken = _result!['token'] as String;
      widget.controller.checkpoint(preserveStarterPlan: true);
      await widget.controller.flush();
      final token = await SecureSessionStore.shared.accessToken;
      if (!mounted) return;
      if (token == null || token.isEmpty) {
        await OnboardingPageRoute<void>(
                page: AuthView(controller: widget.controller))
            .open(context);
      } else {
        await _auth.completeMissingProfile(widget.controller.draft);
        widget.controller.finish();
        final destination = await prepareAuthenticatedHome();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil<void>(
            OnboardingPageRoute<void>(page: destination), (_) => false);
      }
    } catch (error) {
      if (mounted) setState(() => _error = AuthRepository.messageFor(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool get _ready => _result != null && _error == null;
  String get _stage => _ready
      ? 'Checking and saving your plan'
      : 'Choosing exercises for your equipment';

  @override
  Widget build(BuildContext context) => _ready && _presentReady
      ? FitnessTheme(
          child: Scaffold(
          backgroundColor: Colors.black,
          // The reveal opens with a confetti burst above Mochi's cheer.
          body: Stack(fit: StackFit.expand, children: [
            SafeArea(
                child: Center(
                    child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 16, 4),
                        child: Row(children: [
                          IconButton(
                              key: const ValueKey('guest-starter-reveal-back'),
                              tooltip: MaterialLocalizations.of(context)
                                  .backButtonTooltip,
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.of(context).maybePop(),
                              icon: const Icon(Icons.arrow_back_rounded)),
                        ])),
                    Expanded(
                        child: ListView(
                            key: const ValueKey('guest-starter-preview-scroll'),
                            padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
                            children: [
                          const CoachSpeech(
                              key: ValueKey('guest-starter-coach'),
                              mood: CoachMood.cheer,
                              text:
                                  'Done! I built this week around your answers'),
                          const SizedBox(height: 24),
                          StarterPlanReveal(
                            preview: Map<String, dynamic>.from(
                                _result!['preview'] as Map),
                            profile: {
                              'workingToward':
                                  widget.controller.draft.workingToward,
                              if (widget.controller.draft.gender != null)
                                'gender': widget.controller.draft.gender,
                            },
                            locked: false,
                            allowExerciseNavigation: false,
                          ),
                          const SizedBox(height: 16),
                          const FitnessText(
                              'Built around your goals, schedule and equipment.',
                              style: TextStyle(
                                  color: FitnessTheme.muted, height: 1.5)),
                        ])),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(24, 10, 24, 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_error != null)
                                Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: FitnessText(_error!,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            fontSize: 12,
                                            height: 1.4,
                                            color: FitnessTheme.coral))),
                              LiquidChromeButton(
                                key: const ValueKey('guest-starter-save'),
                                title: 'Save my starter plan',
                                loadingTitle: 'Continuing…',
                                pill: true,
                                solid: true,
                                showArrow: false,
                                isLoading: _saving,
                                onPressed: _saving ? null : _continue,
                              ),
                            ])),
                  ]),
            ))),
            const Positioned.fill(child: ConfettiBurst()),
          ]),
        ))
      : FitnessTheme(
          child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            centerTitle: true,
            automaticallyImplyLeading: false,
            leading: IconButton(
                key: const ValueKey('guest-starter-back'),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed:
                    _saving ? null : () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded)),
            title: const FitnessText('Your plan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
          body: SafeArea(
              child: Center(
                  child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(children: [
              Expanded(
                  child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                      children: [
                    const SizedBox(height: 12),
                    Center(
                        child: CoachHero(
                            child: CoachMascot(
                                key: const ValueKey(
                                    'guest-starter-building-coach'),
                                size: 92,
                                mood: _error != null
                                    ? CoachMood.listening
                                    : CoachMood.thinking))),
                    const SizedBox(height: 16),
                    FitnessText(
                        _error != null
                            ? 'Your preferences are saved'
                            : 'Building your first week',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            height: 1.2)),
                    const SizedBox(height: 20),
                    if (_error == null) ...[
                      Center(
                          child: SizedBox(
                              width: 220,
                              child: PlanParticleOrb(
                                  key: ValueKey('guest-starter-orb-$_attempt'),
                                  percent: _ready ? 100 : 75,
                                  stepDuration:
                                      const Duration(milliseconds: 90),
                                  stepAmount: 1,
                                  onComplete: () {
                                    if (mounted && _ready) {
                                      setState(() => _presentReady = true);
                                    }
                                  },
                                  animating: _loading || _ready))),
                      const SizedBox(height: 20),
                      Semantics(
                          liveRegion: true,
                          child: FitnessText(_stage,
                              textAlign: TextAlign.center,
                              style:
                                  const TextStyle(color: FitnessTheme.muted))),
                    ] else ...[
                      const SizedBox(height: 10),
                      Semantics(
                          liveRegion: true,
                          child: FitnessText(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: FitnessTheme.coral, height: 1.5))),
                    ],
                  ])),
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: _error == null
                      ? const LiquidChromeButton(
                          key: ValueKey('guest-starter-building-button'),
                          pill: true,
                          solid: true,
                          showArrow: false,
                          title: 'Preparing your plan',
                          loadingTitle: 'Preparing your plan…',
                          isLoading: true,
                          onPressed: null,
                        )
                      : LiquidChromeButton(
                          key: const ValueKey('guest-starter-retry'),
                          pill: true,
                          solid: true,
                          showArrow: false,
                          title: 'Retry',
                          loadingTitle: 'Retrying…',
                          isLoading: _saving,
                          onPressed: _saving ? null : _load,
                        )),
            ]),
          ))),
        ));
}
