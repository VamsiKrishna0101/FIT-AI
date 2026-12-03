import 'package:flutter/material.dart';
import '../../../core/components/filter_choices.dart';
import '../../../core/localization/fitness_copy.dart';
import 'food_art.dart';

const foodSources = {
  'LIBRARY': 'Food library',
  'RECENT': 'Recent',
  'MY_FOODS': 'My foods',
  'MY_MEALS': 'My meals'
};
const foodFocusOptions = {
  'ALL': 'Any nutrition',
  'PROTEIN': 'Higher protein',
  'FIBRE': 'More fibre',
  'LIGHTER': 'Lighter foods'
};
const foodSortOptions = {
  'NAME': 'Name A–Z',
  'PROTEIN': 'Most protein',
  'CALORIES': 'Fewest calories'
};

class FoodFilterSelection {
  const FoodFilterSelection(this.category, this.focus, this.sort,
      {this.source = 'LIBRARY'});
  final String? category;
  final String focus, sort;
  final String source;
}

class FoodLibraryFilters extends StatefulWidget {
  const FoodLibraryFilters({super.key, required this.initial});
  final FoodFilterSelection initial;
  @override
  State<FoodLibraryFilters> createState() => _FoodLibraryFiltersState();
}

class _FoodLibraryFiltersState extends State<FoodLibraryFilters> {
  late String? _category = widget.initial.category;
  late String _focus = widget.initial.focus, _sort = widget.initial.sort;
  late String _source = widget.initial.source;

  Widget _choices(String label, String value, Map<String, String> options,
          ValueChanged<String> changed) =>
      FilterChoices(
          title: fitnessText(context, label),
          value: value,
          options: [
            for (final entry in options.entries)
              FilterChoice(entry.key, fitnessText(context, entry.value),
                  key: ValueKey('food-filter-$label-${entry.key}'))
          ],
          onChanged: (value) => setState(() => changed(value)));

  @override
  Widget build(BuildContext context) => FilterSheetFrame(
          title: fitnessText(context, 'Filters'),
          applyLabel: fitnessText(context, 'Apply filters'),
          resetLabel: fitnessText(context, 'Clear filters'),
          onApply: () => Navigator.pop(context,
              FoodFilterSelection(_category, _focus, _sort, source: _source)),
          onReset: () => setState(() {
                _category = null;
                _source = 'LIBRARY';
                _focus = 'ALL';
                _sort = 'NAME';
              }),
          children: [
            _choices('Show', _source, foodSources, (value) {
              _source = value;
              _category = null;
            }),
            _choices(
                'Food type',
                _category ?? 'ALL',
                {'ALL': 'All categories', ...foodCategories},
                (value) => _category = value == 'ALL' ? null : value),
            _choices('Nutrition focus', _focus, foodFocusOptions,
                (value) => _focus = value),
            _choices(
                'Sort by', _sort, foodSortOptions, (value) => _sort = value),
          ]);
}
