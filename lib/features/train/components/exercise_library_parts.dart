import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/cache/cache_scope.dart';
import '../../../core/storage/local_cache.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../models/exercise_library_copy.dart';
import '../models/workout_exercise_models.dart';
import 'exercise_muscle_map.dart';
import 'graphite_anatomy.dart';

/// One tile of the library's muscle grid. [id] is what the server filters on
/// (`muscle=`); [regions] are the anatomy atlas regions lit on its art.
class LibraryMuscle {
  final String id, label;
  final bool back;
  final Set<String> regions;
  final Rect crop;
  const LibraryMuscle(this.id, this.label, this.back, this.regions, this.crop);
}

const _frontUpper = Rect.fromLTWH(125, 70, 300, 300);
const _frontLegs = Rect.fromLTWH(125, 370, 300, 300);
const _backUpper = Rect.fromLTWH(598, 70, 300, 300);
const _backHips = Rect.fromLTWH(598, 300, 300, 300);
const _backLegs = Rect.fromLTWH(598, 380, 300, 300);

const libraryMuscles = <LibraryMuscle>[
  LibraryMuscle('chest', 'Chest', false, {'chest'}, _frontUpper),
  LibraryMuscle('back', 'Back', true, {'upper_back', 'lower_back'}, _backUpper),
  LibraryMuscle('lats', 'Lats', true, {'lats'}, _backUpper),
  LibraryMuscle('shoulders', 'Shoulders', false, {'shoulders'}, _frontUpper),
  LibraryMuscle('biceps', 'Biceps', false, {'biceps'}, _frontUpper),
  LibraryMuscle('triceps', 'Triceps', true, {'triceps'}, _backUpper),
  LibraryMuscle('forearms', 'Forearms', false, {'forearms'}, _frontUpper),
  LibraryMuscle('abs', 'Abs', false, {'core'}, _frontUpper),
  LibraryMuscle('quads', 'Quads', false, {'quads'}, _frontLegs),
  LibraryMuscle('hamstrings', 'Hamstrings', true, {'hamstrings'}, _backLegs),
  LibraryMuscle('glutes', 'Glutes', true, {'glutes'}, _backHips),
  LibraryMuscle('calves', 'Calves', true, {'calves'}, _backLegs),
];

LibraryMuscle? libraryMuscleById(String? id) {
  for (final muscle in libraryMuscles) {
    if (muscle.id == id) return muscle;
  }
  return null;
}

// Keep in step with LIBRARY_MUSCLES in backend/modules/workout/exercise_catalog.ts.
const _muscleTargets = <String, List<String>>{
  'chest': ['pectorals'],
  'back': ['upper back', 'spinal erectors'],
  'lats': ['lats'],
  'shoulders': ['delts', 'shoulders'],
  'biceps': ['biceps'],
  'triceps': ['triceps'],
  'forearms': ['forearms'],
  'abs': ['abdominals', 'abdominal', 'abdominales', 'obliques'],
  'quads': ['quadriceps', 'adductors'],
  'hamstrings': ['hamstrings'],
  'glutes': ['glutes', 'abductors'],
  'calves': ['calves'],
};
const _regionMuscle = {
  'chest': 'chest',
  'upper_back': 'back',
  'lower_back': 'back',
  'lats': 'lats',
  'shoulders': 'shoulders',
  'biceps': 'biceps',
  'triceps': 'triceps',
  'forearms': 'forearms',
  'core': 'abs',
  'quads': 'quads',
  'hamstrings': 'hamstrings',
  'glutes': 'glutes',
  'calves': 'calves',
};

/// The muscle tile an exercise belongs to, from its catalogue target muscle.
LibraryMuscle? libraryMuscleOf(WorkoutExerciseModel exercise) {
  final target = exercise.target.trim().toLowerCase();
  for (final entry in _muscleTargets.entries) {
    if (entry.value.contains(target)) return libraryMuscleById(entry.key);
  }
  for (final tag in [exercise.target, exercise.muscleGroup ?? '', exercise.bodyPart]) {
    final regions = exerciseMuscleIds([tag]);
    for (final region in regions) {
      final muscle = libraryMuscleById(_regionMuscle[region]);
      if (muscle != null) return muscle;
    }
  }
  return null;
}

/// The equipment chips; each groups several catalogue equipment names.
/// Keep in step with LIBRARY_GEAR in the backend.
class LibraryGear {
  final String id, label;
  final List<String> names;
  const LibraryGear(this.id, this.label, this.names);
  bool matches(WorkoutExerciseModel exercise) =>
      names.contains(exercise.equipment.trim().toLowerCase());
}

const libraryGear = <LibraryGear>[
  LibraryGear('barbell', 'Barbell', ['barbell', 'ez barbell', 'trap bar']),
  LibraryGear('dumbbell', 'Dumbbell', ['dumbbell']),
  LibraryGear('machine', 'Machine', [
    'leverage machine',
    'smith machine',
    'resistance machine',
    'sled machine',
    'assisted machine'
  ]),
  LibraryGear('cable', 'Cable', ['cable', 'rope']),
  LibraryGear('bodyweight', 'Bodyweight',
      ['body weight', 'weighted', 'suspension trainer', 'pull-up bar']),
  LibraryGear('band', 'Band', ['band']),
  LibraryGear('kettlebell', 'Kettlebell', ['kettlebell']),
];

LibraryGear? libraryGearById(String? id) {
  for (final gear in libraryGear) {
    if (gear.id == id) return gear;
  }
  return null;
}

/// The last exercises this account opened or added, newest first.
class ExerciseRecents {
  static const _limit = 8;
  static Future<String> _key() async =>
      'exercise_recent_v1:${await CacheScope.userId()}';

  static Future<List<WorkoutExerciseModel>> load() async {
    try {
      final json = await LocalCache.shared.getJson(await _key());
      return [
        for (final item in (json?['items'] as List? ?? const []))
          WorkoutExerciseModel.fromJson(Map<String, dynamic>.from(item as Map))
      ];
    } catch (_) {
      return const [];
    }
  }

  static Future<List<WorkoutExerciseModel>> add(
      Iterable<WorkoutExerciseModel> exercises) async {
    final current = await load();
    final ids = exercises.map((e) => e.id).toSet();
    final next = [
      ...exercises.toList().reversed,
      ...current.where((e) => !ids.contains(e.id))
    ].take(_limit).toList();
    try {
      await LocalCache.shared.saveJson(
          await _key(), {'items': next.map((e) => e.toJson()).toList()});
    } catch (_) {/* Recents are a convenience only. */}
    return next;
  }
}

const _card = Color(0xFF202020);
const _raised = Color(0xFF0B0B0B);

/// Section title used across Today: 17 w500 with a quiet trailing note.
class LibrarySectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  const LibrarySectionTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 12),
      child: Row(children: [
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -.3,
                    color: Colors.white))),
        if (trailing != null)
          Text(trailing!,
              style: const TextStyle(fontSize: 13, color: DSColors.muted)),
      ]));
}

/// Pre-drawn muscle art. Painting the full 1024 × 1536 atlas with a blur for
/// every tile and badge made scrolling stutter, so each muscle is drawn once
/// into a small square image and that image is reused everywhere.
class MuscleArtCache {
  static const _size = 240;
  static Future<ui.Image>? _atlas;
  static final _pending = <String, Future<ui.Image?>>{};
  static final ready = <String, ui.Image>{};

  /// Draws every tile's art ahead of time so the grid appears complete.
  static void warm(bool female) {
    for (final muscle in libraryMuscles) {
      image(muscle, female);
    }
  }

  static String key(LibraryMuscle muscle, bool female) =>
      '${muscle.id}:${female ? 'f' : 'm'}';

  static Future<ui.Image> _loadAtlas() async {
    final data = await rootBundle.load(graphiteAnatomyAsset);
    final codec =
        await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<ui.Image?> image(LibraryMuscle muscle, bool female) {
    final id = key(muscle, female);
    return _pending[id] ??= () async {
      try {
        final atlas = await (_atlas ??= _loadAtlas());
        final recorder = ui.PictureRecorder();
        _paint(Canvas(recorder), atlas, muscle, female);
        final picture = recorder.endRecording();
        final image = await picture.toImage(_size, _size);
        picture.dispose();
        return ready[id] = image;
      } catch (_) {
        _pending.remove(id);
        return null;
      }
    }();
  }

  static ColorFilter _level(double scale, double lift) => ColorFilter.matrix([
        scale, 0, 0, 0, lift, //
        0, scale, 0, 0, lift,
        0, 0, scale, 0, lift,
        0, 0, 0, 1, 0,
      ]);

  static void _paint(
      Canvas canvas, ui.Image atlas, LibraryMuscle muscle, bool female) {
    // The female figures sit lower in the atlas and are drawn a little
    // smaller, so their crop moves down and tightens.
    final box = female
        ? Rect.fromCenter(
            center: muscle.crop.center + const Offset(0, 745),
            width: muscle.crop.width * .86,
            height: muscle.crop.height * .86)
        : muscle.crop;
    final scale = _size / box.width;
    canvas.scale(scale);
    canvas.translate(-box.left, -box.top);
    final src =
        Rect.fromLTWH(0, 0, atlas.width.toDouble(), atlas.height.toDouble());
    const dest = Rect.fromLTWH(0, 0, 1024, 1536);
    canvas.drawImageRect(
        atlas,
        src,
        dest,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = _level(.42, 0));
    final paths = graphiteMusclePaths(female: female, back: muscle.back);
    final mask = Path();
    for (final id in muscle.regions) {
      for (final path in paths[id] ?? const <Path>[]) {
        mask.addPath(path, Offset.zero);
      }
    }
    canvas.drawPath(
        mask,
        Paint()
          ..color = Colors.white.withValues(alpha: .3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
    canvas.save();
    canvas.clipPath(mask);
    canvas.drawImageRect(
        atlas,
        src,
        dest,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = _level(1.9, 18));
    // The atlas draws black shorts over the glutes; lift them so they read.
    if (muscle.regions.contains('glutes')) {
      canvas.drawPath(
          mask,
          Paint()
            ..blendMode = BlendMode.screen
            ..color = Colors.white.withValues(alpha: .2));
    }
    canvas.restore();
  }
}

/// One muscle's pre-drawn art, covering its box.
class MuscleArt extends StatefulWidget {
  final LibraryMuscle muscle;
  final bool female;
  const MuscleArt({super.key, required this.muscle, this.female = false});
  @override
  State<MuscleArt> createState() => _MuscleArtState();
}

class _MuscleArtState extends State<MuscleArt> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(MuscleArt old) {
    super.didUpdateWidget(old);
    if (old.muscle != widget.muscle || old.female != widget.female) _resolve();
  }

  void _resolve() {
    final muscle = widget.muscle, female = widget.female;
    _image = MuscleArtCache.ready[MuscleArtCache.key(muscle, female)];
    if (_image != null) return;
    MuscleArtCache.image(muscle, female).then((image) {
      if (mounted &&
          image != null &&
          widget.muscle == muscle &&
          widget.female == female) {
        setState(() => _image = image);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _image == null
      ? const SizedBox.expand()
      : RawImage(
          image: _image,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          width: double.infinity,
          height: double.infinity);
}

class MuscleTile extends StatelessWidget {
  final LibraryMuscle muscle;
  final int? count;
  final bool female;
  final VoidCallback? onTap;
  const MuscleTile(
      {super.key,
      required this.muscle,
      required this.count,
      this.female = false,
      this.onTap});

  static double extent(BuildContext context, double width) {
    final text = MediaQuery.textScalerOf(context);
    return 8 + width * .72 + 8 + text.scale(13.5) * 1.3 + text.scale(11) * 1.35 + 12;
  }

  @override
  Widget build(BuildContext context) {
    final label = exerciseLibraryText(context, muscle.label);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: _card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: DSColors.border, width: .7)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            child: LayoutBuilder(
                builder: (context, box) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: ColoredBox(
                                  color: _raised,
                                  child: SizedBox(
                                      height: (box.maxWidth + 16) * .72,
                                      width: double.infinity,
                                      child: MuscleArt(
                                          muscle: muscle, female: female)))),
                          const SizedBox(height: 8),
                          Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.3,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white))),
                          Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: Text(
                                  count == null
                                      ? ''
                                      : exerciseLibraryText(
                                          context, '{count} exercises',
                                          values: {'count': count!}),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 11,
                                      height: 1.35,
                                      color: DSColors.muted))),
                        ])),
          ),
        ),
      ),
    );
  }
}

/// The real demo poster on its white canvas.
class _Poster extends StatelessWidget {
  final WorkoutExerciseModel exercise;
  final double width;
  const _Poster({required this.exercise, required this.width});
  @override
  Widget build(BuildContext context) {
    final url = exercise.thumbnailUrl?.trim() ?? '';
    const fallback = ColoredBox(color: Color(0xFF2A2A2A));
    if (url.isEmpty) return fallback;
    // Decode near display size (posters are 960 × 540) and skip fade-ins:
    // during a fast scroll every fading poster repaints each frame.
    final pixels = (width * MediaQuery.devicePixelRatioOf(context))
        .clamp(48, 420)
        .ceil();
    return ColoredBox(
        color: Colors.white,
        child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.contain,
            memCacheWidth: pixels,
            fadeInDuration: Duration.zero,
            fadeOutDuration: Duration.zero,
            placeholderFadeInDuration: Duration.zero,
            filterQuality: FilterQuality.low,
            placeholder: (_, __) => fallback,
            errorWidget: (_, __, ___) => fallback));
  }
}

/// Exercise card: real image, a small lit-muscle badge, + in the corner.
class ExerciseGridCard extends StatelessWidget {
  final WorkoutExerciseModel exercise;
  final bool selectable, selected, added, enabled, female;
  final VoidCallback onOpen, onToggle;
  const ExerciseGridCard(
      {super.key,
      required this.exercise,
      this.female = false,
      required this.selectable,
      required this.selected,
      required this.added,
      required this.enabled,
      required this.onOpen,
      required this.onToggle});

  static double extent(BuildContext context, double width) {
    final text = MediaQuery.textScalerOf(context);
    return 8 + (width - 16) * .78 + 9 + text.scale(14) * 1.25 * 2 + 3 +
        text.scale(11.5) * 1.35 + 13;
  }

  @override
  Widget build(BuildContext context) {
    final muscle = libraryMuscleOf(exercise);
    final on = selected || added;
    final equipment = exercise.equipmentLabel ?? exercise.equipment;
    final muscleLabel = muscle == null
        ? (exercise.bodyPartLabel ?? exercise.bodyPart)
        : exerciseLibraryText(context, muscle.label);
    final beginner = exercise.difficulty.toUpperCase() == 'BEGINNER';
    return Container(
      decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: on ? const Color(0xAAFFFFFF) : DSColors.border,
              width: on ? 1 : .7)),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onOpen : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 11),
            child: LayoutBuilder(builder: (context, box) {
              final pictureHeight = box.maxWidth * .78;
              return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: pictureHeight,
                      child: Stack(children: [
                        Positioned.fill(
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: _Poster(
                                    exercise: exercise, width: box.maxWidth))),
                        if (muscle != null)
                          Positioned(
                              left: 6,
                              bottom: 6,
                              child: ExcludeSemantics(
                                  child: Container(
                                      key: ValueKey(
                                          'exercise-muscle-badge-${exercise.id}'),
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.black,
                                          border: Border.all(
                                              color: const Color(0x33FFFFFF),
                                              width: .8)),
                                      clipBehavior: Clip.antiAlias,
                                      child: MuscleArt(
                                          muscle: muscle,
                                          female: female)))),
                        if (beginner)
                          Positioned(
                              left: 6,
                              top: 6,
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: .72),
                                      borderRadius: BorderRadius.circular(10)),
                                  child: Text(
                                      exerciseLibraryText(context, 'Beginner'),
                                      style: const TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: DSColors.silver)))),
                        if (selectable)
                          Positioned(
                              right: 4,
                              top: 4,
                              child: _AddButton(
                                  key: ValueKey('add-exercise-${exercise.id}'),
                                  on: on,
                                  tooltip: exerciseLibraryText(
                                      context,
                                      added
                                          ? 'Added'
                                          : selected
                                              ? 'Deselect exercise'
                                              : 'Select exercise'),
                                  onTap: !enabled || added ? null : onToggle)),
                      ]),
                    ),
                    const SizedBox(height: 9),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(exercise.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.25,
                                fontWeight: FontWeight.w500,
                                color: Colors.white))),
                    const Spacer(),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                  text: equipment,
                                  style: const TextStyle(
                                      color: Color(0xFFCFCFD3))),
                              TextSpan(text: ' · $muscleLabel'),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                color: DSColors.muted))),
                  ]);
            }),
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  final bool on;
  final String tooltip;
  final VoidCallback? onTap;
  const _AddButton(
      {super.key, required this.on, required this.tooltip, this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
          button: true,
          selected: on,
          label: tooltip,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? DSColors.silver : Colors.black.withValues(alpha: .66),
                    border: Border.all(
                        color: on ? DSColors.silver : const Color(0x55FFFFFF),
                        width: 1.2)),
                child: Icon(on ? CupertinoIcons.checkmark : CupertinoIcons.add,
                    size: on ? 15 : 17,
                    color: on ? Colors.black : DSColors.silver),
              ),
            ),
          ),
      );
}

/// A Recent pill: tiny real image, name, and + when the screen selects.
class RecentExercisePill extends StatelessWidget {
  final WorkoutExerciseModel exercise;
  final bool selectable, selected;
  final VoidCallback? onTap;
  const RecentExercisePill(
      {super.key,
      required this.exercise,
      required this.selectable,
      required this.selected,
      this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: DSMotion.duration(context, DSMotion.selection),
            height: 40,
            padding: const EdgeInsets.fromLTRB(5, 5, 13, 5),
            decoration: BoxDecoration(
                color: selected ? DSColors.silver : _card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: selected ? DSColors.silver : DSColors.border,
                    width: .7)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              ClipOval(
                  child: SizedBox.square(
                      dimension: 30,
                      child: _Poster(exercise: exercise, width: 30))),
              const SizedBox(width: 8),
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 160),
                  child: Text(exercise.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: selected ? Colors.black : DSColors.silver))),
              if (selectable) ...[
                const SizedBox(width: 6),
                Icon(selected ? CupertinoIcons.checkmark : CupertinoIcons.add,
                    size: 15,
                    color: selected ? Colors.black : DSColors.muted),
              ],
            ]),
          ),
        ),
      );
}

/// Muscle counts from the last successful load, kept for this app run.
class MuscleCounts {
  static Map<String, int>? last;
  static Future<Map<String, int>> load(
      Future<Map<String, int>> Function() fetch) async {
    try {
      return last = await fetch();
    } catch (_) {
      return last ?? const {};
    }
  }
}

/// A pill that opens a dark menu below it. Active pills turn white.
class LibraryDropdown extends StatelessWidget {
  final String label;
  final bool active;
  final String value;
  final List<(String, String)> options;
  final ValueChanged<String>? onSelected;
  const LibraryDropdown(
      {super.key,
      required this.label,
      required this.active,
      required this.value,
      required this.options,
      this.onSelected});

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        enabled: onSelected != null,
        tooltip: '',
        initialValue: value,
        onSelected: onSelected,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        color: _card,
        elevation: 8,
        constraints: const BoxConstraints(minWidth: 190),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: DSColors.border, width: .7)),
        itemBuilder: (_) => [
          for (final (id, text) in options)
            PopupMenuItem<String>(
                key: ValueKey('${(key as ValueKey?)?.value ?? 'menu'}-$id'),
                value: id,
                height: 44,
                child: Row(children: [
                  Expanded(
                      child: Text(text,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: id == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: id == value
                                  ? Colors.white
                                  : const Color(0xFFD0D0D4)))),
                  if (id == value)
                    const Icon(CupertinoIcons.checkmark,
                        size: 16, color: Colors.white),
                ])),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: 38),
          padding: const EdgeInsets.fromLTRB(15, 8, 11, 8),
          decoration: BoxDecoration(
              color: active ? DSColors.silver : _card,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                  color: active ? DSColors.silver : DSColors.border,
                  width: .7)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: active
                            ? Colors.black
                            : const Color(0xFFD0D0D4)))),
            const SizedBox(width: 4),
            Icon(CupertinoIcons.chevron_down,
                size: 13, color: active ? Colors.black : DSColors.muted),
          ]),
        ),
      );
}


/// Busy label for a white pill button: a black spinner and what is happening,
/// so a slow save never looks frozen.
class SavingLabel extends StatelessWidget {
  final String text;
  const SavingLabel(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.black)),
          const SizedBox(width: 10),
          Flexible(
              child: Text(text,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 15,
                      fontWeight: FontWeight.w700))),
        ],
      );
}
