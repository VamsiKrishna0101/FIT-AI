import 'workout_exercise_models.dart';

/// A ready-made week. It is the same for everyone and repeats until removed.
class WorkoutGuide {
  final Map<String, dynamic> json;
  const WorkoutGuide(this.json);

  static const levelNames = {
    'BEGINNER': 'Beginner',
    'INTERMEDIATE': 'Intermediate',
    'EXPERT': 'Expert',
  };
  static const placeNames = {
    'GYM': 'Gym',
    'HOME': 'At home',
    'MIXED': 'Gym and home',
  };

  String get id => json['id'] as String;
  String get level => json['level'] as String;
  String get place => json['place'] as String;
  String get levelName => levelNames[level] ?? level;
  String get placeName => placeNames[place] ?? place;

  /// What the week is made of, for example "Push, pull, legs and core".
  String get title => level == 'BEGINNER'
      ? (dayCount > 3
          ? 'Chest, back, legs and shoulders'
          : 'Chest, back and legs')
      : switch (dayCount) {
          5 => 'Push, pull, legs, upper, lower',
          6 => 'Push, pull, legs twice',
          _ => 'Push, pull, legs and core',
        };

  /// Three exercises that show the guide on its card, as (day, exercise).
  /// Guides that share days get different ones, so no two cards look the same.
  List<WorkoutExerciseModel> get cover {
    final days = this.days;
    if (days.isEmpty) return const [];
    final picks = switch (dayCount) {
      3 => const [(0, 0), (1, 0), (2, 0)],
      5 when level == 'BEGINNER' => const [(0, 1), (4, 0), (2, 1)],
      5 => const [(0, 0), (1, 0), (2, 0)],
      6 => const [(3, 0), (4, 0), (5, 0)],
      _ => const [(0, 1), (1, 1), (6, 0)],
    };
    return [
      for (final (day, index) in picks)
        if (day < days.length && index < days[day].items.length)
          days[day].items[index].exercise
    ];
  }

  int get dayCount => (json['dayCount'] as num).toInt();
  int get minMinutes => (json['minMinutes'] as num? ?? 0).toInt();
  int get maxMinutes => (json['maxMinutes'] as num? ?? 0).toInt();

  /// "Gym equipment · Dumbbells and a band"
  List<String> get equipment =>
      (json['equipment'] as String? ?? '').split(' · ');

  /// 1 = Monday.
  List<int> get weekdays => (json['weekdays'] as List? ?? [])
      .map((day) => (day as num).toInt())
      .toList();
  List<WorkoutGuideDay> get days => (json['days'] as List? ?? [])
      .map((day) => WorkoutGuideDay(Map<String, dynamic>.from(day as Map)))
      .toList();
}

class WorkoutGuideDay {
  final Map<String, dynamic> json;
  const WorkoutGuideDay(this.json);
  String get name => json['name'] as String;
  String get placeName => WorkoutGuide.placeNames[json['place']] ?? '';
  int get minutes => (json['minutes'] as num? ?? 0).toInt();
  List<TodayPlanItemModel> get items => (json['items'] as List? ?? [])
      .map((row) =>
          TodayPlanItemModel.fromJson(Map<String, dynamic>.from(row as Map)))
      .toList();
}
