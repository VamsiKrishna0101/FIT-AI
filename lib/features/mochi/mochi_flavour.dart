import 'package:flutter/widgets.dart';

import '../../core/storage/local_cache.dart';

/// The four Mochi flavours a user can pick on the first onboarding screen.
///
/// Every flavour is the same Mochi body with its own colours, top piece,
/// resting face and coach voice. Peach is the classic Mochi.
/// White pearl rim shared by every flavour.
const _pearl = [Color(0xFFFFFFFF), Color(0xFFC9CCD3), Color(0xFFF4F4F6)];

enum MochiFlavour {
  peach(
      label: 'Peach',
      title: 'Hype Mochi',
      personality: 'Your loud, happy gym buddy',
      line: "LET'S GOOO! Push day, you got this 🔥",
      coachWord: 'hype',
      body: [
        Color(0xFFFFEDE4),
        Color(0xFFFFB09C),
        Color(0xFFF07A68),
        Color(0xFFC9575A)
      ],
      feet: [Color(0xFFF58070), Color(0xFFC9474B)],
      rim: _pearl,
      accent: Color(0xFFED927F),
      halo: Color(0xFFFFFFFF),
      ink: Color(0xFF2A1420),
      blush: Color(0xFFFF7E9A),
      nameIdeas: ['Peachy', 'Momo', 'Gains', 'Big Mo']),
  matcha(
      label: 'Matcha',
      title: 'Chill Mochi',
      personality: 'Calm, kind, never judges',
      line: 'Slow and steady. Breathe, then lift 🍵',
      coachWord: 'chill',
      body: [
        Color(0xFFEFFFF7),
        Color(0xFFA9EDD3),
        Color(0xFF5FCDA6),
        Color(0xFF2F9C78)
      ],
      feet: [Color(0xFF63CFA7), Color(0xFF2E8E6D)],
      rim: _pearl,
      accent: Color(0xFF67D7B0),
      halo: Color(0xFFFFFFFF),
      ink: Color(0xFF10332A),
      blush: Color(0xFFFF8FA8),
      nameIdeas: ['Matcha', 'Zen', 'Leafy', 'Mo']),
  ube(
      label: 'Ube',
      title: 'Focus Mochi',
      personality: 'Planner brain, loves numbers',
      line: 'Plan locked. 4 sets, then a PR attempt.',
      coachWord: 'focus',
      body: [
        Color(0xFFF5F0FF),
        Color(0xFFCBBDFF),
        Color(0xFF9A84F5),
        Color(0xFF644CCF)
      ],
      feet: [Color(0xFF9F8BFA), Color(0xFF5E47C4)],
      rim: _pearl,
      accent: Color(0xFFA28BFA),
      halo: Color(0xFFFFFFFF),
      ink: Color(0xFF1E1540),
      blush: Color(0xFFFF8FB8),
      nameIdeas: ['Ube', 'Nova', 'Stats', 'Mo']),
  mango(
      label: 'Mango',
      title: 'Beast Mochi',
      personality: 'Tough love, no excuses',
      line: 'No excuses. The last rep is the one that counts.',
      coachWord: 'beast',
      body: [
        Color(0xFFFFF7E3),
        Color(0xFFFFD58C),
        Color(0xFFFFAE45),
        Color(0xFFDA7F22)
      ],
      feet: [Color(0xFFFFAB45), Color(0xFFC9711C)],
      rim: _pearl,
      accent: Color(0xFFFFB84D),
      halo: Color(0xFFFFFFFF),
      ink: Color(0xFF36200C),
      blush: Color(0xFFFF8F7A),
      nameIdeas: ['Mango', 'Sunny', 'Beast', 'Big Mo']);

  final String label, title, personality, line, coachWord;

  /// Body gradient, light to dark: highlight, main, edge, deep shade.
  final List<Color> body;
  final List<Color> feet;

  /// The Pearl Aura edge, three colours from top-left to bottom-right. White
  /// pearl for every flavour: the app is black and white only.
  final List<Color> rim;
  final Color accent, halo, ink, blush;
  final List<String> nameIdeas;

  const MochiFlavour(
      {required this.label,
      required this.title,
      required this.personality,
      required this.line,
      required this.coachWord,
      required this.body,
      required this.feet,
      required this.rim,
      required this.accent,
      required this.halo,
      required this.ink,
      required this.blush,
      required this.nameIdeas});

  static MochiFlavour fromName(String? name) => MochiFlavour.values
      .firstWhere((f) => f.name == name, orElse: () => MochiFlavour.peach);
}

/// The user's own Mochi: the picked flavour and its name.
///
/// Saved on the phone for now; every Mochi in the app follows [flavour].
abstract final class MochiProfile {
  static const defaultName = 'Mochi';
  static const maxNameLength = 14;
  static const _flavourKey = 'mochi_flavour';
  static const _nameKey = 'mochi_name';

  static final flavour = ValueNotifier<MochiFlavour>(MochiFlavour.peach);
  static final name = ValueNotifier<String>(defaultName);

  static Future<void> load() async {
    try {
      flavour.value =
          MochiFlavour.fromName(await LocalCache.shared.getString(_flavourKey));
      final saved = (await LocalCache.shared.getString(_nameKey))?.trim();
      name.value = saved == null || saved.isEmpty ? defaultName : saved;
    } catch (_) {
      // Keep the classic Peach Mochi if the phone storage cannot be read.
    }
  }

  static String cleanName(String value) {
    final trimmed = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed.isEmpty) return defaultName;
    return trimmed.characters.take(maxNameLength).toString();
  }

  static Future<void> save(MochiFlavour picked, String newName) async {
    flavour.value = picked;
    name.value = cleanName(newName);
    try {
      await LocalCache.shared.saveString(_flavourKey, picked.name);
      await LocalCache.shared.saveString(_nameKey, name.value);
    } catch (_) {
      // The choice still applies for this session.
    }
  }
}
