import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/localization/fitness_copy.dart';
import '../../../core/theme/ds_colors.dart';
import '../../subscription/pro_access.dart';
import '../models/workout_guide.dart';
import 'training_widgets.dart';

/// A quiet reminder that guides are basic. Pro members never see it.
class GuideProHint extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  const GuideProHint({super.key, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) => !proLocked()
      ? const SizedBox.shrink()
      : Padding(
          padding: padding,
          child: Row(key: const ValueKey('guide-pro-hint'), children: [
            Expanded(
                child: Text(
                    fitnessText(context,
                        'This is a basic guide, the same for everyone. Want a plan made just for you?'),
                    style: const TextStyle(
                        fontSize: 12, height: 1.45, color: DSColors.muted))),
            const SizedBox(width: 12),
            FilledButton(
                key: const ValueKey('guide-try-pro'),
                onPressed: () => showProSheet(context, ProFeature.plan),
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: const StadiumBorder()),
                child: Text(fitnessText(context, 'Try Pro'),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600))),
          ]));
}

/// Train's entry to the guides, and the one that is running now.
class GuideCard extends StatelessWidget {
  final WorkoutGuide? active;
  final VoidCallback? onTap;
  const GuideCard({super.key, this.active, this.onTap});

  @override
  Widget build(BuildContext context) {
    String copy(String text, {Map<String, Object> values = const {}}) =>
        fitnessText(context, text, values: values);
    final guide = active;
    final subtitle = guide == null
        ? copy('Ready-made weeks for gym and home')
        : [
            copy('{count} days a week', values: {'count': guide.dayCount}),
            copy('Repeats every week'),
          ].join(' · ');
    return TrainingSurface(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(
                          guide == null
                              ? copy('Workout guides')
                              : '${copy(guide.levelName)} · ${copy(guide.placeName)}',
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 5),
                      Text(subtitle,
                          style: const TextStyle(
                              fontSize: 11,
                              height: 1.4,
                              color: DSColors.muted)),
                    ])),
                const SizedBox(width: 12),
                const Icon(CupertinoIcons.chevron_right,
                    size: 12, color: DSColors.muted),
              ])),
          if (guide != null && proLocked()) ...[
            const Divider(
                height: 1, indent: 16, endIndent: 16, color: DSColors.border),
            const GuideProHint(padding: EdgeInsets.fromLTRB(16, 12, 12, 12)),
          ],
        ]));
  }
}

/// A white pill for the chosen option, plain text for the rest.
class GuideChoice extends StatelessWidget {
  final Map<String, String> options;
  final String value;
  final ValueChanged<String> onChanged;
  const GuideChoice(
      {super.key,
      required this.options,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) => Material(
      color: DSColors.bgCard,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(children: [
            for (final option in options.entries)
              Expanded(child: _option(context, option.key, option.value)),
          ])));

  Widget _option(BuildContext context, String key, String label) {
    final selected = key == value;
    return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
            key: ValueKey('guide-${key.toLowerCase()}'),
            onTap: () => onChanged(key),
            borderRadius: BorderRadius.circular(12),
            child: Container(
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                    color: selected ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(12)),
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(fitnessText(context, label),
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color:
                                selected ? Colors.black : DSColors.muted))))));
  }
}
