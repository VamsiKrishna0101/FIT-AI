import 'package:flutter/material.dart';
import '../../../core/localization/app_language.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/theme/ds_motion.dart';
import '../../../core/theme/fitness_theme.dart';
import '../../auth/views/auth_view.dart';
import '../components/onboarding_scaffold.dart';
import '../../mochi/mochi_intro_flow.dart';
import '../../mochi/mochi_visuals.dart' show mochiInk;
import '../viewmodels/onboarding_controller.dart';
import '../viewmodels/onboarding_viewmodel.dart';
import '../../../core/branding/setcraft_brand.dart';
import 'onboarding_journey.dart';

/// The first screen: the user picks and names their Mochi, then Mochi says
/// hello and leads into the plan questions.
class OnboardingView extends StatefulWidget {
  final OnboardingController? controller;
  const OnboardingView({super.key, this.controller});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView> {
  late final OnboardingViewModel _viewModel;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _viewModel = OnboardingViewModel(controller: widget.controller)
      ..addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _viewModel.removeListener(_rebuild);
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_saving || !_viewModel.ready) return;
    setState(() => _saving = true);
    try {
      _viewModel.draft.languageCode = _viewModel.selectedLanguage.code;
      await _viewModel.continueToNextStep();
      if (mounted) {
        await OnboardingPageRoute(
                page: OnboardingJourney.start(_viewModel.controller))
            .open(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final language = _viewModel.selectedLanguage;
    return FitnessTheme(
        child: Scaffold(
      backgroundColor: Colors.black,
      // Mochi comes first: pick a flavour, name it, then Mochi says hello and
      // the plan questions start.
      body: MochiIntroFlow(
          busy: _saving || !_viewModel.ready,
          onDone: _continue,
          onLogIn: () => OnboardingPageRoute<void>(
                  page: const AuthView(initialSignIn: true))
              .open(context),
          topBar: Row(children: [
            Semantics(
                label: SetcraftBrand.name,
                image: true,
                child: const SetcraftMark(size: 34, color: mochiInk)),
            const Spacer(),
            TextButton(
                key: const ValueKey('onboarding-language'),
                onPressed: !_viewModel.ready ? null : _chooseLanguage,
                style: TextButton.styleFrom(
                    foregroundColor: mochiInk, minimumSize: const Size(44, 44)),
                child: Text(language.nativeName,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -.15))),
          ])),
    ));
  }

  Future<void> _chooseLanguage() => showModalBottomSheet<void>(
      sheetAnimationStyle: DSMotion.sheetStyle(context),
      context: context,
      backgroundColor: FitnessTheme.canvas,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
          child: SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .75,
              child: ListView(padding: const EdgeInsets.all(24), children: [
                for (final option in AppLanguage.values)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: OnboardingChoice(
                          title: option.nativeName,
                          selected: option == _viewModel.selectedLanguage,
                          onTap: () async {
                            await _viewModel.selectLanguage(option);
                            if (sheetContext.mounted) {
                              Navigator.pop(sheetContext);
                            }
                          })),
              ]))));
}
