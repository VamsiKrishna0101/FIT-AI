import 'package:flutter/material.dart';

import '../onboarding/components/coach_mascot.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';

/// What Mochi wears, what it turns into, and what this account has unlocked.
class MochiLook {
  final String version, outfit;
  final Set<String> owned;

  /// What Mochi turns into when a workout is finished, if anything.
  final String? form;

  /// The rank look is drawn for this rank.
  final String rank;
  const MochiLook(this.version, this.outfit, this.owned,
      {this.form, this.rank = 'E'});
  factory MochiLook.fromJson(Map j, String rank) => MochiLook(
        j['version'] as String,
        j['outfit'] as String,
        (j['owned'] as List).whereType<String>().toSet(),
        form: j['form'] as String?,
        rank: rank,
      );

  /// How the outfit is drawn.
  String get art => MochiDrawing.art(outfit, rank);

  /// What Mochi wears before the server sends a look: the free outfit.
  static const starter = MochiLook('v2', 'pump', <String>{});
}

/// Mochi in its outfit, sized so ears, hats and capes fit inside [size].
class MochiFullBody extends StatelessWidget {
  final MochiLook? look;
  final MochiFlavour flavour;
  final double size;
  final CoachMood mood;
  const MochiFullBody(
      {super.key,
      required this.look,
      required this.flavour,
      required this.size,
      this.mood = CoachMood.listening});

  @override
  Widget build(BuildContext context) => SizedBox.square(
      dimension: size,
      child: Center(
          child: CoachMascot(
              size: size * .79,
              mood: mood,
              flavour: flavour,
              outfit: (look ?? MochiLook.starter).art)));
}
