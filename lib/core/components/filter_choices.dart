import 'package:flutter/material.dart';
import '../theme/ds_motion.dart';
import '../theme/fitness_theme.dart';

class FilterChoice {
  const FilterChoice(this.value, this.label, {this.key});
  final String value, label;
  final Key? key;
}

/// One titled group of pills. Every option is visible, so choosing is one tap.
class FilterChoices extends StatelessWidget {
  const FilterChoices(
      {super.key,
      required this.title,
      required this.value,
      required this.options,
      required this.onChanged,
      this.loading = false});
  final String title, value;
  final List<FilterChoice> options;
  final ValueChanged<String> onChanged;
  final bool loading;

  Widget _pill(BuildContext context, FilterChoice option) {
    final selected = option.value == value;
    final radius = BorderRadius.circular(22);
    return Semantics(
        button: true,
        selected: selected,
        child: AnimatedContainer(
            duration: DSMotion.duration(context, DSMotion.selection),
            curve: DSMotion.standard,
            decoration: BoxDecoration(
                color: selected ? FitnessTheme.silver : FitnessTheme.surface,
                borderRadius: radius,
                border: Border.all(
                    color: selected ? FitnessTheme.silver : FitnessTheme.line,
                    width: .7)),
            child: Material(
                color: Colors.transparent,
                borderRadius: radius,
                child: InkWell(
                    key: option.key,
                    borderRadius: radius,
                    onTap: () => onChanged(option.value),
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 42),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 11),
                            child: Center(
                                widthFactor: 1,
                                heightFactor: 1,
                                child: Text(option.label,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 13,
                                        height: 1.3,
                                        fontWeight: FontWeight.w500,
                                        color: selected
                                            ? FitnessTheme.canvas
                                            : FitnessTheme.silver)))))))));
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title,
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: FitnessTheme.silver)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final option in options) _pill(context, option),
          if (loading)
            for (final width in const [92.0, 76.0, 108.0, 84.0, 98.0])
              Container(
                  width: width,
                  height: 42,
                  decoration: BoxDecoration(
                      color: FitnessTheme.surface,
                      borderRadius: BorderRadius.circular(22))),
        ]),
      ]);
}

/// Shared frame for filter sheets: title, close, scrolling body, fixed actions.
class FilterSheetFrame extends StatelessWidget {
  const FilterSheetFrame(
      {super.key,
      required this.title,
      required this.applyLabel,
      required this.resetLabel,
      required this.onApply,
      required this.onReset,
      required this.children});
  final String title, applyLabel, resetLabel;
  final VoidCallback onApply;
  final VoidCallback? onReset;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FitnessTheme(
          child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .88),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                    padding:
                        const EdgeInsetsDirectional.only(start: 18, end: 8),
                    child: Row(children: [
                      Expanded(
                          child: Text(title,
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: -.5))),
                      CloseButton(onPressed: () => Navigator.pop(context)),
                    ])),
                Flexible(
                    child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final (index, child)
                                  in children.indexed) ...[
                                if (index > 0) const SizedBox(height: 26),
                                child,
                              ]
                            ]))),
                const Divider(height: .7, color: FitnessTheme.line),
                Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 6),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FilledButton(
                              onPressed: onApply,
                              style: FilledButton.styleFrom(
                                  backgroundColor: FitnessTheme.silver,
                                  foregroundColor: FitnessTheme.canvas,
                                  minimumSize: const Size(double.infinity, 50),
                                  padding: const EdgeInsets.all(14),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14))),
                              child: Text(applyLabel,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.3,
                                      fontWeight: FontWeight.w600))),
                          TextButton(
                              onPressed: onReset,
                              style: TextButton.styleFrom(
                                  foregroundColor: FitnessTheme.muted),
                              child: Text(resetLabel,
                                  style: const TextStyle(fontSize: 12))),
                        ])),
              ]),
        ),
      ));
}
