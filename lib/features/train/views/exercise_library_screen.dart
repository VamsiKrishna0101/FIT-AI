import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/components/library_new_button.dart';
import '../../../core/theme/ds_motion.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/localization/language_manager.dart';
import '../../../core/theme/fitness_theme.dart';
import '../components/add_exercise_sheet.dart';
import '../components/exercise_thumbnail.dart';
import '../components/exercise_library_parts.dart';
import '../../profile/repositories/settings_repository.dart';
import '../components/selected_exercises_strip.dart';
import '../models/exercise_catalog_page.dart';
import '../models/exercise_library_copy.dart';
import '../models/workout_exercise_models.dart';
import '../repositories/workout_repository.dart';
import 'exercise_detail_view.dart';

/// Test and preview hook; [muscle] and [gear] are library tile and chip ids.
typedef ExercisePageLoader = Future<ExerciseCatalogPage> Function(
    int page,
    String search,
    String? muscle,
    String? gear,
    String? mediaGender,
    bool refresh);

class ExerciseLibraryView extends StatefulWidget {
  final VoidCallback onExerciseAdded;
  final List<WorkoutExerciseModel>? initialExercises;
  final Future<bool> Function(WorkoutExerciseModel)? addToWorkout;
  final ValueChanged<WorkoutExerciseModel>? onSelect;
  final ValueChanged<List<WorkoutExerciseModel>>? onSelectMany;
  final ExercisePageLoader? pageLoader;
  // Browsing with checkboxes: rows still open, ticked rows are added to today.
  final bool browseSelect;
  // Kept for callers that select a dated workout; dates are never shown here.
  final String? workoutDate;
  const ExerciseLibraryView(
      {super.key,
      required this.onExerciseAdded,
      this.initialExercises,
      this.addToWorkout,
      this.onSelect,
      this.onSelectMany,
      this.pageLoader,
      this.browseSelect = false,
      this.workoutDate});
  @override
  State<ExerciseLibraryView> createState() => _ExerciseLibraryViewState();
}

class _ExerciseLibraryViewState extends State<ExerciseLibraryView> {
  final _search = TextEditingController(), _scroll = ScrollController();
  Timer? _debounce;
  List<WorkoutExerciseModel> _exercises = [];
  // Everything seen on this screen, so a filter answers before the network.
  final _known = <String, WorkoutExerciseModel>{};
  final _selected = <String, WorkoutExerciseModel>{};
  final _added = <String>{}, _adding = <String>{};
  // Which pick is saving now, for "Adding 2 of 3…".
  int _savingIndex = 0, _savingTotal = 0;
  bool _slow = false;
  // The muscle tile opened (null = the start screen), equipment chip, toggle.
  String? _muscle, _gear, _error, _moreError, _saveError;
  String? _level; // BEGINNER, INTERMEDIATE or ADVANCED
  // Women see the female figure and female demonstrations.
  bool? _female = _lastFemale;
  static bool? _lastFemale;
  Map<String, int> _counts = const {};
  List<WorkoutExerciseModel> _recent = const [];
  String _lastSearch = '', _locale = '';
  int _page = 0, _totalPages = 0, _request = 0;
  bool _loading = true,
      _loadingMore = false,
      _committing = false,
      _handedOff = false;
  static const _pageSize = 24;
  bool get _picker =>
      widget.onSelect != null ||
      widget.onSelectMany != null ||
      widget.addToWorkout != null;
  bool get _multiple =>
      widget.onSelectMany != null ||
      widget.addToWorkout != null ||
      widget.browseSelect;
  bool get _selectable => _picker || widget.browseSelect;
  bool get _footerVisible =>
      _picker || (_selectable && (_selected.isNotEmpty || _committing));
  bool get _live =>
      widget.pageLoader == null && widget.initialExercises == null;
  bool get _filtered => _gear != null || _level != null;
  bool get _home => _muscle == null && _search.text.trim().isEmpty;
  String copy(String text) => exerciseLibraryText(context, text);

  @override
  void initState() {
    super.initState();
    _locale = LanguageManager.shared.currentLanguage.code;
    _search.addListener(_searchChanged);
    _scroll.addListener(_scrolled);
    LanguageManager.shared.addListener(_languageChanged);
    unawaited(_load());
    if (_live) {
      unawaited(_showCached());
      _counts = MuscleCounts.last ?? const {};
      unawaited(MuscleCounts.load(WorkoutRepository.shared.getMuscleCounts)
          .then((counts) {
        if (mounted && counts.isNotEmpty) setState(() => _counts = counts);
      }));
      unawaited(ExerciseRecents.load().then((recent) {
        if (mounted) setState(() => _recent = recent);
      }));
      unawaited(_loadGender());
      MuscleArtCache.warm(_female ?? false);
    } else if (widget.initialExercises != null) {
      _counts = {
        for (final muscle in libraryMuscles)
          muscle.id: widget.initialExercises!
              .where((e) => libraryMuscleOf(e)?.id == muscle.id)
              .length
      };
    }
  }

  Future<void> _loadGender() async {
    try {
      final gender = (await SettingsRepository().profile())['gender']
          ?.toString()
          .toUpperCase();
      if (gender != 'MALE' && gender != 'FEMALE') return;
      _lastFemale = gender == 'FEMALE';
      MuscleArtCache.warm(_lastFemale!);
      if (mounted && _female != _lastFemale) {
        setState(() => _female = _lastFemale);
      }
    } catch (_) {/* The server still picks demos from the profile. */}
  }

  void _remember(Iterable<WorkoutExerciseModel> exercises) {
    if (!_live || exercises.isEmpty) return;
    unawaited(ExerciseRecents.add(exercises).then((recent) {
      if (mounted) setState(() => _recent = recent);
    }));
  }

  Future<void> _showCached() async {
    final page = await WorkoutRepository.shared.cachedFirstExercisePage();
    if (!mounted || page == null) return;
    _know(page.exercises);
    if (_home) return;
    if (_loading && _exercises.isEmpty) {
      setState(() => _exercises = _knownMatches());
    }
  }

  void _know(List<WorkoutExerciseModel> exercises) {
    for (final exercise in exercises) {
      _known[exercise.id] = exercise;
    }
  }

  List<WorkoutExerciseModel> _knownMatches() => (_known.values
          .where(_matches)
          .toList()
        ..sort((a, b) => a.displayName.compareTo(b.displayName)))
      .take(_pageSize)
      .toList();

  void _searchChanged() {
    final query = _search.text.trim();
    if (query == _lastSearch) {
      return;
    }
    _lastSearch = query;
    _reload(debounce: true);
  }

  void _reload({bool debounce = false}) {
    _debounce?.cancel();
    ++_request; // Invalidate both a previous search and any pending next page.
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _moreError = null;
      if (!debounce) _exercises = _knownMatches();
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (debounce) {
      _debounce =
          Timer(const Duration(milliseconds: 220), () => unawaited(_load()));
    } else {
      unawaited(_load());
    }
  }

  void _languageChanged() {
    final locale = LanguageManager.shared.currentLanguage.code;
    if (_locale == locale) {
      return;
    }
    _locale = locale;
    _exercises = [];
    _known.clear();
    _selected.clear();
    _reload();
  }

  Future<ExerciseCatalogPage> _fetchPage(int page,
      {bool refresh = false}) async {
    if (widget.pageLoader != null) {
      return widget.pageLoader!(
          page, _search.text.trim(), _muscle, _gear, null, refresh);
    }
    if (widget.initialExercises == null) {
      return WorkoutRepository.shared.getExercisePage(
          page: page,
          pageSize: _pageSize,
          search: _search.text.trim(),
          muscle: _muscle,
          gear: _gear,
          difficulty: _level,
          forceRefresh: refresh);
    }
    final all = widget.initialExercises!;
    final filtered = all.where(_matches).toList();
    List<ExerciseFilterOption> options(Iterable<String> values) =>
        (values.toSet().toList()..sort())
            .map((s) => ExerciseFilterOption(s, s))
            .toList();
    return ExerciseCatalogPage(
        exercises:
            filtered.skip((page - 1) * _pageSize).take(_pageSize).toList(),
        page: page,
        total: filtered.length,
        totalPages: (filtered.length / _pageSize).ceil(),
        bodyParts: options(all.map((e) => e.bodyPart)),
        equipment: options(all.map((e) => e.equipment)));
  }

  Future<void> _load({bool refresh = false}) async {
    _debounce?.cancel();
    final request = ++_request;
    if (_home) {
      // The start screen only asks for a muscle; nothing to fetch yet.
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = null;
        _moreError = null;
        _exercises = [];
        _page = 0;
        _totalPages = 0;
      });
      return;
    }
    setState(() {
      _loading = true;
      _loadingMore = false;
      _error = null;
      _moreError = null;
    });
    try {
      final result = await _fetchPage(1, refresh: refresh);
      if (!mounted || request != _request) {
        return;
      }
      setState(() {
        _exercises = result.exercises;
        _page = 1;
        _totalPages = result.exercises.isEmpty ? 1 : result.totalPages;
        _know(result.exercises);
        _loading = false;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          if (_live) _exercises = _knownMatches();
          if (_live && _exercises.isNotEmpty) {
            // Keep what is on this phone; Retry loads the first page again.
            _page = 0;
            _totalPages = 1;
            _moreError = 'Could not load more exercises.';
          } else {
            _exercises = [];
            _error = 'Could not load exercises.';
          }
        });
      }
    }
  }

  void _scrolled() {
    if (_scroll.hasClients &&
        _scroll.position.hasContentDimensions &&
        _scroll.position.extentAfter < 360 &&
        ModalRoute.of(context)?.isCurrent != false) {
      unawaited(_loadMore());
    }
  }

  Future<void> _loadMore({bool retry = false}) async {
    if (_home ||
        _loading ||
        _error != null ||
        _exercises.isEmpty ||
        _loadingMore ||
        _committing ||
        _page >= _totalPages ||
        (!retry && _moreError != null)) {
      return;
    }
    final request = _request, next = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final result = await _fetchPage(next, refresh: retry);
      if (!mounted || request != _request) {
        return;
      }
      final ids = _exercises.map((e) => e.id).toSet();
      setState(() {
        _exercises = [
          ..._exercises,
          ...result.exercises.where((e) => ids.add(e.id))
        ];
        _know(result.exercises);
        _page = next;
        _totalPages = result.exercises.isEmpty ? next : result.totalPages;
      });
      // Keep the request locked until the appended rows have updated the scroll
      // dimensions. A bounce at the old end must not fetch another page.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && request == _request) {
        setState(() => _loadingMore = false);
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _loadingMore = false;
          _moreError = 'Could not load more exercises.';
        });
      }
    }
  }

  bool _matches(WorkoutExerciseModel exercise) {
    final query = _search.text.trim().toLowerCase();
    return (_muscle == null || libraryMuscleOf(exercise)?.id == _muscle) &&
        (_gear == null || libraryGearById(_gear)?.matches(exercise) == true) &&
        (_level == null || exercise.difficulty.toUpperCase() == _level) &&
        (query.isEmpty ||
            [
              exercise.displayName,
              exercise.canonicalName ?? '',
              exercise.bodyPartLabel ?? exercise.bodyPart,
              exercise.targetLabel ?? exercise.target,
              exercise.equipmentLabel ?? exercise.equipment,
              exercise.muscleGroup ?? ''
            ].any((text) => text.toLowerCase().contains(query)));
  }

  void _toggle(WorkoutExerciseModel exercise) {
    if (_committing || _handedOff || _added.contains(exercise.id)) {
      return;
    }
    setState(() {
      _saveError = null;
      if (_selected.remove(exercise.id) == null) {
        if (!_multiple) _selected.clear();
        _selected[exercise.id] = exercise;
      }
    });
  }

  Future<bool> _saveOne(WorkoutExerciseModel exercise) async {
    if (_adding.contains(exercise.id) || _added.contains(exercise.id)) {
      return false;
    }
    setState(() => _adding.add(exercise.id));
    var success = false;
    try {
      success = widget.addToWorkout != null
          ? await widget.addToWorkout!(exercise)
              .timeout(const Duration(seconds: 25))
          : await WorkoutRepository.shared.addWorkoutItem(
              workoutId: exercise.id,
              targetSets: 3,
              targetReps: '10',
              targetWeight: 0,
              restSeconds: 90)
          .timeout(const Duration(seconds: 25));
    } on TimeoutException {
      _slow = true;
    } catch (_) {/* Keep an unconfirmed exercise available for retry. */}
    if (mounted) {
      setState(() {
        _adding.remove(exercise.id);
        if (success) _added.add(exercise.id);
      });
    }
    if (success) _remember([exercise]);
    return success;
  }

  Future<bool> _addFromDetail(WorkoutExerciseModel exercise) async {
    final success = await _saveOne(exercise);
    if (!mounted) {
      return success;
    }
    if (success) widget.onExerciseAdded();
    if (success) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(copy('Added to your plan'))));
    }
    return success;
  }

  Future<void> _confirmSelection() async {
    if (_committing || _handedOff || _selected.isEmpty) {
      return;
    }
    FocusScope.of(context).unfocus();
    final chosen = _selected.values.toList();
    setState(() {
      _committing = true;
      _saveError = null;
      _slow = false;
    });
    try {
      if (widget.onSelect != null || widget.onSelectMany != null) {
        _remember(chosen);
      }
      if (widget.onSelectMany != null) {
        _handedOff = true;
        widget.onSelectMany!(chosen);
        return;
      }
      if (widget.onSelect != null) {
        _handedOff = true;
        widget.onSelect!(chosen.single);
        return;
      }
      var saved = 0;
      String? reason;
      // Save every pick; one refused exercise must not block the rest.
      for (final exercise in chosen) {
        if (mounted) {
          setState(() {
            _savingIndex++;
            _savingTotal = chosen.length;
          });
        }
        if (await _saveOne(exercise)) {
          saved++;
          if (mounted) {
            setState(() => _selected.remove(exercise.id));
          }
        } else if (widget.addToWorkout == null) {
          reason ??= WorkoutRepository.shared.lastAddError;
        }
        if (!mounted) {
          return;
        }
      }
      if (saved > 0) widget.onExerciseAdded();
      if (!mounted) {
        return;
      }
      if (_selected.isEmpty) {
        if (_picker && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(saved == 1
                  ? copy('Added to your plan')
                  : exerciseLibraryText(
                      context, '{count} exercises added to today',
                      values: {'count': saved}))));
        }
      } else {
        setState(() => _saveError = reason ??
            (_slow
                ? 'The server is taking too long. Check your connection and try again.'
                : 'Some exercises could not be added. Try again.'));
      }
    } finally {
      if (mounted) {
        setState(() {
          _committing = false;
          _savingIndex = 0;
          _savingTotal = 0;
        });
      }
    }
  }

  Future<void> _open(WorkoutExerciseModel exercise) async {
    var selected = false;
    final route = AppPageRoute<void>(
        page: ExerciseDetailView(
      exercise: exercise,
      female: _female,
      addLabel: _picker ? 'Select exercise' : 'Add to today',
      onAddToPlan: _added.contains(exercise.id)
          ? null
          : () async {
              if (_picker) {
                selected = true;
                return true;
              }
              return _addFromDetail(exercise);
            },
    ));
    if (!_picker) _remember([exercise]);
    await Navigator.of(context).push(route);
    await route.completed;
    if (!mounted) {
      return;
    }
    if (selected && !_selected.containsKey(exercise.id)) _toggle(exercise);
    _scrolled();
  }

  void _openMuscle(String id) {
    if (_committing) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _muscle = id;
      _gear = null;
      _level = null;
    });
    _reload();
  }

  void _leaveMuscle() {
    if (_committing || _muscle == null) return;
    setState(() {
      _muscle = null;
      _gear = null;
      _level = null;
    });
    _reload();
  }

  void _setGear(String? id) {
    if (_committing || _gear == id) return;
    setState(() => _gear = id);
    _reload();
  }

  void _setLevel(String? level) {
    if (_committing || _level == level) return;
    setState(() => _level = level);
    _reload();
  }


  void _reset() {
    if (_committing) return;
    setState(() {
      _gear = null;
      _level = null;
    });
    _reload();
  }

  void _custom() => showModalBottomSheet<void>(
      sheetAnimationStyle: DSMotion.sheetStyle(context),
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FitnessTheme(
          child: AddExerciseSheet(
              startCustom: true, onExerciseAdded: widget.onExerciseAdded)));

  @override
  void dispose() {
    LanguageManager.shared.removeListener(_languageChanged);
    _search.removeListener(_searchChanged);
    _search.dispose();
    _scroll.removeListener(_scrolled);
    _scroll.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Widget _toolbar() => Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
      child: TextField(
          key: const ValueKey('exercise-search'),
          controller: _search,
          enabled: !_committing,
          textInputAction: TextInputAction.search,
          style: const TextStyle(fontSize: 15),
          onSubmitted: (_) {
            FocusScope.of(context).unfocus();
            unawaited(_load());
          },
          decoration: InputDecoration(
            hintText: copy('Search exercises'),
            hintStyle: const TextStyle(color: FitnessTheme.muted, fontSize: 15),
            filled: true,
            fillColor: DSColors.bgCard,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            prefixIcon: const Icon(CupertinoIcons.search,
                size: 18, color: FitnessTheme.muted),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: copy('Clear search'),
                    onPressed: _committing ? null : _search.clear,
                    icon: const Icon(CupertinoIcons.xmark_circle_fill,
                        size: 17, color: FitnessTheme.muted)),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: DSColors.border, width: .7)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: DSColors.border, width: .7)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: DSColors.borderHi)),
          )));

  Widget _card(WorkoutExerciseModel exercise) => ExerciseGridCard(
      key: ValueKey('exercise-${exercise.id}'),
      exercise: exercise,
      female: _female ?? false,
      selectable: _selectable,
      selected: _selected.containsKey(exercise.id),
      added: _added.contains(exercise.id),
      enabled: !_committing && !_handedOff,
      onOpen: () => _open(exercise),
      onToggle: () => _toggle(exercise));

  Widget _recentRow() => SizedBox(
      key: const ValueKey('exercise-recent'),
      height: 40,
      child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          itemCount: _recent.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, index) {
            final exercise = _recent[index];
            return RecentExercisePill(
                key: ValueKey('recent-exercise-${exercise.id}'),
                exercise: exercise,
                selectable: _selectable,
                selected: _selected.containsKey(exercise.id) ||
                    _added.contains(exercise.id),
                onTap: _committing || _handedOff
                    ? null
                    : _selectable
                        ? () => _toggle(exercise)
                        : () => _open(exercise));
          }));

  Widget _chips() {
    final gear = libraryGearById(_gear);
    const levels = ['BEGINNER', 'INTERMEDIATE', 'ADVANCED'];
    String levelLabel(String id) =>
        copy(id[0] + id.substring(1).toLowerCase());
    return Padding(
        key: const ValueKey('exercise-chips'),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(children: [
          Flexible(
              child: LibraryDropdown(
                  key: const ValueKey('gear-filter'),
                  label: gear == null ? copy('Equipment') : copy(gear.label),
                  active: gear != null,
                  value: _gear ?? 'all',
                  options: [
                    ('all', copy('Any equipment')),
                    for (final option in libraryGear)
                      (option.id, copy(option.label)),
                  ],
                  onSelected: _committing
                      ? null
                      : (id) => _setGear(id == 'all' ? null : id))),
          const SizedBox(width: 8),
          Flexible(
              child: LibraryDropdown(
                  key: const ValueKey('level-filter'),
                  label: _level == null ? copy('Level') : levelLabel(_level!),
                  active: _level != null,
                  value: _level ?? 'all',
                  options: [
                    ('all', copy('All levels')),
                    for (final level in levels) (level, levelLabel(level)),
                  ],
                  onSelected: _committing
                      ? null
                      : (id) => _setLevel(id == 'all' ? null : id))),
        ]));
  }

  List<Widget> _muscleGrid() => [
        LibrarySectionTitle(copy('Muscle groups'),
            trailing: '${libraryMuscles.length}'),
        SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            sliver: SliverLayoutBuilder(builder: (context, constraints) {
              final width = (constraints.crossAxisExtent - 16) / 3;
              return SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: MuscleTile.extent(context, width)),
                  itemCount: libraryMuscles.length,
                  itemBuilder: (_, index) {
                    final muscle = libraryMuscles[index];
                    return MuscleTile(
                        key: ValueKey('muscle-tile-${muscle.id}'),
                        muscle: muscle,
                        count: _counts[muscle.id],
                        female: _female ?? false,
                        onTap: () => _openMuscle(muscle.id));
                  });
            })),
      ];

  Widget _exerciseGrid() => SliverPadding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
      sliver: SliverLayoutBuilder(builder: (context, constraints) {
        final width = (constraints.crossAxisExtent - 8) / 2;
        return SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                mainAxisExtent: ExerciseGridCard.extent(context, width)),
            itemCount: _exercises.length,
            itemBuilder: (_, index) => _card(_exercises[index]));
      }));

  Widget _empty() => Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
            color: DSColors.bgCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DSColors.border, width: .7)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(copy(_error ?? 'No exercises found'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w500)),
              const SizedBox(height: 6),
              Text(
                  copy(_error == null
                      ? 'Try another search or filter.'
                      : 'Check your connection and try again.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: FitnessTheme.muted, fontSize: 13, height: 1.4)),
              const SizedBox(height: 12),
              if (_error != null)
                TextButton(
                    onPressed: () => _load(refresh: true),
                    child: Text(copy('Retry')))
              else if (_filtered)
                TextButton(onPressed: _reset, child: Text(copy('Reset filters')))
              else if (_search.text.isNotEmpty && !_picker)
                OutlinedButton.icon(
                    key: const ValueKey('create-custom-exercise'),
                    onPressed: _committing ? null : _custom,
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 44),
                        side: const BorderSide(color: Color(0xFF4A4A4E)),
                        shape: const StadiumBorder()),
                    icon: const Icon(CupertinoIcons.add, size: 16),
                    label: Text(copy('Create custom exercise'),
                        style: const TextStyle(
                            fontSize: 14.5, fontWeight: FontWeight.w600)))
              else if (_search.text.isNotEmpty)
                TextButton(
                    onPressed: _search.clear,
                    child: Text(copy('Clear search'))),
            ],
          ),
        ),
      ));

  Widget _selectionFooter() {
    final label = _selected.isEmpty
        ? copy(_multiple ? 'Select exercises' : 'Select an exercise')
        : exerciseLibraryText(
            context,
            _selected.length == 1
                ? 'Add {count} exercise'
                : 'Add {count} exercises',
            values: {'count': _selected.length});
    return DecoratedBox(
        decoration: const BoxDecoration(color: FitnessTheme.canvas),
        child: SafeArea(
            top: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_saveError != null)
                        Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text(copy(_saveError!),
                                style: const TextStyle(
                                    color: FitnessTheme.coral,
                                    fontSize: 12,
                                    height: 1.35))),
                      FilledButton(
                          key: const ValueKey('confirm-exercise-selection'),
                          onPressed:
                              _committing || _handedOff || _selected.isEmpty
                                  ? null
                                  : _confirmSelection,
                          style: FilledButton.styleFrom(
                              backgroundColor: FitnessTheme.silver,
                              foregroundColor: FitnessTheme.canvas,
                              // Stays white while saving so it reads as busy, not off.
                              disabledBackgroundColor: _committing
                                  ? FitnessTheme.silver
                                  : DSColors.bgRaised,
                              disabledForegroundColor: _committing
                                  ? FitnessTheme.canvas
                                  : FitnessTheme.muted,
                              minimumSize: const Size(double.infinity, 54),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 14),
                              shape: const StadiumBorder()),
                          child: _committing
                              ? SavingLabel(_savingTotal > 1
                                  ? exerciseLibraryText(
                                      context, 'Adding {index} of {count}…',
                                      values: {
                                          'index': _savingIndex,
                                          'count': _savingTotal
                                        })
                                  : copy('Adding…'))
                              : Text(label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      height: 1.3,
                                      fontWeight: FontWeight.w700))),
                    ]))));
  }

  @override
  Widget build(BuildContext context) {
    final muscle = libraryMuscleById(_muscle);
    final muscleCount = muscle == null ? null : _counts[muscle.id];
    return FitnessTheme(
        child: PopScope<Object?>(
      canPop: !_committing && _muscle == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leaveMuscle();
      },
      child: Scaffold(
        backgroundColor: FitnessTheme.canvas,
        appBar: AppBar(
          centerTitle: false,
          titleSpacing: 0,
          backgroundColor: FitnessTheme.canvas,
          surfaceTintColor: Colors.transparent,
          title: muscle == null
              ? Text(copy('Exercises'),
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -.4))
              : Column(
                  key: ValueKey('exercise-muscle-title-${muscle.id}'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                      Text(copy(muscle.label),
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -.4)),
                      if (muscleCount != null)
                        Text(
                            exerciseLibraryText(context, '{count} exercises',
                                values: {'count': muscleCount}),
                            style: const TextStyle(
                                fontSize: 12.5, color: FitnessTheme.muted)),
                    ]),
          leading: IconButton(
              tooltip: copy('Back'),
              icon: const Icon(CupertinoIcons.chevron_left, size: 21),
              onPressed: _committing
                  ? null
                  : _muscle != null
                      ? _leaveMuscle
                      : () => Navigator.of(context).maybePop()),
          actions: [
            if (!_picker)
              LibraryNewButton(
                  key: const ValueKey('new-exercise'),
                  label: copy('New'),
                  onPressed: _committing ? null : _custom),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
            top: false,
            bottom: !_footerVisible,
            child: Column(children: [
              _toolbar(),
              if (_selectable)
                SelectedExercisesStrip(
                    exercises: _selected.values.toList(),
                    onRemove: _committing || _handedOff ? null : _toggle),
              SizedBox(
                  height: 1,
                  child: _loading && _exercises.isNotEmpty
                      ? const LinearProgressIndicator(
                          key: ValueKey('exercise-search-progress'),
                          minHeight: 1,
                          color: FitnessTheme.silver,
                          backgroundColor: Colors.transparent)
                      : null),
              Expanded(
                  child: RefreshIndicator(
                color: FitnessTheme.silver,
                onRefresh: () => _load(refresh: true),
                child: CustomScrollView(
                  key: const ValueKey('exercise-scroll'),
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  slivers: [
                    if (_home) ...[
                      if (_recent.isNotEmpty) ...[
                        SliverToBoxAdapter(
                            child: LibrarySectionTitle(copy('Recent'))),
                        SliverToBoxAdapter(child: _recentRow()),
                      ],
                      ..._muscleGrid().map((part) => part is SliverPadding
                          ? part
                          : SliverToBoxAdapter(child: part)),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
                    ] else
                      SliverToBoxAdapter(
                          child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: _chips())),
                    if (_home)
                      const SliverToBoxAdapter(child: SizedBox.shrink())
                    else if (_loading && _exercises.isEmpty)
                      const SliverToBoxAdapter(
                          child: Padding(
                              padding: EdgeInsets.all(40),
                              child:
                                  Center(child: CupertinoActivityIndicator())))
                    else if (_error != null || _exercises.isEmpty)
                      SliverToBoxAdapter(child: _empty())
                    else ...[
                      _exerciseGrid(),
                      SliverToBoxAdapter(
                          child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: _loadingMore
                                  ? const Center(
                                      child: CupertinoActivityIndicator())
                                  : _moreError != null
                                      ? Column(children: [
                                          Text(copy(_moreError!),
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: FitnessTheme.muted)),
                                          TextButton(
                                              key: const ValueKey(
                                                  'retry-exercise-page'),
                                              onPressed: () =>
                                                  _loadMore(retry: true),
                                              child: Text(copy('Retry')))
                                        ])
                                      : const SizedBox(height: 8))),
                    ],
                  ],
                ),
              )),
            ])),
        bottomNavigationBar: _footerVisible ? _selectionFooter() : null,
      ),
    ));
  }
}

class ExercisePoster extends StatelessWidget {
  final WorkoutExerciseModel exercise;
  final double size;
  const ExercisePoster({super.key, required this.exercise, this.size = 52});
  @override
  Widget build(BuildContext context) =>
      ExerciseThumbnail(exercise: exercise, size: size);
}
