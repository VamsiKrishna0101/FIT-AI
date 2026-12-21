import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/fitness_copy.dart';
import '../../models/body_map_models.dart';

/// Shared look for the muscle sheet and the muscle screen: Apple-style type,
/// black and white only.
abstract final class MuscleUi {
  static const card = Color(0xFF1C1C1F);
  static const line = Color(0x17FFFFFF);
  static const line2 = Color(0x29FFFFFF);
  static const muted = Color(0xFF8E8E93);

  static const title = TextStyle(
      fontSize: 28,
      height: 1.1,
      fontWeight: FontWeight.w700,
      letterSpacing: -.5,
      color: Colors.white);
  static const big = TextStyle(
      fontSize: 28,
      height: 1.1,
      fontWeight: FontWeight.w600,
      letterSpacing: -.6,
      color: Colors.white,
      fontFeatures: [FontFeature.tabularFigures()]);
  static const unit = TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w500,
      letterSpacing: -.2,
      color: muted);
  static const sub = TextStyle(
      fontSize: 15,
      height: 1.35,
      fontWeight: FontWeight.w400,
      letterSpacing: -.2,
      color: muted);
  static const small = TextStyle(
      fontSize: 13,
      height: 1.35,
      fontWeight: FontWeight.w500,
      letterSpacing: -.1,
      color: muted);
  static const name = TextStyle(
      fontSize: 15,
      height: 1.3,
      fontWeight: FontWeight.w600,
      letterSpacing: -.2,
      color: Colors.white);
  static const section = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -.4,
      color: Colors.white);

  /// This week's target: the plan's direct sets, or a suggested 10.
  static (int, bool) target(BodyMapRegion? r) =>
      (r?.plannedSets ?? 0) > 0 ? (r!.plannedSets, true) : (10, false);

  /// "Trained today", "Trained yesterday", "Trained 3 days ago".
  static String? lastTrained(BuildContext context, String? date) {
    final d = date == null ? null : DateTime.tryParse(date);
    if (d == null) return null;
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(d.year, d.month, d.day))
        .inDays;
    if (days <= 0) return fitnessText(context, 'Trained today');
    if (days == 1) return fitnessText(context, 'Trained yesterday');
    return fitnessText(context, 'Trained {count} days ago',
        values: {'count': days});
  }

  static String _num(num v) => NumberFormat.decimalPattern().format(v);

  /// "3 × 10 · Bodyweight", "3 sets · 30 reps · 20 kg".
  static String setsLine(BuildContext context, List<Map> sets) {
    if (sets.isEmpty) return '';
    final reps = sets.map((s) => (s['reps'] as num?)?.toInt() ?? 0).toList();
    final top = sets
        .map((s) => (s['weight'] as num?) ?? 0)
        .fold<num>(0, (a, b) => b > a ? b : a);
    final load =
        top > 0 ? '${_num(top)} kg' : fitnessText(context, 'Bodyweight');
    final shape = reps.toSet().length == 1
        ? '${sets.length} × ${reps.first}'
        : fitnessText(context, '{sets} sets · {reps} reps', values: {
            'sets': sets.length,
            'reps': reps.fold<int>(0, (a, b) => a + b)
          });
    return '$shape · $load';
  }

  /// A rounded white (or outlined) capsule.
  static Widget capsule(String text, {bool filled = true}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: filled ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            border: filled ? null : Border.all(color: line2)),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: -.1,
                color: filled ? Colors.black : const Color(0xFFE2E2E2))),
      );

  static Widget progressBar(double p, {double height = 8}) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: height,
          child: Stack(children: [
            const Positioned.fill(child: ColoredBox(color: Color(0xFF2A2A2E))),
            FractionallySizedBox(
              widthFactor: p.clamp(0.0, 1.0),
              heightFactor: 1,
              child: const DecoratedBox(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(99)),
                      gradient: LinearGradient(
                          colors: [Color(0xFF8C8C92), Colors.white]))),
            ),
          ]),
        ),
      );
}
