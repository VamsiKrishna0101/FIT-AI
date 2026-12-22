import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/fitness_copy.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../../subscription/pro_access.dart';
import '../models/guide_exercise_names.dart';
import '../models/workout_exercise_models.dart';
import '../models/workout_guide.dart';
import '../repositories/training_repository.dart';
import 'exercise_library_parts.dart';
import 'training_widgets.dart';

const guideMuted = Color(0xFFA6A6A6);

/// "Beginner · Gym · 3 days a week"
String guideLine(BuildContext context, WorkoutGuide guide) => [
      fitnessText(context, guide.levelName),
      fitnessText(context, guide.placeName),
      fitnessText(context, '{count} days a week',
          values: {'count': guide.dayCount}),
    ].join(' · ');

/// 1 = Monday. 1 January 2024 was a Monday.
String guideWeekday(BuildContext context, int day, [String format = 'EEE']) =>
    DateFormat(format, Localizations.localeOf(context).toString())
        .format(DateTime(2024, 1, day));

String guideExerciseName(BuildContext context, WorkoutExerciseModel exercise) =>
    (Localizations.localeOf(context).languageCode == 'en'
        ? guideExerciseNames[exercise.canonicalName ?? exercise.name]
        : null) ??
    exercise.displayName;

/// The server picks the demo; the muscle badge follows the same body style.
bool guideFemale(WorkoutExerciseModel exercise) {
  final female = exercise.mediaVariants?['female'];
  return female is Map &&
      female['posterUrl'] != null &&
      female['posterUrl'] == exercise.thumbnailUrl;
}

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
                        'These are the same for everyone. Want a plan made just for you?'),
                    style: const TextStyle(
                        fontSize: 13, height: 1.4, color: DSColors.muted))),
            const SizedBox(width: 16),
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

/// The guide that is running now, or a plain way in when pictures can't load.
class GuideCard extends StatelessWidget {
  final WorkoutGuide? active;
  final VoidCallback? onTap;
  const GuideCard({super.key, this.active, this.onTap});

  @override
  Widget build(BuildContext context) {
    final guide = active;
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
                          fitnessText(
                              context, guide?.title ?? 'Guided workouts'),
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.35)),
                      const SizedBox(height: 4),
                      Text(
                          guide == null
                              ? fitnessText(
                                  context, 'Ready-made weeks for gym and home')
                              : guideLine(context, guide),
                          style: const TextStyle(
                              fontSize: 13, height: 1.35, color: guideMuted)),
                    ])),
                const SizedBox(width: 12),
                const Icon(CupertinoIcons.chevron_right,
                    size: 13, color: DSColors.muted),
              ])),
          if (guide != null && proLocked()) ...[
            const Divider(
                height: 1, indent: 16, endIndent: 16, color: DSColors.border),
            const GuideProHint(padding: EdgeInsets.fromLTRB(16, 12, 12, 12)),
          ],
        ]));
  }
}

/// Draws its child so that white disappears into what is behind it. Posters
/// have wide white margins; this lets neighbours sit close without cutting. The
/// child must paint directly, without layers of its own.
class _OnWhite extends SingleChildRenderObjectWidget {
  const _OnWhite({required super.child});
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderOnWhite();
}

class _RenderOnWhite extends RenderProxyBox {
  @override
  void paint(PaintingContext context, Offset offset) {
    context.canvas
        .saveLayer(offset & size, Paint()..blendMode = BlendMode.multiply);
    super.paint(context, offset);
    context.canvas.restore();
  }
}

/// The demo's still picture. A few were exported on slightly grey paper, so
/// the lightest tones are lifted to the tile's white.
class _GuidePoster extends StatefulWidget {
  final WorkoutExerciseModel exercise;
  final double height;
  const _GuidePoster({required this.exercise, required this.height});
  @override
  State<_GuidePoster> createState() => _GuidePosterState();
}

class _GuidePosterState extends State<_GuidePoster>
    with SingleTickerProviderStateMixin {
  // Fades the picture itself. A fading widget around it would paint in a layer
  // of its own, out of reach of [_OnWhite].
  late final _fade = AnimationController(vsync: this, duration: DSMotion.fast);

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.exercise.thumbnailUrl?.trim() ?? '';
    final width = widget.height * 16 / 9;
    return SizedBox(
        width: width,
        height: widget.height,
        child: url.isEmpty
            ? null
            : Image(
                image: ResizeImage.resizeIfNeeded(
                    (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
                    null,
                    CachedNetworkImageProvider(url)),
                fit: BoxFit.contain,
                color: const Color(0xFF0A0A0A),
                colorBlendMode: BlendMode.colorDodge,
                opacity: _fade,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, sync) {
                  if (frame != null && _fade.isDismissed) {
                    if (sync || DSMotion.reduced(context)) {
                      _fade.value = 1;
                    } else {
                      _fade.forward();
                    }
                  }
                  return child;
                },
                errorBuilder: (_, __, ___) => const SizedBox.shrink()));
  }
}

/// Three exercises from the guide side by side on white.
class _GuideStrip extends StatelessWidget {
  final List<WorkoutExerciseModel> exercises;
  final double height;
  const _GuideStrip({required this.exercises, required this.height});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
      child: AnimatedContainer(
          duration: DSMotion.duration(context, DSMotion.regular),
          height: height,
          color: exercises.isEmpty ? DSColors.bgRaised : Colors.white,
          child: RepaintBoundary(
              child: ClipRect(child: LayoutBuilder(builder: (context, box) {
            // On a wide screen the pictures stay together in the middle.
            final span = box.maxWidth.clamp(0, 440).toDouble();
            final poster = height - 20;
            return Stack(children: [
              for (final (index, exercise) in exercises.indexed)
                Positioned(
                    top: 10,
                    left: box.maxWidth / 2 +
                        (index - (exercises.length - 1) / 2) * span * .32 -
                        poster * 8 / 9,
                    child: _OnWhite(
                        child:
                            _GuidePoster(exercise: exercise, height: poster))),
            ]);
          })))));
}

/// The seven days with the training days filled in.
class _GuideWeek extends StatelessWidget {
  final List<int> weekdays;
  const _GuideWeek(this.weekdays);
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
          child: Row(children: [
        for (var day = 1; day <= 7; day++)
          Container(
              width: 28,
              height: 28,
              margin: const EdgeInsetsDirectional.only(end: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: weekdays.contains(day)
                      ? Colors.white
                      : const Color(0xFF2D2D2D)),
              child: Text(guideWeekday(context, day, 'EEEEE'),
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: weekdays.contains(day)
                          ? Colors.black
                          : const Color(0xFF8A8A8A)))),
      ]));
}

/// A guide as a picture card. [detail] brings the pictures once it is loaded.
class GuideTile extends StatelessWidget {
  final WorkoutGuide guide;
  final WorkoutGuide? detail;
  final bool compact, inPlan;
  final VoidCallback? onTap;
  const GuideTile(
      {super.key,
      required this.guide,
      this.detail,
      this.compact = false,
      this.inPlan = false,
      this.onTap});

  @override
  Widget build(BuildContext context) {
    final line =
        TextStyle(fontSize: compact ? 13 : 14, height: 1.35, color: guideMuted);
    return TrainingSurface(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _GuideStrip(
              exercises: detail?.cover ?? const [],
              height: compact ? 112 : 124),
          Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(14, 12, 14, 14)
                  : const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(
                              // Next to the gym week on Train, so it says where.
                              fitnessText(
                                  context,
                                  compact &&
                                          guide.place == 'HOME' &&
                                          guide.dayCount == 3
                                      ? 'Chest, back and legs at home'
                                      : guide.title),
                              maxLines: compact ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: compact ? 17 : 20,
                                  height: 1.2,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: compact ? -.35 : -.5))),
                      if (inPlan) ...[
                        const SizedBox(width: 10),
                        const _InPlan(),
                      ],
                    ]),
                    const SizedBox(height: 4),
                    if (compact)
                      Text(guideLine(context, guide),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: line)
                    else ...[
                      Text(
                          [
                            fitnessText(context, '{count} days a week',
                                values: {'count': guide.dayCount}),
                            fitnessText(context, '{minutes} min', values: {
                              'minutes': guide.minMinutes == guide.maxMinutes
                                  ? guide.minMinutes
                                  : '${guide.minMinutes}–${guide.maxMinutes}'
                            }),
                          ].join(' · '),
                          style: line),
                      if (guide.place != 'GYM')
                        Text(
                            guide.equipment
                                .map((item) => fitnessText(context, item))
                                .join(' · '),
                            style: line),
                      const SizedBox(height: 14),
                      _GuideWeek(guide.weekdays),
                    ],
                  ])),
        ]));
  }
}

class _InPlan extends StatelessWidget {
  const _InPlan();
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(99)),
      child: Text(fitnessText(context, 'In your plan'),
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: -.1,
              color: Colors.black)));
}

/// Train's way into the guides: a few to swipe through, and all of them.
class GuideShelf extends StatefulWidget {
  final Future<void> Function()? onSeeAll;
  final void Function(WorkoutGuide guide)? onOpen;
  const GuideShelf({super.key, this.onSeeAll, this.onOpen});
  @override
  State<GuideShelf> createState() => _GuideShelfState();
}

class _GuideShelfState extends State<GuideShelf> {
  // Enough to draw a card while its pictures load.
  static final _featured = [
    for (final (level, place, days) in const [
      ('BEGINNER', 'GYM', 3),
      ('BEGINNER', 'HOME', 3),
      ('INTERMEDIATE', 'GYM', 5),
    ])
      WorkoutGuide({
        'id': '$level-$place-$days'.toLowerCase(),
        'level': level,
        'place': place,
        'dayCount': days,
      })
  ];
  final _details = <String, WorkoutGuide>{};
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await Future.wait(_featured.map((guide) async {
      try {
        final detail = await TrainingRepository.shared.guide(guide.id);
        if (mounted) setState(() => _details[guide.id] = detail);
      } catch (_) {/* The plain card below still opens the list. */}
    }));
    if (mounted) setState(() => _failed = _details.isEmpty);
  }

  Future<void> _seeAll() async {
    await widget.onSeeAll!();
    if (mounted && _failed) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final seeAll = widget.onSeeAll == null ? null : _seeAll;
    if (_failed) return GuideCard(onTap: seeAll);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text(fitnessText(context, 'Guided workouts'),
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.45))),
        TextButton(
            key: const ValueKey('guides-see-all'),
            onPressed: seeAll,
            style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB4B4B4),
                minimumSize: const Size(0, 44),
                padding: const EdgeInsetsDirectional.only(start: 12)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(fitnessText(context, 'See all'),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
              const SizedBox(width: 6),
              const Icon(CupertinoIcons.chevron_right, size: 12),
            ])),
      ]),
      const SizedBox(height: 4),
      // The cards run to the edge of the screen, past the page margin.
      SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          child: Row(children: [
            for (final (index, guide) in _featured.indexed)
              Padding(
                  padding:
                      EdgeInsetsDirectional.only(start: index == 0 ? 0 : 12),
                  child: SizedBox(
                      width: 296,
                      child: GuideTile(
                          key: ValueKey('guide-shelf-${guide.id}'),
                          guide: guide,
                          detail: _details[guide.id],
                          compact: true,
                          onTap: widget.onOpen == null
                              ? null
                              : () => widget
                                  .onOpen!(_details[guide.id] ?? guide)))),
          ])),
    ]);
  }
}

/// A white pill for the chosen level, plain text for the rest.
class GuideLevels extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const GuideLevels({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Material(
      color: DSColors.bgCard,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
          padding: const EdgeInsets.all(4),
          child: Row(children: [
            for (final option in WorkoutGuide.levelNames.entries)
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
            borderRadius: BorderRadius.circular(11),
            child: AnimatedContainer(
                duration: DSMotion.duration(context, DSMotion.selection),
                height: 40,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                    color: selected ? Colors.white : const Color(0x00FFFFFF),
                    borderRadius: BorderRadius.circular(11)),
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(fitnessText(context, label),
                        maxLines: 1,
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            letterSpacing: -.15,
                            color: selected ? Colors.black : guideMuted))))));
  }
}

class GuidePlaces extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const GuidePlaces({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final option in WorkoutGuide.placeNames.entries)
          _chip(context, option.key, option.value),
      ]);

  Widget _chip(BuildContext context, String key, String label) {
    final selected = key == value;
    return Semantics(
        button: true,
        selected: selected,
        child: InkWell(
            key: ValueKey('guide-${key.toLowerCase()}'),
            onTap: () => onChanged(key),
            borderRadius: BorderRadius.circular(99),
            child: AnimatedContainer(
                duration: DSMotion.duration(context, DSMotion.selection),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                decoration: BoxDecoration(
                    border: Border.all(
                        color:
                            selected ? Colors.white : const Color(0x29FFFFFF)),
                    borderRadius: BorderRadius.circular(99)),
                child: Text(fitnessText(context, label),
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -.15,
                        color: selected
                            ? Colors.white
                            : const Color(0xFFB4B4B4))))));
  }
}

/// One exercise of the day: a real picture, the muscle it works, sets and reps.
class GuideExerciseRow extends StatelessWidget {
  final TodayPlanItemModel item;
  final VoidCallback onTap;
  const GuideExerciseRow({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final exercise = item.exercise;
    final muscle = libraryMuscleOf(exercise);
    final reps = item.targetReps.replaceAll('-', '–');
    return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4.5),
            child: Row(children: [
              ExcludeSemantics(
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                          width: 122,
                          height: 70,
                          color: Colors.white,
                          child: Stack(clipBehavior: Clip.none, children: [
                            Positioned(
                                top: 2,
                                left: -9,
                                child: _GuidePoster(
                                    exercise: exercise, height: 66)),
                            if (muscle != null)
                              Positioned(
                                  right: 5,
                                  bottom: 5,
                                  child: Container(
                                      width: 28,
                                      height: 28,
                                      clipBehavior: Clip.antiAlias,
                                      decoration: BoxDecoration(
                                          color: Colors.black,
                                          borderRadius:
                                              BorderRadius.circular(9)),
                                      // Closer in than the library's tiles, so
                                      // the muscle still reads this small.
                                      child: Transform.scale(
                                          scale: 1.35,
                                          // Thighs and glutes sit at the top of theirs.
                                          alignment: const {
                                            'quads',
                                            'hamstrings',
                                            'glutes'
                                          }.contains(muscle.id)
                                              ? Alignment.topCenter
                                              : Alignment.center,
                                          child: MuscleArt(
                                              muscle: muscle,
                                              female: guideFemale(exercise))))),
                          ])))),
              const SizedBox(width: 14),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(guideExerciseName(context, exercise),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 16,
                            height: 1.2,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -.35)),
                    const SizedBox(height: 4),
                    Text(
                        fitnessText(context, '{sets} sets · {reps} reps',
                            values: {'sets': item.targetSets, 'reps': reps}),
                        style:
                            const TextStyle(fontSize: 14, color: guideMuted)),
                  ])),
              const SizedBox(width: 10),
              const Icon(CupertinoIcons.chevron_right,
                  size: 13, color: DSColors.muted),
            ])));
  }
}

/// The page's one main action.
class GuideButton extends StatelessWidget {
  final String label;
  final bool busy;
  final VoidCallback? onPressed;
  const GuideButton(
      {super.key, required this.label, this.busy = false, this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
          onPressed: busy ? null : onPressed,
          style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
              disabledBackgroundColor: const Color(0xFF303030),
              disabledForegroundColor: DSColors.muted,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17))),
          child: busy
              ? const CupertinoActivityIndicator(color: Colors.white70)
              : Text(label,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.25))));
}
