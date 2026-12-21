import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../core/components/fitness_form.dart';
import '../../../core/localization/fitness_copy.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../../../core/theme/fitness_theme.dart';
import '../components/exercise_thumbnail.dart';
import '../components/guide_widgets.dart';
import '../components/training_widgets.dart';
import '../models/workout_guide.dart';
import '../repositories/training_repository.dart';

const _loadError = 'Could not load the guides. Check your connection.';
const _note = TextStyle(fontSize: 13, height: 1.4, color: DSColors.muted);

String _minutes(BuildContext context, int min, int max) =>
    fitnessText(context, 'About {minutes} min',
        values: {'minutes': min == max ? '$min' : '$min–$max'});

/// Pick a level and a place, then a week. Pops true when the plan changed.
class GuidesView extends StatefulWidget {
  final WorkoutGuide? active;
  const GuidesView({super.key, this.active});
  @override
  State<GuidesView> createState() => _GuidesViewState();
}

class _GuidesViewState extends State<GuidesView> {
  late String _level = widget.active?.level ?? 'BEGINNER';
  late String _place = widget.active?.place ?? 'GYM';
  List<WorkoutGuide>? _guides;
  String? _error;
  String copy(String text, {Map<String, Object> values = const {}}) =>
      fitnessText(context, text, values: values);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final guides = await TrainingRepository.shared.guides();
      if (mounted) setState(() => _guides = guides);
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = TrainingRepository.errorMessage(error, _loadError));
      }
    }
  }

  Future<void> _open(WorkoutGuide guide) async {
    final changed = await Navigator.of(context).push<bool>(AppPageRoute<bool>(
        page: GuideDetailView(guide: guide, active: widget.active)));
    if (changed == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final guides = _guides
        ?.where((guide) => guide.level == _level && guide.place == _place)
        .toList();
    return FitnessTheme(
        child: Scaffold(
            backgroundColor: DSColors.bg,
            appBar: AppBar(
                centerTitle: true,
                title: Text(copy('Workout guides'),
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w500))),
            body: ListView(
                key: const ValueKey('guides-scroll'),
                padding: EdgeInsets.fromLTRB(
                    18, 12, 18, 24 + MediaQuery.paddingOf(context).bottom),
                children: [
                  GuideChoice(
                      options: WorkoutGuide.levelNames,
                      value: _level,
                      onChanged: (value) => setState(() => _level = value)),
                  const SizedBox(height: 10),
                  GuideChoice(
                      options: WorkoutGuide.placeNames,
                      value: _place,
                      onChanged: (value) => setState(() => _place = value)),
                  const SizedBox(height: 16),
                  Text(copy(WorkoutGuide.levelNotes[_level]!), style: _note),
                  const SizedBox(height: 16),
                  if (_error != null) ...[
                    Text(copy(_error!), style: _note),
                    TextButton(onPressed: _load, child: Text(copy('Retry'))),
                  ] else if (guides == null)
                    const SizedBox(
                        height: 160,
                        child: Center(child: CupertinoActivityIndicator()))
                  else ...[
                    for (final guide in guides) ...[
                      _card(guide),
                      const SizedBox(height: 10),
                    ],
                    const GuideProHint(
                        padding: EdgeInsets.fromLTRB(4, 14, 0, 0)),
                  ],
                ])));
  }

  Widget _card(WorkoutGuide guide) => TrainingSurface(
      key: ValueKey('guide-card-${guide.id}'),
      onTap: () => _open(guide),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                    copy('{count} days a week',
                        values: {'count': guide.dayCount}),
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.4)),
                if (guide.id == widget.active?.id) const _InPlan(),
              ]),
          const SizedBox(height: 6),
          Text(_minutes(context, guide.minMinutes, guide.maxMinutes),
              style: const TextStyle(fontSize: 13, color: DSColors.silver)),
          const SizedBox(height: 3),
          Text(guide.equipment.map(copy).join(' · '),
              style: const TextStyle(
                  fontSize: 12, height: 1.4, color: DSColors.muted)),
        ])),
        const SizedBox(width: 12),
        const Icon(CupertinoIcons.chevron_right,
            size: 13, color: DSColors.muted),
      ]));
}

class _InPlan extends StatelessWidget {
  const _InPlan();
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
          border: Border.all(color: DSColors.muted),
          borderRadius: BorderRadius.circular(99)),
      child: Text(fitnessText(context, 'In your plan'),
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)));
}

/// The whole week, with one button to add it or remove it.
class GuideDetailView extends StatefulWidget {
  final WorkoutGuide guide;
  final WorkoutGuide? active;
  const GuideDetailView({super.key, required this.guide, this.active});
  @override
  State<GuideDetailView> createState() => _GuideDetailViewState();
}

class _GuideDetailViewState extends State<GuideDetailView> {
  WorkoutGuide? _detail;
  String? _error;
  bool _busy = false;
  int _open = 0;
  late final bool _added = widget.active?.id == widget.guide.id;
  late final Set<int> _weekdays =
      (_added ? widget.active! : widget.guide).weekdays.toSet();
  String copy(String text, {Map<String, Object> values = const {}}) =>
      fitnessText(context, text, values: values);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final detail = await TrainingRepository.shared.guide(widget.guide.id);
      if (mounted) setState(() => _detail = detail);
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = TrainingRepository.errorMessage(error, _loadError));
      }
    }
  }

  Future<bool> _confirm(String title, String body, String action) async =>
      await showDialog<bool>(
          context: context,
          animationStyle: DSMotion.dialogStyle(context),
          builder: (context) => AlertDialog(
                  title: Text(copy(title)),
                  content: Text(copy(body)),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(copy('Cancel'))),
                    TextButton(
                        key: const ValueKey('guide-confirm'),
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(copy(action))),
                  ])) ==
      true;

  Future<void> _submit() async {
    if (_busy) return;
    if (_added &&
        !await _confirm(
            'Remove this guide?',
            'Its workouts ahead will be cleared. Finished workouts and XP stay.',
            'Remove')) {
      return;
    }
    if (!_added &&
        widget.active != null &&
        !await _confirm(
            'Replace your guide?',
            'Your week will follow this guide instead. Finished workouts and XP stay.',
            'Replace')) {
      return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_added) {
        await TrainingRepository.shared.removeGuide();
      } else {
        await TrainingRepository.shared
            .addGuide(widget.guide.id, _weekdays.toList()..sort());
      }
      if (!mounted) return;
      final message =
          copy(_added ? 'Guide removed.' : 'Added. It repeats every week.');
      Navigator.of(context).pop(true);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
            content: Text(copy(TrainingRepository.errorMessage(
                error, 'Could not save. Please try again.')))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide, detail = _detail;
    final locale = Localizations.localeOf(context).toString();
    final chosen = _weekdays.toList()..sort();
    final ready = chosen.length == guide.dayCount;
    return FitnessTheme(
        child: Scaffold(
            backgroundColor: DSColors.bg,
            appBar: AppBar(
                centerTitle: true,
                title: Text(
                    '${copy(guide.levelName)} · ${copy(guide.placeName)}',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w500))),
            body: ListView(
                key: const ValueKey('guide-detail-scroll'),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                children: [
                  Text(
                      copy('{count} days a week',
                          values: {'count': guide.dayCount}),
                      style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -.7)),
                  if (detail != null) ...[
                    const SizedBox(height: 6),
                    Text(
                        [
                          _minutes(
                              context, detail.minMinutes, detail.maxMinutes),
                          ...detail.equipment.map(copy)
                        ].join(' · '),
                        style: _note),
                    if (!_added && guide.dayCount < 7) ...[
                      const SizedBox(height: 22),
                      Text(copy('Choose your training days'),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      _dayPicker(locale),
                    ],
                    const SizedBox(height: 22),
                    for (final (index, day) in detail.days.indexed)
                      Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _day(day, index,
                              ready ? _weekday(chosen[index], locale) : null)),
                    const SizedBox(height: 8),
                    Text(
                        copy(
                            'When you reach the most reps on every set, make it a little harder next time.'),
                        style: const TextStyle(
                            fontSize: 12, height: 1.45, color: DSColors.muted)),
                    const GuideProHint(padding: EdgeInsets.only(top: 18)),
                  ] else if (_error != null) ...[
                    const SizedBox(height: 20),
                    Text(copy(_error!), style: _note),
                    TextButton(onPressed: _load, child: Text(copy('Retry'))),
                  ] else
                    const SizedBox(
                        height: 200,
                        child: Center(child: CupertinoActivityIndicator())),
                ]),
            bottomNavigationBar: detail == null
                ? null
                : SafeArea(
                    top: false,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                        child: _added
                            ? _removeButton()
                            : FitnessSubmit(
                                key: const ValueKey('guide-submit'),
                                label: ready
                                    ? 'Add to my plan'
                                    : copy('Choose {count} days',
                                        values: {'count': guide.dayCount}),
                                busy: _busy,
                                onPressed: ready ? _submit : null)))));
  }

  Widget _removeButton() => SizedBox(
      height: 50,
      child: OutlinedButton(
          key: const ValueKey('guide-submit'),
          onPressed: _busy ? null : _submit,
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: DSColors.muted),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16))),
          child: _busy
              ? const CupertinoActivityIndicator()
              : Text(copy('Remove from my plan'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600))));

  // 1 January 2024 was a Monday.
  String _weekday(int day, String locale, [String format = 'EEE']) =>
      DateFormat(format, locale).format(DateTime(2024, 1, day));

  Widget _dayPicker(String locale) => Row(children: [
        for (var day = 1; day <= 7; day++)
          Expanded(child: _dayDot(day, locale, _weekdays.contains(day))),
      ]);

  Widget _dayDot(int day, String locale, bool selected) => Semantics(
      button: true,
      selected: selected,
      label: _weekday(day, locale, 'EEEE'),
      excludeSemantics: true,
      onTap: () => _toggle(day),
      child: GestureDetector(
          key: ValueKey('guide-day-$day'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _toggle(day),
          child: SizedBox(
              height: 44,
              child: Center(
                  child: Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected ? Colors.white : DSColors.bgCard),
                      child: Text(_weekday(day, locale, 'EEEEE'),
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.black
                                  : DSColors.muted)))))));

  void _toggle(int day) {
    if (_busy) return;
    setState(() =>
        _weekdays.contains(day) ? _weekdays.remove(day) : _weekdays.add(day));
  }

  Widget _day(WorkoutGuideDay day, int index, String? weekday) {
    final open = _open == index;
    final details = [
      if (weekday != null) weekday,
      if (widget.guide.place == 'MIXED') copy(day.placeName),
      copy('{count} exercises', values: {'count': day.items.length}),
      _minutes(context, day.minutes, day.minutes),
    ].join(' · ');
    return TrainingSurface(
        padding: EdgeInsets.zero,
        child: Column(children: [
          InkWell(
              key: ValueKey('guide-section-$index'),
              onTap: () => setState(() => _open = open ? -1 : index),
              child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(copy(day.name),
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text(details,
                              style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: DSColors.muted)),
                        ])),
                    const SizedBox(width: 12),
                    Icon(
                        open
                            ? CupertinoIcons.chevron_up
                            : CupertinoIcons.chevron_down,
                        size: 13,
                        color: DSColors.muted),
                  ]))),
          if (open)
            for (final item in day.items)
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Row(children: [
                    ExerciseThumbnail(exercise: item.exercise, size: 48),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(item.exercise.displayName,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.3,
                                fontWeight: FontWeight.w500))),
                    const SizedBox(width: 10),
                    Text(
                        '${item.targetSets} × ${item.targetReps.replaceAll('-', '–')}',
                        style: const TextStyle(
                            fontSize: 13, color: DSColors.muted)),
                  ])),
        ]));
  }
}
