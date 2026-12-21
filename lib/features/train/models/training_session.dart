import 'package:flutter/widgets.dart';
import '../../../core/localization/fitness_copy.dart';
import 'workout_exercise_models.dart';
import 'workout_guide.dart';

class TrainingDay {
  final Map<String, dynamic> json;
  TrainingDay(this.json);

  String get date => json['date'] as String;
  String get name => json['name'] as String? ?? 'Workout';

  /// Guide days have our own names, so only those are translated.
  String displayName(BuildContext context) =>
      json['guideDay'] == true ? fitnessText(context, name) : name;
  String? get planId => json['planId'] as String?;
  bool get hasPlan => planId != null;
  bool get restDay => json['restDay'] == true;
  Map<String, dynamic>? get session =>
      (json['session'] as Map?)?.cast<String, dynamic>();
  bool get started => session != null;
  bool get finished => session?['status'] == 'COMPLETED';
  List<Map<String, dynamic>> get rawItems => (json['items'] as List? ?? [])
      .map((row) => (row as Map).cast<String, dynamic>())
      .toList();
  List<TodayPlanItemModel> get items =>
      rawItems.map(TodayPlanItemModel.fromJson).toList();
  List<Map<String, dynamic>> logs(String itemId) =>
      (rawItems.firstWhere((row) => row['id'] == itemId)['setLogs'] as List? ??
              [])
          .map((row) => (row as Map).cast<String, dynamic>())
          .toList();
  List<Map<String, dynamic>> get week => (json['week'] as List? ?? [])
      .map((row) => (row as Map).cast<String, dynamic>())
      .toList();
  WorkoutGuide? get guide => json['guide'] is Map
      ? WorkoutGuide(Map<String, dynamic>.from(json['guide'] as Map))
      : null;
  List<Map<String, dynamic>> get routines => (json['routines'] as List? ?? [])
      .map((row) => (row as Map).cast<String, dynamic>())
      .toList();
  int get loggedSets => loggedEntries.isNotEmpty
      ? loggedEntries.length
      : (json['summary']?['sets'] as num?)?.toInt() ?? 0;
  int get durationSeconds =>
      (session?['durationSeconds'] as num?)?.toInt() ?? 0;
  int get skipped => (json['summary']?['skipped'] as num?)?.toInt() ?? 0;
  bool get pendingSync => (json['pendingSync'] as num? ?? 0) > 0;
  bool get syncBlocked => json['syncBlocked'] == true;
  bool get allResolved =>
      items.isNotEmpty && items.every((item) => !item.isPending);
  List<Map<String, dynamic>> get loggedEntries => rawItems
      .expand((item) => (item['setLogs'] as List? ?? []).whereType<Map>())
      .where((log) =>
          log['year'] == null ||
          '${log['year']}-${'${log['month']}'.padLeft(2, '0')}-${'${log['day']}'.padLeft(2, '0')}' ==
              date)
      .map((log) => Map<String, dynamic>.from(log))
      .toList();
  int get loggedReps => loggedEntries.fold(
      0, (sum, log) => sum + (log['reps'] as num? ?? 0).toInt());
  int get loadedSets =>
      loggedEntries.where((log) => (log['weight'] as num? ?? 0) > 0).length;
  int get missingLoadSets => items.where((item) => !item.isBodyweight).fold(
      0,
      (sum, item) =>
          sum +
          logs(item.id)
              .where((log) => (log['weight'] as num? ?? 0) <= 0)
              .length);
  double get volume => loggedEntries.isEmpty
      ? (json['summary']?['volume'] as num?)?.toDouble() ?? 0
      : loggedEntries.fold(
          0,
          (sum, log) =>
              sum +
              (log['weight'] as num? ?? 0).toDouble() *
                  (log['reps'] as num? ?? 0).toDouble());
  int get estimatedMinutes => restDay
      ? 0
      : prescribedWorkoutMinutes(
          items, (json['warmup']?['durationMinutes'] as num?)?.toInt() ?? 0);

  static Map<String, dynamic> targets(TodayPlanItemModel item) => {
        'workoutId': item.exercise.id,
        'targetSets': item.targetSets,
        'targetReps': item.targetReps,
        'targetWeight': item.targetWeight,
        'restSeconds': item.restSeconds,
        if (item.setTargets != null) 'setTargets': item.setTargets,
      };
}
