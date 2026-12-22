import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/localization/fitness_copy.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../../onboarding/components/coach_mascot.dart';
import '../../onboarding/components/coach_speech.dart';
import '../../mochi/mochi_repository.dart';
import '../../mochi/mochi_visuals.dart';
import '../models/training_session.dart';
import '../models/workout_exercise_models.dart';
import 'exercise_thumbnail.dart';
import 'training_widgets.dart';

/// How this session compares with the last time the same exercises were done.
class WorkoutComparison {
  /// Extra kilograms lifted (weight × reps) on exercises done both times.
  final double volumeGain;

  /// Extra reps on those exercises, used when the session had no load.
  final int repsGain;

  /// No exercise in this session had been logged before.
  final bool firstTime;
  const WorkoutComparison(
      {this.volumeGain = 0, this.repsGain = 0, this.firstTime = false});

  /// Compares each exercise logged today with its previous session, using
  /// [previous] (the per-exercise "last time" lookup the session already uses).
  static Future<WorkoutComparison?> of(TrainingDay day,
      Future<Map<String, dynamic>> Function(String exerciseId) previous) async {
    double today = 0, before = 0;
    int todayReps = 0, beforeReps = 0;
    var compared = 0;
    for (final item in day.items) {
      final logs = day.logs(item.id);
      if (logs.isEmpty) continue;
      final Map<String, dynamic> last;
      try {
        last = await previous(item.exercise.id);
      } catch (_) {
        return null;
      }
      final sets = (last['sets'] as List? ?? []).whereType<Map>();
      if (sets.isEmpty) continue;
      compared++;
      num weight(Map log) => log['weight'] as num? ?? 0;
      num reps(Map log) => log['reps'] as num? ?? 0;
      today += logs.fold<double>(0, (sum, l) => sum + weight(l) * reps(l));
      before += sets.fold<double>(0, (sum, l) => sum + weight(l) * reps(l));
      todayReps += logs.fold<int>(0, (sum, l) => sum + reps(l).toInt());
      beforeReps += sets.fold<int>(0, (sum, l) => sum + reps(l).toInt());
    }
    if (compared == 0) {
      return day.loggedSets > 0
          ? const WorkoutComparison(firstTime: true)
          : null;
    }
    return WorkoutComparison(
        volumeGain: today - before, repsGain: todayReps - beforeReps);
  }
}

/// A completed session uses the same surfaces and scale as the Train dashboard.
class WorkoutCompletionSummary extends StatelessWidget {
  final TrainingDay day;
  final VoidCallback onEdit, onRetry;
  final VoidCallback? onAddPhoto;

  /// Mochi's cheer upgrades when this session beat the last one.
  final Future<WorkoutComparison?>? comparison;
  const WorkoutCompletionSummary(
      {super.key,
      required this.day,
      required this.onEdit,
      this.onAddPhoto,
      this.comparison,
      required this.onRetry});

  /// Mochi's line. A real gain over last time wins; otherwise a line is
  /// picked from a small pool, fixed per workout so it never flickers.
  static (String, Map<String, Object>) cheer(
      WorkoutComparison? result, TrainingDay day, String Function(double) kg) {
    final values = <String, Object>{
      'sets': day.loggedSets,
      'reps': day.loggedReps,
      'min': (day.durationSeconds / 60).ceil(),
    };
    if (result != null && !result.firstTime) {
      if (result.volumeGain >= 1) {
        return (
          "+{amount} kg more than last time. You're getting stronger",
          {'amount': kg(result.volumeGain)}
        );
      }
      if (result.volumeGain.abs() < 1 && result.repsGain > 0) {
        return (
          '{count} more reps than last time. Keep climbing',
          {'count': result.repsGain}
        );
      }
    }
    const firstLines = [
      'New baseline set. Next time, we beat it',
      '{sets} sets in the bag. This is where it starts',
      'Day one of the glow up. I saw every rep',
    ];
    const lines = [
      '{sets} sets, {reps} reps. You showed up and it shows',
      'Another one done. Stronger than yesterday',
      "Workout locked in. I'm so proud of you",
      '{min} minutes of pure work. Main character energy',
    ];
    final pool = result?.firstTime == true ? firstLines : lines;
    final seed = day.date.codeUnits.fold<int>(day.loggedSets, (a, b) => a + b);
    return (pool[seed % pool.length], values);
  }

  @override
  Widget build(BuildContext context) {
    String copy(String text, {Map<String, Object> values = const {}}) =>
        fitnessText(context, text, values: values);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateTime.tryParse(day.date);
    final items = day.items;
    final completed = items.where((item) => item.isCompleted).length;
    final volume = NumberFormat.decimalPattern(locale)
      ..maximumFractionDigits = day.volume < 1 ? 4 : 1;
    final stats = [
      (
        copy('Duration'),
        '${(day.durationSeconds / 60).ceil()} ${copy('min')}',
        CupertinoIcons.clock
      ),
      (
        copy('Logged sets'),
        '${day.loggedSets}',
        CupertinoIcons.square_stack_3d_up
      ),
      (copy('Reps logged'), '${day.loggedReps}', CupertinoIcons.repeat),
      day.loadedSets > 0
          ? (
              copy('Volume'),
              '${volume.format(day.volume)} kg',
              CupertinoIcons.chart_bar
            )
          : (
              copy('Exercises completed'),
              '$completed / ${items.length}',
              CupertinoIcons.checkmark_circle
            ),
    ];
    final note = day.missingLoadSets > 0
        ? 'Some sets have no recorded load. Edit your sets to complete the volume.'
        : day.loggedSets == 0
            ? 'No sets were logged. Your body map is unchanged.'
            : day.loadedSets == 0
                ? 'Bodyweight session'
                : null;
    final best = _BestSet.of(day);
    return ListView(
      key: const ValueKey('workout-summary-scroll'),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // The trophy card: what you did, with Mochi cheering on top.
        Container(
          key: const ValueKey('workout-summary-overview'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0x66FFFFFF),
                  Color(0x14FFFFFF),
                  Color(0x40FFFFFF)
                ]),
          ),
          padding: const EdgeInsets.all(1.2),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              gradient: const RadialGradient(
                  center: Alignment(0, -1.1),
                  radius: 1.3,
                  colors: [
                    Color(0xFF2B2B2F),
                    Color(0xFF121214),
                    Color(0xFF0A0A0B)
                  ],
                  stops: [
                    0,
                    .55,
                    1
                  ]),
            ),
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Flexible(
                        flex: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: day.pendingSync
                                ? DSColors.bgRaised
                                : Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(
                                day.pendingSync
                                    ? CupertinoIcons.arrow_up_circle
                                    : CupertinoIcons.check_mark,
                                size: 11,
                                color: day.pendingSync
                                    ? DSColors.silver
                                    : DSColors.bg),
                            const SizedBox(width: 5),
                            Flexible(
                                child: Text(
                              copy(day.pendingSync
                                  ? 'Workout saved on this phone'
                                  : 'Workout complete'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 11,
                                  height: 1.3,
                                  letterSpacing: -.1,
                                  fontWeight: FontWeight.w600,
                                  color: day.pendingSync
                                      ? DSColors.silver
                                      : DSColors.bg),
                            )),
                          ]),
                        )),
                    const SizedBox(width: 10),
                    const Spacer(),
                    Flexible(
                      flex: 2,
                      child: Text(
                          date == null
                              ? day.date
                              : DateFormat.MMMEd(locale).format(date),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5,
                              color: DSColors.muted,
                              fontWeight: FontWeight.w600)),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Semantics(
                      header: true,
                      child: Text(
                        day.name == 'Workout'
                            ? copy('Your workout')
                            : day.displayName(context),
                        style: const TextStyle(
                            fontSize: 28,
                            height: 1.05,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.6),
                      )),
                  if (day.loggedSets > 0) ...[
                    const SizedBox(height: 14),
                    FutureBuilder<WorkoutComparison?>(
                        future: comparison,
                        builder: (context, snapshot) {
                          final (line, values) = cheer(
                              snapshot.data,
                              day,
                              (value) => NumberFormat.decimalPattern(locale)
                                  .format(value.round()));
                          return CoachSpeech(
                              key: const ValueKey('workout-summary-coach'),
                              hero: false,
                              mood: CoachMood.cheer,
                              mascotSize: 60,
                              text: line,
                              values: values);
                        }),
                  ],
                  const SizedBox(height: 16),
                  LayoutBuilder(builder: (context, bounds) {
                    final columns =
                        MediaQuery.textScalerOf(context).scale(14) > 21 ||
                                bounds.maxWidth < 250
                            ? 1
                            : 2;
                    final width =
                        (bounds.maxWidth - (columns - 1) * 10) / columns;
                    return Wrap(spacing: 10, runSpacing: 10, children: [
                      for (var i = 0; i < stats.length; i++)
                        SizedBox(
                            width: width,
                            child: _SummaryMetric(
                              key: ValueKey('workout-summary-stat-$i'),
                              label: stats[i].$1,
                              value: stats[i].$2,
                              icon: stats[i].$3,
                            )),
                    ]);
                  }),
                  if (best != null) ...[
                    const SizedBox(height: 10),
                    best,
                  ],
                  if (note != null) ...[
                    const SizedBox(height: 14),
                    Text(copy(note),
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            color: day.missingLoadSets > 0
                                ? DSColors.silver
                                : DSColors.muted)),
                  ],
                ]),
          ),
        ),
        if (MochiRepository.enabled) ...[
          const SizedBox(height: 12),
          const _MochiProgress(),
        ],
        if (day.pendingSync) ...[
          const SizedBox(height: 12),
          WorkoutSyncNotice(blocked: day.syncBlocked, onRetry: onRetry),
        ],
        if (onAddPhoto != null) ...[
          const SizedBox(height: 12),
          TrainingSurface(
              onTap: onAddPhoto,
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: DSColors.bgRaised,
                      borderRadius: BorderRadius.circular(12)),
                  child: const Icon(CupertinoIcons.camera_fill,
                      color: Colors.white, size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(copy('Capture your progress'),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600))),
                TextButton(
                    onPressed: onAddPhoto,
                    child: Text(copy('Add photo'),
                        style: const TextStyle(
                            color: DSColors.silver,
                            fontWeight: FontWeight.w700))),
              ])),
        ],
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Semantics(
                  header: true,
                  child: Text(copy('Exercises'),
                      style: const TextStyle(
                          fontSize: 20,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -.4))),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: TextButton(
                key: const ValueKey('workout-summary-edit'),
                onPressed: onEdit,
                style: TextButton.styleFrom(
                    foregroundColor: DSColors.silver,
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 4)),
                child: Text(copy('Edit logged sets'),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (items.isNotEmpty)
          TrainingSurface(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: DSColors.border),
                _ExerciseSummary(
                  key: ValueKey('workout-summary-exercise-${items[i].id}'),
                  item: items[i],
                  logs: day.logs(items[i].id),
                ),
              ],
            ]),
          ),
      ],
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  const _SummaryMetric(
      {super.key,
      required this.label,
      required this.value,
      required this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
        decoration: BoxDecoration(
            color: const Color(0x0FFFFFFF),
            border: Border.all(color: DSColors.border),
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 13, color: DSColors.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13,
                      color: DSColors.muted,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -.1)),
            ),
          ]),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                maxLines: 1,
                style: const TextStyle(
                    fontSize: 26,
                    height: 1.05,
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.6)),
          ),
        ]),
      );
}

/// The heaviest set of the day (or the most reps, when nothing had load).
class _BestSet extends StatelessWidget {
  final String exercise, detail;
  const _BestSet(this.exercise, this.detail);

  static _BestSet? of(TrainingDay day) {
    final format = NumberFormat.decimalPattern()..maximumFractionDigits = 2;
    (String, num, num)? heaviest, most;
    for (final item in day.items) {
      for (final log in day.logs(item.id)) {
        final w = log['weight'] as num? ?? 0, r = log['reps'] as num? ?? 0;
        if (r <= 0) continue;
        final name = item.exercise.displayName;
        if (w > 0 &&
            (heaviest == null ||
                w > heaviest.$2 ||
                (w == heaviest.$2 && r > heaviest.$3))) {
          heaviest = (name, w, r);
        }
        if (most == null || r > most.$3) most = (name, w, r);
      }
    }
    if (heaviest != null) {
      return _BestSet(heaviest.$1,
          '${format.format(heaviest.$2)} kg × ${format.format(heaviest.$3)}');
    }
    if (most != null) {
      return _BestSet(most.$1, '${format.format(most.$3)} reps');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('workout-summary-best-set'),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(colors: [
              Color(0x26FFFFFF),
              Color(0x0AFFFFFF),
            ]),
            border: Border.all(color: DSColors.borderHi)),
        child: Row(children: [
          const Icon(CupertinoIcons.flame_fill, size: 18, color: Colors.white),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fitnessText(context, 'Best set'),
                  style: const TextStyle(
                      fontSize: 13,
                      color: DSColors.muted,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -.1)),
              const SizedBox(height: 3),
              Text(exercise,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13.5,
                      color: Colors.white,
                      fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 10),
          Flexible(
              child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(detail,
                      style: const TextStyle(
                          fontSize: 17,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -.3)))),
        ]),
      );
}

/// Where this workout left Mochi: rank gem, level and the bar to the next.
class _MochiProgress extends StatelessWidget {
  const _MochiProgress();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MochiState?>(
        valueListenable: MochiRepository.shared.state,
        builder: (context, s, _) {
          if (s == null) return const SizedBox.shrink();
          // xpToNext is the whole level, not what is left of it.
          final p =
              s.xpToNext <= 0 ? 1.0 : (s.xp / s.xpToNext).clamp(0.0, 1.0);
          return TrainingSurface(
            key: const ValueKey('workout-summary-mochi'),
            padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
            child: Row(children: [
              RankBadge(rank: s.rank, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text('LV ${s.level}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        Expanded(
                          child: Text('  ·  ${RankBadge.labelOf(s.rank)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: DSColors.muted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700)),
                        ),
                        if (s.xpToday > 0)
                          Text('+${s.xpToday} XP',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                      ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: SizedBox(
                          height: 8,
                          child: Stack(children: [
                            const Positioned.fill(
                                child: ColoredBox(color: Color(0xFF2A2A2D))),
                            FractionallySizedBox(
                              widthFactor: p,
                              heightFactor: 1,
                              child: const DecoratedBox(
                                  decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [
                                Color(0xFF9A9AA0),
                                Colors.white
                              ]))),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                          fitnessText(context, '{xp} XP to level {level}',
                              values: {
                                'xp': s.xpToNext - s.xp,
                                'level': s.level + 1
                              }),
                          style: const TextStyle(
                              color: DSColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ]),
              ),
            ]),
          );
        },
      );
}

class _ExerciseSummary extends StatefulWidget {
  final TodayPlanItemModel item;
  final List<Map<String, dynamic>> logs;
  const _ExerciseSummary({super.key, required this.item, required this.logs});

  @override
  State<_ExerciseSummary> createState() => _ExerciseSummaryState();
}

class _ExerciseSummaryState extends State<_ExerciseSummary> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final logs = [
      ...widget.logs
    ]..sort((a, b) => (a['setNumber'] as num).compareTo(b['setNumber'] as num));
    final reps = logs.fold<int>(
        0, (sum, log) => sum + (log['reps'] as num? ?? 0).toInt());
    final subtitle = item.isSkipped
        ? fitnessText(context, 'Skipped')
        : fitnessText(context, '{sets} sets · {reps} reps',
            values: {'sets': logs.length, 'reps': reps});
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        backgroundColor: Colors.transparent,
        collapsedBackgroundColor: Colors.transparent,
        iconColor: DSColors.muted,
        collapsedIconColor: DSColors.muted,
        tilePadding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        expansionAnimationStyle: DSMotion.sheetStyle(context),
        onExpansionChanged: (expanded) => setState(() => _expanded = expanded),
        leading: ExerciseThumbnail(exercise: item.exercise, size: 48),
        title: Text(item.exercise.displayName,
            style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                height: 1.35,
                color: Colors.white)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                  item.isSkipped
                      ? CupertinoIcons.arrow_turn_down_right
                      : item.isCompleted
                          ? CupertinoIcons.checkmark_circle_fill
                          : CupertinoIcons.circle,
                  size: 12,
                  color: item.isCompleted ? DSColors.silver : DSColors.muted),
            ),
            const SizedBox(width: 5),
            Expanded(
                child: Text(subtitle,
                    style: const TextStyle(
                        fontSize: 11, color: DSColors.muted, height: 1.4))),
          ]),
        ),
        trailing: AnimatedRotation(
          turns: _expanded ? .5 : 0,
          duration: DSMotion.duration(context, DSMotion.fast),
          curve: DSMotion.effects,
          child: const Icon(CupertinoIcons.chevron_down,
              size: 12, color: DSColors.muted),
        ),
        children: [
          if (logs.isEmpty)
            Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(fitnessText(context, 'No sets logged'),
                    style: const TextStyle(
                        fontSize: 12, color: DSColors.muted, height: 1.4)))
          else
            _SetTable(item: item, logs: logs),
        ],
      ),
    );
  }
}

class _SetTable extends StatelessWidget {
  final TodayPlanItemModel item;
  final List<Map<String, dynamic>> logs;
  const _SetTable({required this.item, required this.logs});

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern(
        Localizations.localeOf(context).toLanguageTag())
      ..maximumFractionDigits = 2;
    String load(Map<String, dynamic> log) {
      final weight = log['weight'] as num?;
      if (item.isBodyweight && (weight == null || weight <= 0)) {
        return fitnessText(context, 'Bodyweight');
      }
      return weight == null ? '—' : '${format.format(weight)} kg';
    }

    Widget row(List<String> values, {bool header = false}) => Padding(
          padding: EdgeInsets.symmetric(vertical: header ? 0 : 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < values.length; i++)
              Expanded(
                  flex: i == 0 ? 1 : 2,
                  child: Text(values[i],
                      textAlign: i == 2 ? TextAlign.end : TextAlign.start,
                      style: TextStyle(
                          fontSize: header ? 10 : 12,
                          height: 1.4,
                          fontWeight:
                              header ? FontWeight.w500 : FontWeight.w400,
                          color: header ? DSColors.muted : DSColors.silver))),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
      decoration: BoxDecoration(
          color: DSColors.bgRaised, borderRadius: BorderRadius.circular(12)),
      child: Column(children: [
        row([
          fitnessText(context, 'Set'),
          fitnessText(context, 'Reps'),
          fitnessText(context, 'Load')
        ], header: true),
        const SizedBox(height: 6),
        for (var i = 0; i < logs.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: DSColors.border),
          row([
            format.format(logs[i]['setNumber']),
            format.format(logs[i]['reps'] ?? 0),
            load(logs[i])
          ]),
        ],
      ]),
    );
  }
}
