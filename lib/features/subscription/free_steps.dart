import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/theme/fitness_theme.dart';
import '../notifications/services/notification_service.dart';
import '../onboarding/components/onboarding_scaffold.dart';
import 'creator_code_form.dart';
import 'pro_access.dart';
import 'subscription_service.dart';

/// Two short questions after "Continue free", once per account: training-day
/// reminders, then a creator code to keep for later. Pro members skip both.
class FreeStepsGate extends StatefulWidget {
  final SubscriptionService service;
  final Widget child;

  /// Asks the phone for permission and turns reminders on.
  final Future<void> Function()? enableReminders;
  const FreeStepsGate(
      {super.key,
      required this.service,
      required this.child,
      this.enableReminders});
  @override
  State<FreeStepsGate> createState() => _FreeStepsGateState();
}

class _FreeStepsGateState extends State<FreeStepsGate> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error, _saved;

  @override
  void initState() {
    super.initState();
    _code.addListener(_edited);
  }

  void _edited() => setState(() => _error = null);

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _reminders() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    String? problem;
    try {
      // The phone's own question has "Don't allow", so this step has only one
      // button (App Review 5.1.1). A slow network never holds the member here.
      await (widget.enableReminders ?? NotificationService.shared.enable)()
          .timeout(const Duration(seconds: 30));
    } catch (failure) {
      final denied = failure is StateError &&
          failure.message == NotificationService.permissionDenied;
      if (!denied && failure is! TimeoutException) {
        problem =
            'Could not turn on reminders. You can do it any time in Settings.';
      }
    }
    if (!mounted) return;
    _go(2);
    if (problem != null) {
      messenger?.showSnackBar(SnackBar(content: FitnessText(problem)));
    }
  }

  void _go(int step) {
    setState(() => FreeSteps.step = step);
    unawaited(FreeSteps.save(step));
  }

  Future<void> _save() async {
    if (_busy || _code.text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.saveCreatorCode(_code.text);
      if (mounted) {
        setState(() => _saved = widget.service.creatorCode?.code ?? _code.text);
      }
    } catch (failure) {
      if (mounted) {
        setState(() => _error = SubscriptionService.creatorCodeError(failure));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Nothing to ask when a code is already saved, when this account subscribed
  /// before, or when the server does not know creator codes.
  bool get _askCode {
    final code = widget.service.creatorCode;
    return _saved != null ||
        (code != null && code.canChange && code.code == null);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.service.access?.hasAccess == true) return widget.child;
    if (FreeSteps.step == 1) {
      return OnboardingScaffold(
          key: const ValueKey('free-reminders'),
          step: 1,
          showProgress: false,
          canPop: false,
          sectionLabel: '',
          title: 'Get a reminder on training days',
          subtitle:
              'I can tell you when a workout is waiting. You can change this any time in Settings',
          actionTitle: 'Continue',
          onContinue: _reminders,
          children: const [_ReminderPreview()]);
    }
    if (FreeSteps.step == 2 && _askCode) {
      final saved = _saved;
      return OnboardingScaffold(
          key: const ValueKey('free-creator-code'),
          step: 2,
          showProgress: false,
          canPop: false,
          sectionLabel: '',
          title: saved == null ? 'Have a creator code?' : 'Your code is saved',
          subtitle: saved == null
              ? 'Save it now and use it when you get Setcraft Pro'
              : 'It is ready when you go Pro',
          actionTitle: saved == null ? 'Save code' : 'Continue',
          loading: _busy,
          onContinue: saved != null
              ? () => _go(3)
              : _code.text.isEmpty || _busy
                  ? null
                  : _save,
          secondaryAction: saved != null
              ? null
              : TextButton(
                  key: const ValueKey('creator-code-skip'),
                  onPressed: _busy ? null : () => _go(3),
                  child: const FitnessText('I don’t have one',
                      style: TextStyle(fontSize: 15, color: Colors.white))),
          children: [
            if (saved == null)
              CreatorCodeField(
                  controller: _code,
                  enabled: !_busy,
                  error: _error,
                  onSubmitted: _save)
            else
              _SavedCode(saved),
            const SizedBox(height: 16),
            FitnessText(
                saved == null
                    ? 'No code? No worries. You can add one any time in Settings and use it when you get Setcraft Pro.'
                    : 'You can find it in Settings.',
                style: const TextStyle(
                    fontSize: 14, height: 1.45, color: FitnessTheme.muted)),
          ]);
    }
    return widget.child;
  }
}

class _SavedCode extends StatelessWidget {
  final String code;
  const _SavedCode(this.code);
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
          color: FitnessTheme.surface, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
            child: Text(code,
                key: const ValueKey('creator-code-saved'),
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    letterSpacing: .6))),
        const Icon(Icons.check_circle, size: 22, color: Colors.white),
      ]));
}

/// What a reminder looks like on the phone, in the words the server sends.
class _ReminderPreview extends StatelessWidget {
  const _ReminderPreview();
  @override
  Widget build(BuildContext context) => Container(
      key: const ValueKey('reminder-preview'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFF1C1C1E),
          borderRadius: BorderRadius.circular(20)),
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.asset('assets/branding/setcraft-icon.png',
                width: 38, height: 38, excludeFromSemantics: true)),
        const SizedBox(width: 12),
        const Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          FitnessText('Your session is waiting',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.2)),
          SizedBox(height: 2),
          FitnessText('Open your scheduled workout when you’re ready.',
              style: TextStyle(
                  fontSize: 13.5, height: 1.3, color: FitnessTheme.muted)),
        ])),
      ]));
}
