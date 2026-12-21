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
  static const levelNotes = {
    'BEGINNER': 'New to training, or back after a break.',
    'INTERMEDIATE': 'You have trained for 6 months or more.',
    'EXPERT': 'You have trained for years and recover well.',
  };
  static const placeNames = {
    'GYM': 'Gym',
    'HOME': 'At home',
    'MIXED': 'Gym + home',
  };

  String get id => json['id'] as String;
  String get level => json['level'] as String;
  String get place => json['place'] as String;
  String get levelName => levelNames[level] ?? level;
  String get placeName => placeNames[place] ?? place;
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
