import 'package:flutter/cupertino.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../models/exercise_library_copy.dart';
import '../models/workout_exercise_models.dart';
import 'exercise_thumbnail.dart';

/// Everything picked so far, above the list, each removable with one tap.
class SelectedExercisesStrip extends StatefulWidget {
  const SelectedExercisesStrip(
      {super.key, required this.exercises, required this.onRemove});
  final List<WorkoutExerciseModel> exercises;
  final ValueChanged<WorkoutExerciseModel>? onRemove;
  @override
  State<SelectedExercisesStrip> createState() => _SelectedExercisesStripState();
}

class _SelectedExercisesStripState extends State<SelectedExercisesStrip> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(SelectedExercisesStrip old) {
    super.didUpdateWidget(old);
    if (widget.exercises.length <= old.exercises.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: DSMotion.duration(context, DSMotion.regular) +
              const Duration(milliseconds: 1),
          curve: DSMotion.standard);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _item(WorkoutExerciseModel exercise) => SizedBox(
      width: 74,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Semantics(
            button: true,
            label:
                '${exerciseLibraryText(context, 'Deselect exercise')} ${exercise.displayName}',
            child: GestureDetector(
                key: ValueKey('selected-exercise-${exercise.id}'),
                behavior: HitTestBehavior.opaque,
                onTap: widget.onRemove == null
                    ? null
                    : () => widget.onRemove!(exercise),
                child: Padding(
                    padding: const EdgeInsets.only(top: 6, right: 6, left: 6),
                    child: Stack(clipBehavior: Clip.none, children: [
                      ExcludeSemantics(
                          child:
                              ExerciseThumbnail(exercise: exercise, size: 58)),
                      Positioned(
                          right: -6,
                          top: -6,
                          child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                  color: DSColors.silver,
                                  shape: BoxShape.circle,
                                  border:
                                      Border.all(color: DSColors.bg, width: 2)),
                              child: const Icon(CupertinoIcons.xmark,
                                  size: 9, color: DSColors.bg))),
                    ])))),
        const SizedBox(height: 5),
        Text(exercise.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: DSColors.muted)),
      ]));

  @override
  Widget build(BuildContext context) => AnimatedSize(
      duration: DSMotion.duration(context, DSMotion.regular),
      curve: DSMotion.standard,
      alignment: Alignment.topCenter,
      child: widget.exercises.isEmpty
          ? const SizedBox(width: double.infinity)
          : Align(
              alignment: AlignmentDirectional.centerStart,
              heightFactor: 1,
              child: SingleChildScrollView(
                  key: const ValueKey('selected-exercises'),
                  controller: _scroll,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final exercise in widget.exercises) ...[
                          _item(exercise),
                          const SizedBox(width: 6),
                        ]
                      ]))));
}
