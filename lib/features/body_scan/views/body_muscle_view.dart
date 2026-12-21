import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/localization/fitness_copy.dart';
import '../models/body_map_models.dart';
import 'widgets/anatomical_training_map.dart';
import 'widgets/body_controls.dart';
import '../models/planned_physique_models.dart';
import 'widgets/muscle_ui.dart';

/// The page for one muscle, opened by tapping it on the Body map. Pops with
/// a [BodyExerciseSelection] when an exercise is tapped. Shows:
/// the week against its target, last week, best set, strength level, the
/// strength trend and every set logged in the period.
class BodyMuscleView extends StatelessWidget {
  final String id, period;
  final BodyMapRegion? region;

  /// This week's plan; the exercises that train this muscle are listed.
  final List<PlannedPhysiqueDay> workouts;

  /// Opened from the Planned tab: the plan comes before the history.
  final bool planned;
  const BodyMuscleView(
      {super.key,
      required this.id,
      required this.region,
      required this.period,
      this.workouts = const [],
      this.planned = false});

  static const _groups = {
    'chest': 'Upper body · Push',
    'shoulders': 'Upper body · Push',
    'triceps': 'Upper body · Push',
    'biceps': 'Upper body · Pull',
    'forearms': 'Upper body · Pull',
    'upper_back': 'Upper body · Pull',
    'lats': 'Upper body · Pull',
    'lower_back': 'Core',
    'core': 'Core',
    'glutes': 'Lower body',
    'quads': 'Lower body',
    'hamstrings': 'Lower body',
    'calves': 'Lower body',
  };

  @override
  Widget build(BuildContext context) {
    String copy(String t, {Map<String, Object> values = const {}}) =>
        fitnessText(context, t, values: values);
    final r = region;
    final (target, fromPlan) = MuscleUi.target(r);
    final done = r?.completedSets ?? 0;
    final logged = r?.loggedExercises ?? const <Map<String, dynamic>>[];
    final best = _bestSet(context, logged);
    final strength = r?.strength['title'] as String?;
    final last = r?.isTrained == true
        ? MuscleUi.lastTrained(context, r!.lastTrained)
        : null;
    return Scaffold(
      key: const ValueKey('body-muscle-view'),
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
          children: [
            // Top bar.
            Row(children: [
              _square(context, CupertinoIcons.chevron_left,
                  () => Navigator.of(context).maybePop(), copy('Back')),
              Expanded(
                child: Text(copy('Muscle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.3,
                        color: Colors.white)),
              ),
              const SizedBox(width: 40),
            ]),
            const SizedBox(height: 10),
            _hero(context, last),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, box) {
              final cols = MediaQuery.textScalerOf(context).scale(14) > 21 ||
                      box.maxWidth < 280
                  ? 1
                  : 2;
              final w = (box.maxWidth - (cols - 1) * 10) / cols;
              final tiles = [
                _tile(copy('This week'), '$done',
                    copy('/ {count}', values: {'count': target}),
                    footer: copy(fromPlan ? 'Weekly plan' : 'Suggested target'),
                    progress: done / target),
                _tile(copy('Last week'), '${r?.previousWeekSets ?? 0}',
                    copy('sets'),
                    footer: _versus(context, done, r?.previousWeekSets ?? 0)),
                _tile(copy('Best set'), best?.$1 ?? '—', best?.$2 ?? '',
                    footer: best?.$3),
                _tile(
                    copy('Strength'),
                    strength == null || strength.isEmpty ? '—' : copy(strength),
                    '',
                    footer: r?.strength['provisional'] == true
                        ? copy('Provisional')
                        : copy('From your best lifts')),
              ];
              return Wrap(spacing: 10, runSpacing: 10, children: [
                for (final t in tiles) SizedBox(width: w, child: t),
              ]);
            }),
            if ((r?.trend.length ?? 0) >= 2) ...[
              _section(copy('Strength trend'), r?.trendExercise ?? ''),
              _trend(context, r!.trend),
            ],
            if (r?.insight case final String note when note.isNotEmpty) ...[
              _section(copy('Coach note'), ''),
              _card(
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(CupertinoIcons.sparkles,
                    size: 18, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(copy(note),
                        style: MuscleUi.sub
                            .copyWith(color: const Color(0xFFD8D8DC)))),
              ])),
            ],
            if (planned) ..._plan(context),
            _section(copy('History'), period),
            if (logged.isEmpty)
              _card(Text(copy('Nothing logged in this period yet.'),
                  style: MuscleUi.small))
            else
              _card(Column(children: [
                for (var i = 0; i < logged.length; i++) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Divider(height: 1, color: MuscleUi.line),
                    ),
                  InkWell(
                    key: ValueKey(
                        'body-muscle-history-${logged[i]['exerciseId']}'),
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => Navigator.of(context).pop(
                        BodyExerciseSelection('${logged[i]['exerciseId']}')),
                    child: _history(context, logged[i]),
                  ),
                ],
              ])),
            if (!planned) ..._plan(context),
          ],
        ),
      ),
    );
  }

  Widget _square(BuildContext context, IconData icon, VoidCallback onTap,
          String label) =>
      Semantics(
        button: true,
        label: label,
        child: Material(
          color: const Color(0xFF18181A),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
              side: const BorderSide(color: MuscleUi.line)),
          child: InkWell(
            key: const ValueKey('body-muscle-back'),
            borderRadius: BorderRadius.circular(13),
            onTap: onTap,
            child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(icon, size: 18, color: Colors.white)),
          ),
        ),
      );

  Widget _hero(BuildContext context, String? last) {
    final back = !musclePaths(back: false).containsKey(id);
    return Container(
      padding: const EdgeInsets.all(1.2),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0x73FFFFFF),
                Color(0x0FFFFFFF),
                Color(0x4DFFFFFF)
              ])),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 16, 18, 16),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(25),
            gradient: const RadialGradient(
                center: Alignment(.6, -1),
                radius: 1.3,
                colors: [
                  Color(0xFF2C2C30),
                  Color(0xFF111113),
                  Color(0xFF0A0A0B)
                ],
                stops: [
                  0,
                  .6,
                  1
                ])),
        child: Row(children: [
          SizedBox(
            width: 84,
            child: IgnorePointer(
              child: AnatomicalTrainingMap(
                  back: back,
                  satin: true,
                  colors: {id: Colors.white},
                  onSelected: (_) {}),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(fitnessText(context, _groups[id] ?? 'Muscle'),
                  style: MuscleUi.small),
              const SizedBox(height: 4),
              Text(fitnessText(context, bodyRegionNames[id] ?? id),
                  style: MuscleUi.title
                      .copyWith(fontSize: 34, letterSpacing: -.6)),
              const SizedBox(height: 10),
              MuscleUi.capsule(
                  last == null
                      ? fitnessText(context, 'Not trained yet')
                      : '✓ $last',
                  filled: last != null),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tile(String label, String value, String unit,
          {String? footer, double? progress}) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFF151517),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: MuscleUi.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: MuscleUi.small),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(value, style: MuscleUi.big.copyWith(fontSize: 26)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 5),
                Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(unit, style: MuscleUi.unit)),
              ],
            ]),
          ),
          if (progress != null) ...[
            const SizedBox(height: 8),
            MuscleUi.progressBar(progress, height: 5),
          ],
          if (footer != null && footer.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(footer,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MuscleUi.small.copyWith(fontSize: 12)),
          ],
        ]),
      );

  String _versus(BuildContext context, int now, int before) {
    if (before == 0 && now == 0) return '';
    if (before == 0) return fitnessText(context, 'First week tracked');
    final diff = now - before;
    if (diff == 0) return fitnessText(context, 'Same as this week');
    return fitnessText(context,
        diff > 0 ? '{count} more this week' : '{count} fewer this week',
        values: {'count': diff.abs()});
  }

  /// Heaviest set (weight × reps), or the most reps when nothing had load.
  (String, String, String)? _bestSet(
      BuildContext context, List<Map<String, dynamic>> logged) {
    (num, num, String)? heavy, most;
    for (final e in logged) {
      if (((e['directSets'] as num?) ?? 0) == 0) continue;
      for (final s in (e['sets'] as List? ?? []).whereType<Map>()) {
        final w = (s['weight'] as num?) ?? 0, reps = (s['reps'] as num?) ?? 0;
        final name = '${e['name'] ?? ''}';
        if (w > 0 &&
            (heavy == null ||
                w > heavy.$1 ||
                (w == heavy.$1 && reps > heavy.$2))) {
          heavy = (w, reps, name);
        }
        if (most == null || reps > most.$2) most = (w, reps, name);
      }
    }
    final f = NumberFormat.decimalPattern();
    if (heavy != null) {
      return ('${f.format(heavy.$1)} kg', '× ${f.format(heavy.$2)}', heavy.$3);
    }
    if (most != null && most.$2 > 0) {
      return (f.format(most.$2), fitnessText(context, 'reps'), most.$3);
    }
    return null;
  }

  Widget _section(String title, String trailing) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(title, style: MuscleUi.section),
          const SizedBox(width: 12),
          Expanded(
            child: Text(trailing,
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MuscleUi.sub),
          ),
        ]),
      );

  Widget _card(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: const Color(0xFF151517),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MuscleUi.line)),
        child: child,
      );

  Widget _trend(BuildContext context, List<Map<String, dynamic>> trend) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final values =
        trend.map((t) => ((t['weightKg'] as num?) ?? 0).toDouble()).toList();
    final top = values.fold<double>(1, (a, b) => b > a ? b : a);
    final f = NumberFormat.decimalPattern();
    return _card(SizedBox(
      key: const ValueKey('body-muscle-trend'),
      height: 150,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < trend.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(f.format(values[i]),
                  style: MuscleUi.small.copyWith(
                      fontSize: 11,
                      color: i == trend.length - 1
                          ? Colors.white
                          : MuscleUi.muted)),
              const SizedBox(height: 4),
              Container(
                height: 90 * (values[i] / top).clamp(.06, 1.0),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8), bottom: Radius.circular(4)),
                  color: i == trend.length - 1 ? null : const Color(0xFF2D2D31),
                  gradient: i == trend.length - 1
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white, Color(0xFF9A9AA0)])
                      : null,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                  DateTime.tryParse('${trend[i]['date']}') == null
                      ? ''
                      : DateFormat.MMMd(locale)
                          .format(DateTime.parse('${trend[i]['date']}')),
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: MuscleUi.small.copyWith(fontSize: 10.5)),
            ]),
          ),
        ],
      ]),
    ));
  }

  Widget _history(BuildContext context, Map<String, dynamic> e) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sets = (e['sets'] as List? ?? []).whereType<Map>().toList()
      ..sort((a, b) {
        final d = '${a['date']}'.compareTo('${b['date']}');
        return d != 0
            ? d
            : ((a['setNumber'] as num?) ?? 0)
                .compareTo((b['setNumber'] as num?) ?? 0);
      });
    final date = DateTime.tryParse('${e['lastDate']}');
    final direct = ((e['directSets'] as num?) ?? 0) > 0;
    final f = NumberFormat.decimalPattern();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: Text('${e['name'] ?? ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MuscleUi.name)),
        const SizedBox(width: 10),
        Text(date == null ? '' : DateFormat.MMMEd(locale).format(date),
            style: MuscleUi.small),
      ]),
      if (!direct) ...[
        const SizedBox(height: 4),
        Text(fitnessText(context, 'Helped this muscle'),
            style: MuscleUi.small.copyWith(fontSize: 12)),
      ],
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final s in sets)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
                color: const Color(0xFF232326),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: MuscleUi.line)),
            child: Text(
                ((s['weight'] as num?) ?? 0) > 0
                    ? '${s['reps'] ?? 0} × ${f.format(s['weight'])} kg'
                    : fitnessText(context, '{count} reps',
                        values: {'count': s['reps'] ?? 0}),
                style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -.1,
                    color: Colors.white)),
          ),
      ]),
    ]);
  }

  /// "Planned this week": the plan's exercises that train this muscle.
  List<Widget> _plan(BuildContext context) {
    final rows = <(PlannedPhysiqueDay, PlannedPhysiqueExercise)>[
      for (final day in workouts)
        if (!day.restDay)
          for (final ex in day.exercises)
            if (ex.primary.contains(id) || ex.secondary.contains(id)) (day, ex),
    ];
    if (rows.isEmpty) return const [];
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sets = rows
        .where((r) => r.$2.primary.contains(id))
        .fold<int>(0, (a, r) => a + r.$2.sets);
    return [
      _section(fitnessText(context, 'Planned this week'),
          fitnessText(context, '{count} sets', values: {'count': sets})),
      _card(Column(children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: MuscleUi.line),
            ),
          Builder(builder: (context) {
            final (day, ex) = rows[i];
            final date = DateTime.tryParse(day.date);
            final when =
                date == null ? day.name : DateFormat.E(locale).format(date);
            final primary = ex.primary.contains(id);
            return InkWell(
              key: ValueKey('body-muscle-planned-${ex.itemId}'),
              borderRadius: BorderRadius.circular(10),
              onTap: () => Navigator.of(context).pop(BodyExerciseSelection(
                  ex.exerciseId,
                  recommendation: ex,
                  date: day.date)),
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ex.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MuscleUi.name),
                        const SizedBox(height: 2),
                        Text('$when · ${ex.sets} × ${ex.targetReps}',
                            style: MuscleUi.small),
                      ]),
                ),
                const SizedBox(width: 10),
                MuscleUi.capsule(
                    fitnessText(context, primary ? 'Direct' : 'Helps'),
                    filled: primary),
              ]),
            );
          }),
        ],
      ])),
    ];
  }
}
