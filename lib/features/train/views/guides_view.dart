import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/localization/fitness_copy.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/theme/ds_motion.dart';
import '../../../core/theme/fitness_theme.dart';
import '../components/exercise_library_parts.dart';
import '../components/guide_widgets.dart';
import '../models/workout_guide.dart';
import '../repositories/training_repository.dart';
import 'exercise_detail_screen.dart';

const _loadError = 'Could not load the guides. Check your connection.';
const _note = TextStyle(fontSize: 14, height: 1.4, color: guideMuted);
const _title = TextStyle(
    fontSize: 31, height: 1.15, fontWeight: FontWeight.w700, letterSpacing: -1);

AppBar _bar(BuildContext context) => AppBar(
    leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(CupertinoIcons.chevron_left, size: 21)));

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
  final _details = <String, WorkoutGuide>{};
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
      if (!mounted) return;
      setState(() => _guides = guides);
      _loadPictures();
    } catch (error) {
      if (mounted) {
        setState(
            () => _error = TrainingRepository.errorMessage(error, _loadError));
      }
    }
  }

  Iterable<WorkoutGuide> get _shown => (_guides ?? const [])
      .where((guide) => guide.level == _level && guide.place == _place);

  /// Only the guides on screen; a card without pictures still opens.
  void _loadPictures() {
    for (final guide in _shown) {
      if (_details.containsKey(guide.id)) continue;
      unawaited(TrainingRepository.shared.guide(guide.id).then((detail) {
        if (mounted) setState(() => _details[guide.id] = detail);
      }, onError: (Object _) {}));
    }
  }

  void _filter(VoidCallback change) {
    HapticFeedback.selectionClick();
    setState(change);
    _loadPictures();
  }

  Future<void> _open(WorkoutGuide guide) async {
    final changed = await Navigator.of(context).push<bool>(AppPageRoute<bool>(
        page: GuideDetailView(
            guide: _details[guide.id] ?? guide, active: widget.active)));
    if (changed == true && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) => FitnessTheme(
      child: Scaffold(
          backgroundColor: DSColors.bg,
          appBar: _bar(context),
          body: ListView(
              key: const ValueKey('guides-scroll'),
              padding: EdgeInsets.fromLTRB(
                  18, 0, 18, 24 + MediaQuery.paddingOf(context).bottom),
              children: [
                Semantics(
                    header: true,
                    child: Text(copy('Guided workouts'), style: _title)),
                const SizedBox(height: 18),
                GuideLevels(
                    value: _level,
                    onChanged: (value) => _filter(() => _level = value)),
                const SizedBox(height: 12),
                GuidePlaces(
                    value: _place,
                    onChanged: (value) => _filter(() => _place = value)),
                const SizedBox(height: 20),
                if (_error != null) ...[
                  Text(copy(_error!), style: _note),
                  TextButton(onPressed: _load, child: Text(copy('Retry'))),
                ] else if (_guides == null)
                  const SizedBox(
                      height: 200,
                      child: Center(child: CupertinoActivityIndicator()))
                else ...[
                  for (final guide in _shown)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: GuideTile(
                            key: ValueKey('guide-card-${guide.id}'),
                            guide: guide,
                            detail: _details[guide.id],
                            inPlan: guide.id == widget.active?.id,
                            onTap: () => _open(guide))),
                  const GuideProHint(padding: EdgeInsets.fromLTRB(2, 6, 0, 0)),
                ],
              ])));
}

/// The whole week, one day at a time, with one button to add or remove it.
class GuideDetailView extends StatefulWidget {
  final WorkoutGuide guide;
  final WorkoutGuide? active;
  const GuideDetailView({super.key, required this.guide, this.active});
  @override
  State<GuideDetailView> createState() => _GuideDetailViewState();
}

class _GuideDetailViewState extends State<GuideDetailView> {
  late WorkoutGuide? _detail = widget.guide.days.isEmpty ? null : widget.guide;
  String? _error;
  bool _busy = false;
  int _day = 0;
  late final bool _added = widget.active?.id == widget.guide.id;
  String copy(String text, {Map<String, Object> values = const {}}) =>
      fitnessText(context, text, values: values);

  @override
  void initState() {
    super.initState();
    _detail == null ? _load() : _warm();
  }

  /// Draws the muscle badges before a day is opened.
  void _warm() => MuscleArtCache.warm(
      guideFemale(_detail!.days.first.items.first.exercise));

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final detail = await TrainingRepository.shared.guide(widget.guide.id);
      if (!mounted) return;
      setState(() => _detail = detail);
      _warm();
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
                  title: Text(copy(title),
                      style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -.45)),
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
    var weekdays = widget.guide.weekdays;
    if (!_added && widget.guide.dayCount < 7) {
      final chosen = await showModalBottomSheet<List<int>>(
          context: context,
          sheetAnimationStyle: DSMotion.sheetStyle(context),
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          backgroundColor: const Color(0xFF1C1C1D),
          builder: (context) => GuideDaysSheet(guide: _detail!));
      if (chosen == null || !mounted) return;
      weekdays = chosen;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (_added) {
        await TrainingRepository.shared.removeGuide();
      } else {
        await TrainingRepository.shared.addGuide(widget.guide.id, weekdays);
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
    return FitnessTheme(
        child: Scaffold(
            backgroundColor: DSColors.bg,
            appBar: _bar(context),
            body: ListView(
                key: const ValueKey('guide-detail-scroll'),
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                children: [
                  Semantics(
                      header: true,
                      child: Text(copy(guide.title), style: _title)),
                  const SizedBox(height: 6),
                  Text(guideLine(context, guide),
                      style: const TextStyle(
                          fontSize: 15, height: 1.35, color: guideMuted)),
                  if (guide.place != 'GYM' && detail != null)
                    Text(detail.equipment.map(copy).join(' · '),
                        style: const TextStyle(
                            fontSize: 15, height: 1.35, color: guideMuted)),
                  const SizedBox(height: 18),
                  if (detail != null) ...[
                    _tabs(detail),
                    const SizedBox(height: 18),
                    AnimatedSwitcher(
                        duration: DSMotion.duration(context, DSMotion.fast),
                        switchInCurve: DSMotion.contentIn,
                        switchOutCurve: DSMotion.contentOut,
                        layoutBuilder: (current, previous) => Stack(children: [
                              ...previous.map((child) => Positioned(
                                  top: 0, left: 0, right: 0, child: child)),
                              if (current != null) current,
                            ]),
                        child: KeyedSubtree(
                            key: ValueKey(_day),
                            child: _exercises(detail.days[_day]))),
                    const SizedBox(height: 16),
                    Text(
                        copy(
                            'When you reach the most reps on every set, make it a little harder next time.'),
                        style: const TextStyle(
                            fontSize: 13, height: 1.45, color: DSColors.muted)),
                  ] else if (_error != null) ...[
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
                        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                        child: _added
                            ? _removeButton()
                            : GuideButton(
                                key: const ValueKey('guide-submit'),
                                label: copy('Add to my plan'),
                                busy: _busy,
                                onPressed: _submit)))));
  }

  Widget _removeButton() => SizedBox(
      height: 54,
      child: OutlinedButton(
          key: const ValueKey('guide-submit'),
          onPressed: _busy ? null : _submit,
          style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Color(0x4DFFFFFF)),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(17))),
          child: _busy
              ? const CupertinoActivityIndicator()
              : Text(copy('Remove from my plan'),
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.25))));

  /// Three days fill the width; longer weeks scroll sideways.
  Widget _tabs(WorkoutGuide detail) {
    final weekdays = (_added ? widget.active! : detail).weekdays;
    final days = detail.days;
    return LayoutBuilder(builder: (context, box) {
      final width =
          (box.maxWidth - 8 * (days.length - 1)) / days.length.clamp(1, 3);
      return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          physics: const BouncingScrollPhysics(),
          child: Row(children: [
            for (final (index, day) in days.indexed)
              Padding(
                  padding:
                      EdgeInsetsDirectional.only(start: index == 0 ? 0 : 8),
                  child: ConstrainedBox(
                      constraints: BoxConstraints(
                          minWidth: days.length <= 3 ? width : 96),
                      child: Builder(
                          builder: (context) => _tab(
                              context,
                              index,
                              day.name,
                              index < weekdays.length
                                  ? weekdays[index]
                                  : null)))),
          ]));
    });
  }

  Widget _tab(BuildContext context, int index, String name, int? weekday) {
    final selected = index == _day;
    return Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
            key: ValueKey('guide-section-$index'),
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (selected) return;
              HapticFeedback.selectionClick();
              setState(() => _day = index);
              // Only the row of days moves, not the page.
              Scrollable.of(context).position.ensureVisible(
                  context.findRenderObject()!,
                  alignment: .5,
                  duration: DSMotion.duration(context, DSMotion.regular),
                  curve: DSMotion.effects);
            },
            child: AnimatedContainer(
                duration: DSMotion.duration(context, DSMotion.selection),
                padding: const EdgeInsets.fromLTRB(13, 10, 13, 11),
                decoration: BoxDecoration(
                    color: selected ? Colors.white : DSColors.bgCard,
                    borderRadius: BorderRadius.circular(15)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (weekday != null)
                        Text(guideWeekday(context, weekday),
                            style: TextStyle(
                                fontSize: 12,
                                height: 1.3,
                                fontWeight: FontWeight.w500,
                                color: selected
                                    ? const Color(0xFF666666)
                                    : DSColors.muted)),
                      const SizedBox(height: 1),
                      Text(copy(name),
                          maxLines: 1,
                          style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.3,
                              color: selected
                                  ? Colors.black
                                  : const Color(0xFFC9C9C9))),
                    ]))));
  }

  Widget _exercises(WorkoutGuideDay day) => Column(children: [
        Row(children: [
          Expanded(
              child: Text(
                  [
                    if (widget.guide.place == 'MIXED') copy(day.placeName),
                    copy('{count} exercises',
                        values: {'count': day.items.length}),
                  ].join(' · '),
                  style: _note)),
          Text(copy('About {minutes} min', values: {'minutes': day.minutes}),
              style: _note),
        ]),
        const SizedBox(height: 8),
        for (final item in day.items)
          GuideExerciseRow(
              key: ValueKey('guide-exercise-${item.id}'),
              item: item,
              onTap: () => Navigator.of(context).push(AppPageRoute<void>(
                  page: ExerciseDetailView(exercise: item.exercise)))),
      ]);
}

/// Which days of the week to train. Pops the chosen days, 1 = Monday.
class GuideDaysSheet extends StatefulWidget {
  final WorkoutGuide guide;
  const GuideDaysSheet({super.key, required this.guide});
  @override
  State<GuideDaysSheet> createState() => _GuideDaysSheetState();
}

class _GuideDaysSheetState extends State<GuideDaysSheet> {
  late final Set<int> _weekdays = widget.guide.weekdays.toSet();
  String copy(String text, {Map<String, Object> values = const {}}) =>
      fitnessText(context, text, values: values);

  void _toggle(int day) {
    HapticFeedback.selectionClick();
    setState(() =>
        _weekdays.contains(day) ? _weekdays.remove(day) : _weekdays.add(day));
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.guide.days, count = widget.guide.dayCount;
    final chosen = _weekdays.toList()..sort();
    final ready = chosen.length == count;
    return FitnessTheme(
        child: SafeArea(
            top: false,
            child: SingleChildScrollView(
                key: const ValueKey('guide-days-sheet'),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          copy('Pick your {count} days',
                              values: {'count': count}),
                          style: const TextStyle(
                              fontSize: 24,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -.7)),
                      const SizedBox(height: 6),
                      Text(
                          copy(count <= 3
                              ? 'Leave a rest day between them if you can.'
                              : 'You rest on the other days.'),
                          style: const TextStyle(
                              fontSize: 15, height: 1.35, color: guideMuted)),
                      const SizedBox(height: 20),
                      Row(children: [
                        for (var day = 1; day <= 7; day++)
                          Expanded(child: _dot(day, _weekdays.contains(day))),
                      ]),
                      const SizedBox(height: 16),
                      // Rows stay in place while days change, so nothing jumps.
                      for (final (index, day) in days.indexed)
                        _row(index < chosen.length ? chosen[index] : null, day),
                      const SizedBox(height: 20),
                      GuideButton(
                          key: const ValueKey('guide-start'),
                          label: ready
                              ? copy('Start this guide')
                              : copy('Choose {count} days',
                                  values: {'count': count}),
                          onPressed: ready
                              ? () => Navigator.of(context).pop(chosen)
                              : null),
                      const SizedBox(height: 14),
                      Center(
                          child: Text(
                              copy('Repeats every week. Remove it any time.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 13, color: DSColors.muted))),
                    ]))));
  }

  Widget _dot(int day, bool selected) => Semantics(
      button: true,
      selected: selected,
      label: guideWeekday(context, day, 'EEEE'),
      excludeSemantics: true,
      onTap: () => _toggle(day),
      child: GestureDetector(
          key: ValueKey('guide-day-$day'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _toggle(day),
          child: SizedBox(
              height: 48,
              child: Center(
                  child: AnimatedContainer(
                      duration: DSMotion.duration(context, DSMotion.selection),
                      width: 43,
                      height: 43,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF2D2D2E)),
                      child: Text(guideWeekday(context, day, 'EEEEE'),
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.black
                                  : const Color(0xFF9A9A9A))))))));

  Widget _row(int? weekday, WorkoutGuideDay day) => Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0x17FFFFFF)))),
      child: Row(children: [
        Expanded(
            flex: 2,
            child: Text(
                weekday == null ? '–' : guideWeekday(context, weekday, 'EEEE'),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: guideMuted))),
        const SizedBox(width: 12),
        Expanded(
            flex: 3,
            child: Text(copy(day.name),
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -.25))),
        const SizedBox(width: 12),
        Text(copy('{minutes} min', values: {'minutes': day.minutes}),
            style: const TextStyle(fontSize: 15, color: guideMuted)),
      ]));
}
