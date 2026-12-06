import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/views/auth_view.dart';
import '../../features/onboarding/views/onboarding_view.dart';
import '../../features/profile/repositories/settings_repository.dart';
import '../branding/setcraft_brand.dart';
import '../branding/setcraft_launch_screen.dart';
import '../cache/cache_scope.dart';
import '../components/liquid_chrome_button.dart';
import '../localization/fitness_text.dart';
import '../network/api_client.dart';
import '../storage/secure_session_store.dart';
import '../theme/fitness_theme.dart';
import 'onboarding_page_route.dart';

/// Sign-in can outlive the profile after a data reset. Check the server before
/// opening personalized features, including the adult-only photo review.
class ProfileSetupGate extends StatefulWidget {
  final Widget child;
  final Future<bool> Function()? checkProfile;

  /// Signs out before the login form opens; defaults to the full sign-out.
  final Future<void> Function()? signOut;
  final Widget? setup;
  const ProfileSetupGate(
      {super.key,
      required this.child,
      this.checkProfile,
      this.signOut,
      this.setup});

  @override
  State<ProfileSetupGate> createState() => _ProfileSetupGateState();
}

enum _Problem { sessionEnded, offline, unavailable }

class _ProfileSetupGateState extends State<ProfileSetupGate> {
  bool? _hasProfile;
  _Problem? _problem;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    final owner = await CacheScope.userId();
    try {
      final exists =
          await (widget.checkProfile ?? AuthRepository().hasProfile)();
      if (mounted && await CacheScope.userId() == owner && mounted) {
        setState(() {
          _hasProfile = exists;
          _problem = null;
        });
      }
    } catch (error) {
      if (mounted && await CacheScope.userId() == owner && mounted) {
        setState(() => _problem = _problemFor(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Never show raw server text such as "Invalid or expired token".
  static _Problem _problemFor(Object error) {
    if (ApiClient.endedSession(error)) return _Problem.sessionEnded;
    if (error is DioException &&
        (error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            error.type == DioExceptionType.receiveTimeout ||
            error.type == DioExceptionType.sendTimeout)) {
      return _Problem.offline;
    }
    return _Problem.unavailable;
  }

  /// Log in: sign out of the dead session and open the login form.
  Future<void> _logIn() async {
    setState(() => _busy = true);
    try {
      // Push cleanup goes over the network; a slow connection must not keep
      // the member waiting on this screen.
      await (widget.signOut ?? SettingsRepository().signOut)()
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      try {
        await SecureSessionStore.shared.clear();
      } catch (_) {
        // Logging in replaces any credentials left on the device.
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        AppPageRoute<void>(page: const AuthView(initialSignIn: true)),
        (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final problem = _problem;
    if (problem != null) {
      return _ProblemView(
          problem: problem, busy: _busy, onRetry: _load, onSignIn: _logIn);
    }
    return switch (_hasProfile) {
      true => widget.child,
      false => widget.setup ?? const OnboardingView(),
      null => const SetcraftLaunchScreen(),
    };
  }
}

class _ProblemView extends StatelessWidget {
  final _Problem problem;
  final bool busy;
  final VoidCallback onRetry, onSignIn;
  const _ProblemView(
      {required this.problem,
      required this.busy,
      required this.onRetry,
      required this.onSignIn});

  @override
  Widget build(BuildContext context) {
    final ended = problem == _Problem.sessionEnded;
    final (icon, title, body) = switch (problem) {
      _Problem.sessionEnded => (
          Icons.lock_outline_rounded,
          'Please log in again',
          'Your session has ended. Log in to pick up where you left off.'
        ),
      _Problem.offline => (
          Icons.wifi_off_rounded,
          'Could not load your profile',
          'Could not reach Setcraft. Check your connection and try again.'
        ),
      _Problem.unavailable => (
          Icons.cloud_off_rounded,
          'Could not load your profile',
          'Please try again in a moment.'
        ),
    };
    return FitnessTheme(
        child: Scaffold(
            key: const ValueKey('profile-problem'),
            backgroundColor: Colors.black,
            body: SafeArea(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Padding(
                                  padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
                                  child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: SetcraftWordmark())),
                              Expanded(
                                  child: Center(
                                      child: SingleChildScrollView(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 32, vertical: 24),
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                    width: 64,
                                                    height: 64,
                                                    decoration: BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: const Color(
                                                            0x14FFFFFF),
                                                        border: Border.all(
                                                            color: const Color(
                                                                0x33FFFFFF))),
                                                    child: Icon(icon,
                                                        size: 28,
                                                        color: FitnessTheme
                                                            .silver)),
                                                const SizedBox(height: 22),
                                                FitnessText(title,
                                                    key: const ValueKey(
                                                        'profile-problem-title'),
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                        fontSize: 22,
                                                        height: 1.2,
                                                        letterSpacing: -.5,
                                                        fontWeight:
                                                            FontWeight.w700)),
                                                const SizedBox(height: 10),
                                                FitnessText(body,
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                        fontSize: 14,
                                                        height: 1.45,
                                                        color: FitnessTheme
                                                            .muted)),
                                              ])))),
                              Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(24, 0, 24, 12),
                                  child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        LiquidChromeButton(
                                            key: const ValueKey(
                                                'profile-problem-action'),
                                            title:
                                                ended ? 'Log in' : 'Try again',
                                            pill: true,
                                            solid: true,
                                            showArrow: false,
                                            isLoading: busy,
                                            onPressed: busy
                                                ? null
                                                : ended
                                                    ? onSignIn
                                                    : onRetry),
                                        // A way out if retrying keeps failing.
                                        if (!ended)
                                          TextButton(
                                              key: const ValueKey(
                                                  'profile-problem-log-in'),
                                              style: TextButton.styleFrom(
                                                  foregroundColor:
                                                      FitnessTheme.muted,
                                                  minimumSize:
                                                      const Size(44, 44)),
                                              onPressed: busy ? null : onSignIn,
                                              child: const FitnessText('Log in',
                                                  style:
                                                      TextStyle(fontSize: 13))),
                                      ])),
                            ]))))));
  }
}
