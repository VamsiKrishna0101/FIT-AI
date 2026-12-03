import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../core/components/filter_choices.dart';
import '../models/exercise_catalog_page.dart';
import '../models/exercise_library_copy.dart';

class ExerciseFilterSelection {
  final String? bodyPart, equipment, mediaGender, difficulty;
  const ExerciseFilterSelection(
      this.bodyPart, this.equipment, this.mediaGender, this.difficulty);
}

class ExerciseFilterOptions {
  final List<ExerciseFilterOption> bodyParts, equipment;
  const ExerciseFilterOptions(
      [this.bodyParts = const [], this.equipment = const []]);
}

class ExerciseFiltersSheet extends StatefulWidget {
  const ExerciseFiltersSheet(
      {super.key,
      required this.options,
      required this.initial,
      this.onPreview});
  // Fills in while the sheet is open if the catalog is still on its way.
  final ValueListenable<ExerciseFilterOptions> options;
  final ExerciseFilterSelection initial;
  final ValueChanged<ExerciseFilterSelection>? onPreview;
  @override
  State<ExerciseFiltersSheet> createState() => _ExerciseFiltersSheetState();
}

class _ExerciseFiltersSheetState extends State<ExerciseFiltersSheet> {
  late String? _bodyPart = widget.initial.bodyPart;
  late String? _equipment = widget.initial.equipment;
  late String? _mediaGender = widget.initial.mediaGender;
  late String? _difficulty = widget.initial.difficulty;
  String copy(String text) => exerciseLibraryText(context, text);
  ExerciseFilterSelection get _selection =>
      ExerciseFilterSelection(_bodyPart, _equipment, _mediaGender, _difficulty);

  void _change(VoidCallback change) {
    setState(change);
    widget.onPreview?.call(_selection);
  }

  Widget _choice(String label, String? value,
          List<ExerciseFilterOption> options, ValueChanged<String?> onChanged) =>
      FilterChoices(
          title: copy(label),
          value: value ?? '',
          loading: options.isEmpty,
          options: [
            for (final option in [
              const ExerciseFilterOption('', 'All'),
              if (value != null &&
                  !options.any((option) => option.value == value))
                ExerciseFilterOption(value, value),
              ...options
            ])
              FilterChoice(option.value, copy(option.label),
                  key: ValueKey('filter-$label-${option.value}'))
          ],
          onChanged: (value) =>
              _change(() => onChanged(value.isEmpty ? null : value)));

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<ExerciseFilterOptions>(
          valueListenable: widget.options,
          builder: (context, options, _) => FilterSheetFrame(
                  title: copy('Filters'),
                  applyLabel: copy('Apply filters'),
                  resetLabel: copy('Reset filters'),
                  onApply: () => Navigator.pop(context, _selection),
                  onReset: () => _change(() {
                        _bodyPart = null;
                        _equipment = null;
                        _mediaGender = null;
                        _difficulty = null;
                      }),
                  children: [
                    FilterChoices(
                        title: copy('Difficulty'),
                        value: _difficulty ?? '',
                        options: [
                          for (final entry in const {
                            '': 'All',
                            'BEGINNER': 'Beginner',
                            'INTERMEDIATE': 'Intermediate',
                            'ADVANCED': 'Advanced'
                          }.entries)
                            FilterChoice(entry.key, copy(entry.value),
                                key: ValueKey('filter-Difficulty-${entry.key}'))
                        ],
                        onChanged: (value) => _change(() =>
                            _difficulty = value.isEmpty ? null : value)),
                    _choice('Muscle group', _bodyPart, options.bodyParts,
                        (value) => _bodyPart = value),
                    _choice('Equipment', _equipment, options.equipment,
                        (value) => _equipment = value),
                    FilterChoices(
                        title: copy('Demonstration'),
                        value: _mediaGender ?? '',
                        options: [
                          for (final entry in const {
                            '': 'Profile',
                            'male': 'Male',
                            'female': 'Female'
                          }.entries)
                            FilterChoice(entry.key, copy(entry.value),
                                key: ValueKey('demo-filter-${entry.key}'))
                        ],
                        onChanged: (value) => _change(() =>
                            _mediaGender = value.isEmpty ? null : value)),
                  ]));
}
