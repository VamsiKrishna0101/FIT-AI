import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/components/liquid_chrome_button.dart';
import '../../core/localization/fitness_copy.dart';
import '../../core/localization/fitness_text.dart';
import '../../core/theme/fitness_theme.dart';
import '../profile/views/settings_components.dart';
import 'subscription_service.dart';

/// One box for a creator code. Capital letters, no spaces, like the codes.
class CreatorCodeField extends StatelessWidget {
  final TextEditingController controller;
  final String? error;
  final bool enabled;
  final VoidCallback? onSubmitted;
  const CreatorCodeField(
      {super.key,
      required this.controller,
      this.error,
      this.enabled = true,
      this.onSubmitted});

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: color, width: .8));
    return TextField(
        key: const ValueKey('creator-code-field'),
        controller: controller,
        enabled: enabled,
        autocorrect: false,
        enableSuggestions: false,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => onSubmitted?.call(),
        inputFormatters: [
          LengthLimitingTextInputFormatter(64),
          TextInputFormatter.withFunction((old, value) {
            final text = value.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
            return text.length == value.text.length
                ? value.copyWith(text: text)
                : TextEditingValue(
                    text: text,
                    selection: TextSelection.collapsed(offset: text.length));
          }),
        ],
        style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            letterSpacing: .6,
            color: Colors.white),
        decoration: InputDecoration(
            hintText: fitnessText(context, 'Creator code'),
            hintStyle: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w400,
                letterSpacing: -.2,
                color: FitnessTheme.muted),
            errorText: error == null ? null : fitnessText(context, error!),
            errorMaxLines: 3,
            errorStyle: const TextStyle(
                fontSize: 13, height: 1.35, color: Color(0xFFE0B7B7)),
            filled: true,
            fillColor: FitnessTheme.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            border: border(const Color(0xFF303030)),
            enabledBorder: border(const Color(0xFF303030)),
            disabledBorder: border(const Color(0xFF303030)),
            focusedBorder: border(const Color(0xFFBDBDBD)),
            errorBorder: border(const Color(0xFF7A5A5A)),
            focusedErrorBorder: border(const Color(0xFFE0B7B7))));
  }
}

/// Settings → Creator code: add, change or remove the saved code.
class CreatorCodeView extends StatefulWidget {
  final SubscriptionService? service;
  const CreatorCodeView({super.key, this.service});
  @override
  State<CreatorCodeView> createState() => _CreatorCodeViewState();
}

class _CreatorCodeViewState extends State<CreatorCodeView> {
  late final service = widget.service ?? SubscriptionService.shared;
  late final _code =
      TextEditingController(text: service.creatorCode?.code ?? '');
  bool _busy = false;
  String? _error;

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

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      if (mounted) _code.text = service.creatorCode?.code ?? '';
    } catch (failure) {
      if (mounted) {
        setState(() => _error = SubscriptionService.creatorCodeError(failure));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = service.creatorCode;
    final code = saved?.code;
    final changed = _code.text.isNotEmpty && _code.text != code;
    final save = changed && !_busy
        ? () => _run(() => service.saveCreatorCode(_code.text))
        : null;
    return SettingsPage(title: 'Creator code', subtitle: '', children: [
      const FitnessText(
          'Got a code from a creator? Save it here and use it when you get Setcraft Pro.',
          style:
              TextStyle(fontSize: 15, height: 1.45, color: FitnessTheme.muted)),
      const SizedBox(height: 20),
      CreatorCodeField(
          controller: _code, enabled: !_busy, error: _error, onSubmitted: save),
      if (code != null && !changed && _error == null) ...[
        const SizedBox(height: 12),
        FitnessText(
            saved!.usable
                ? '{code} is ready when you go Pro.'
                : 'This code can’t be used right now. You can add another one.',
            key: const ValueKey('creator-code-status'),
            values: {'code': code},
            style: const TextStyle(
                fontSize: 13, height: 1.4, color: FitnessTheme.muted)),
      ],
      const SizedBox(height: 20),
      LiquidChromeButton(
          key: const ValueKey('creator-code-save'),
          title: 'Save code',
          loadingTitle: 'Saving',
          pill: true,
          solid: true,
          showArrow: false,
          isLoading: _busy,
          onPressed: save),
      if (code != null)
        TextButton(
            key: const ValueKey('creator-code-remove'),
            onPressed: _busy ? null : () => _run(service.removeCreatorCode),
            child: const FitnessText('Remove code',
                style: TextStyle(fontSize: 14, color: FitnessTheme.muted))),
    ]);
  }
}
