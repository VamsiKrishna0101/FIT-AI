import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/local_cache.dart';
import 'mochi_flavour.dart';
import 'mochi_outfit.dart';

/// One XP reward the server paid.
class MochiReward {
  final String id, date, quest, label;
  final int xp, aura;
  final DateTime createdAt;
  const MochiReward(
      {required this.id,
      required this.date,
      required this.quest,
      required this.label,
      required this.xp,
      required this.aura,
      required this.createdAt});

  factory MochiReward.fromJson(Map<String, dynamic> j) => MochiReward(
      id: j['id'] as String? ?? '',
      date: j['date'] as String? ?? '',
      quest: j['quest'] as String? ?? '',
      label: j['label'] as String? ?? '',
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      aura: (j['aura'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0));
}

/// A quest Mochi tracks today (or this week, for the photo).
class MochiQuest {
  final String quest, label, period;
  final int xp, earned;
  final bool done;
  final String? id;
  final String description, condition;
  final int aura;
  final bool custom;
  const MochiQuest(
      {required this.quest,
      required this.label,
      required this.period,
      required this.xp,
      required this.earned,
      required this.done,
      this.id,
      this.description = '',
      this.condition = '',
      this.aura = 0,
      this.custom = false});
  factory MochiQuest.fromJson(Map<String, dynamic> j) => MochiQuest(
      id: j['id'] as String?,
      description: j['description'] as String? ?? '',
      condition: j['condition'] as String? ?? '',
      aura: (j['aura'] as num?)?.toInt() ?? 0,
      custom: j['custom'] == true,
      quest: j['quest'] as String? ?? '',
      label: j['label'] as String? ?? '',
      period: j['period'] as String? ?? 'day',
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      earned: (j['earned'] as num?)?.toInt() ??
          ((j['done'] == true) ? (j['xp'] as num?)?.toInt() ?? 0 : 0),
      done: j['done'] == true);
}

class MochiRank {
  final String name;
  final int level;

  /// Aura paid when this rank is reached.
  final int aura;
  const MochiRank(this.name, this.level, [this.aura = 0]);
}

/// Mochi as the server knows it: look, level, XP, Aura and history.
class MochiState {
  final String name;
  final MochiFlavour flavour;
  final int level, xp, xpToNext, totalXp, aura, xpToday;
  final String rank;
  final MochiRank? nextRank;
  final List<MochiRank> ranks;
  final List<MochiQuest> quests;
  final List<MochiQuest> dailyQuests;
  final List<MochiReward> rewards;

  /// Rewards the request that sent this state paid itself (server `gained`).
  final List<MochiReward> gained;
  final DateTime? serverTime;
  final MochiLook? look;

  const MochiState(
      {required this.name,
      required this.flavour,
      required this.level,
      required this.xp,
      required this.xpToNext,
      required this.totalXp,
      required this.aura,
      required this.xpToday,
      required this.rank,
      required this.nextRank,
      required this.ranks,
      required this.quests,
      this.dailyQuests = const [],
      required this.rewards,
      this.gained = const [],
      this.look,
      this.serverTime});

  /// Ranks by level band, no tiers (approved 2026-12-19, same as server).
  static const rankLadder = [
    MochiRank('E', 1),
    MochiRank('D', 10, 100),
    MochiRank('C', 20, 200),
    MochiRank('B', 35, 300),
    MochiRank('A', 50, 500),
    MochiRank('S', 70, 800),
    MochiRank('SS', 90, 1500),
  ];
  static const maxLevel = 100;
  static const auraPerLevel = 35;

  /// XP needed from `level` to the next: 50, 65, 80, ... capped at 600
  /// (same as server). A first workout always levels up.
  static int xpForLevel(int level) => math.min(600, 50 + 15 * (level - 1));

  static String rankFor(int level) =>
      rankLadder.lastWhere((r) => level >= r.level).name;

  /// "E rank", "SS rank".
  static String rankLabel(String rank) => '$rank rank';

  /// Aura paid for reaching `level`: every level-up plus every rank-up.
  static int levelAura(int level) =>
      auraPerLevel * (level - 1) +
      rankLadder
          .where((r) => level >= r.level)
          .fold<int>(0, (s, r) => s + r.aura);

  /// (level, xp into level) for a running XP total.
  static (int, int) levelOf(int totalXp) {
    var level = 1, rest = totalXp < 0 ? 0 : totalXp;
    while (level < maxLevel && rest >= xpForLevel(level)) {
      rest -= xpForLevel(level);
      level++;
    }
    return (level, rest);
  }

  factory MochiState.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) => (j[k] as List? ?? const [])
        .whereType<Map>()
        .map((e) => e.cast<String, dynamic>())
        .toList();
    final next = j['nextRank'];
    // `wardrobe` is the look of app versions before the round Mochi outfits.
    final closet = j['closet'];
    final ranks = list('ranks')
        .map((r) => MochiRank(
            r['name'] as String? ?? '',
            (r['level'] as num?)?.toInt() ?? 1,
            (r['aura'] as num?)?.toInt() ?? 0))
        .toList();
    return MochiState(
        look: closet is Map
            ? MochiLook.fromJson(closet, j['rank'] as String? ?? 'E')
            : null,
        name: (j['name'] as String?)?.trim().isNotEmpty == true
            ? j['name'] as String
            : MochiProfile.defaultName,
        flavour:
            MochiFlavour.fromName((j['flavour'] as String?)?.toLowerCase()),
        level: (j['level'] as num?)?.toInt() ?? 1,
        xp: (j['xp'] as num?)?.toInt() ?? 0,
        xpToNext: (j['xpToNext'] as num?)?.toInt() ?? 50,
        totalXp: (j['totalXp'] as num?)?.toInt() ?? 0,
        aura: ((closet is Map ? closet['aura'] : null) as num? ??
                    j['aura'] as num?)
                ?.toInt() ??
            0,
        xpToday: (j['xpToday'] as num?)?.toInt() ?? 0,
        rank: j['rank'] as String? ?? 'E',
        nextRank: next is Map
            ? MochiRank(
                next['name'] as String? ?? '',
                (next['level'] as num?)?.toInt() ?? 1,
                (next['aura'] as num?)?.toInt() ?? 0)
            : null,
        ranks: ranks.isEmpty ? rankLadder : ranks,
        quests: list('quests').map(MochiQuest.fromJson).toList(),
        dailyQuests: list('dailyQuests').map(MochiQuest.fromJson).toList(),
        rewards: list('rewards').map(MochiReward.fromJson).toList(),
        gained: list('gained').map(MochiReward.fromJson).toList(),
        serverTime: DateTime.tryParse(j['serverTime'] as String? ?? ''));
  }

  /// A brand-new Mochi before the server has answered.
  static MochiState starter() => MochiState(
      name: MochiProfile.name.value,
      flavour: MochiProfile.flavour.value,
      level: 1,
      xp: 0,
      xpToNext: 50,
      totalXp: 0,
      aura: 0,
      xpToday: 0,
      rank: 'E',
      nextRank: const MochiRank('D', 10, 100),
      ranks: rankLadder,
      quests: const [],
      rewards: const []);
}

/// XP the user hasn't been shown yet, with the level before and after.
class MochiCelebration {
  final List<MochiReward> rewards;
  final int xpBefore, xpAfter;
  final MochiState state;
  const MochiCelebration(
      {required this.rewards,
      required this.xpBefore,
      required this.xpAfter,
      required this.state});

  int get gained => xpAfter - xpBefore;
  int get levelBefore => MochiState.levelOf(xpBefore).$1;
  int get levelAfter => MochiState.levelOf(xpAfter).$1;
  bool get levelledUp => levelAfter > levelBefore;
  bool get rankedUp =>
      MochiState.rankFor(levelAfter) != MochiState.rankFor(levelBefore);
  int get auraGained =>
      rewards.fold<int>(0, (s, r) => s + r.aura) +
      MochiState.levelAura(levelAfter) -
      MochiState.levelAura(levelBefore);
}

/// Loads Mochi from `/api/mochi`, keeps the last copy on the phone, and hands
/// out XP the user hasn't seen yet so the app can celebrate it.
class MochiRepository {
  MochiRepository._();
  static final MochiRepository shared = MochiRepository._();

  /// Off in widget tests, so screens never make surprise network calls.
  static bool enabled =
      kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

  static const _cacheKey = 'mochi_server_v1';
  static const _seenKey = 'mochi_seen_at';
  static const _pushedKey = 'mochi_look_pushed';
  static const path = '/api/mochi';

  final state = ValueNotifier<MochiState?>(null);
  final celebration = ValueNotifier<MochiCelebration?>(null);
  Future<void>? _loading;
  DateTime _lastLoad = DateTime.fromMillisecondsSinceEpoch(0);

  /// Shows the saved copy right away, then asks the server (at most every few
  /// seconds unless [force]).
  Future<void> refresh({bool force = false}) {
    if (!enabled) return Future.value();
    if (_loading != null) return _loading!;
    if (!force &&
        DateTime.now().difference(_lastLoad) < const Duration(seconds: 8)) {
      return Future.value();
    }
    return _loading = _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    final cache = LocalCache.shared;
    if (state.value == null) {
      final saved = await cache.getJson(_cacheKey).catchError((_) => null);
      if (saved != null) state.value = MochiState.fromJson(saved);
    }
    try {
      final offset = DateTime.now().timeZoneOffset.inMinutes;
      final res = await ApiClient.shared
          .get<Map<String, dynamic>>(path, queryParameters: {'tz': offset});
      var body = res.data;
      if (body == null) return;
      // The first time, a still-default server Mochi takes the look picked
      // during onboarding. A Mochi already set up elsewhere is kept.
      final serverDefault = body['name'] == MochiProfile.defaultName &&
          body['flavour'] == 'PEACH';
      final localPicked = MochiProfile.name.value != MochiProfile.defaultName ||
          MochiProfile.flavour.value != MochiFlavour.peach;
      if (await cache.getString(_pushedKey) != 'yes' &&
          serverDefault &&
          localPicked) {
        final put =
            await ApiClient.shared.put<Map<String, dynamic>>(path, data: {
          'name': MochiProfile.name.value,
          'flavour': MochiProfile.flavour.value.name.toUpperCase(),
        });
        body = put.data ?? body;
      }
      await cache.saveString(_pushedKey, 'yes');
      _lastLoad = DateTime.now();
      await _apply(body);
    } catch (_) {
      // Offline or signed out: keep showing the saved copy.
    }
  }

  Future<void> _apply(Map<String, dynamic> body) async {
    final cache = LocalCache.shared;
    final next = MochiState.fromJson(body);
    state.value = next;
    await cache.saveJson(_cacheKey, body).catchError((_) {});
    // The server is the truth for the look once it has one.
    if (next.flavour != MochiProfile.flavour.value ||
        next.name != MochiProfile.name.value) {
      await MochiProfile.save(next.flavour, next.name);
    }

    final seenRaw = await cache.getString(_seenKey).catchError((_) => null);
    final seen = DateTime.tryParse(seenRaw ?? '');
    final mark = next.serverTime ?? DateTime.now().toUtc();
    // XP this very request paid is always new, even on a fresh install.
    final fresh = <String, MochiReward>{for (final r in next.gained) r.id: r};
    if (seen == null) {
      // First load on this phone: older XP is history, no surprise party.
      await cache.saveString(_seenKey, mark.toIso8601String());
    } else {
      for (final r in next.rewards.where((r) => r.createdAt.isAfter(seen))) {
        fresh[r.id] = r;
      }
    }
    if (fresh.isEmpty) return;
    final sorted = fresh.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final gained = sorted.fold<int>(0, (s, r) => s + r.xp);
    celebration.value = MochiCelebration(
        rewards: sorted.reversed.toList(),
        xpBefore: (next.totalXp - gained).clamp(0, next.totalXp),
        xpAfter: next.totalXp,
        state: next);
  }

  /// Takes the Mochi state a finished workout sent back, so the XP moment can
  /// play straight away without another (slow) request.
  Future<void> acceptFromWorkout(Map<String, dynamic> body) async {
    if (!enabled) return;
    _lastLoad = DateTime.now();
    await _apply(body);
  }

  /// Call once the celebration has been shown.
  Future<void> markSeen() async {
    final c = celebration.value;
    celebration.value = null;
    final mark = c?.rewards.map((r) => r.createdAt).fold<DateTime?>(
            null, (a, b) => a == null || b.isAfter(a) ? b : a) ??
        DateTime.now().toUtc();
    await LocalCache.shared
        .saveString(_seenKey, mark.toIso8601String())
        .catchError((_) {});
  }

  /// Everything in the shop and whether this account can buy them.
  Future<Map<String, dynamic>> closet() async {
    final res =
        await ApiClient.shared.get<Map<String, dynamic>>('$path/closet');
    return res.data!;
  }

  /// Wears an outfit or turns a transformation on; buys it with a [price].
  /// [off] turns a transformation off again.
  Future<void> equip(String item, {int? price, bool off = false}) async {
    await _loading;
    final response = await ApiClient.shared
        .post<Map<String, dynamic>>('$path/wardrobe', data: {
      'action': off
          ? 'remove'
          : price == null
              ? 'equip'
              : 'buy',
      'item': item,
      if (price != null) 'price': price,
    });
    await _apply(response.data!);
  }

  /// Renames Mochi and/or changes its flavour, on the phone and the server.
  Future<void> update({String? name, MochiFlavour? flavour}) async {
    await MochiProfile.save(
        flavour ?? MochiProfile.flavour.value, name ?? MochiProfile.name.value);
    final s = state.value;
    if (s != null) {
      state.value = MochiState(
          name: MochiProfile.name.value,
          look: s.look,
          flavour: MochiProfile.flavour.value,
          level: s.level,
          xp: s.xp,
          xpToNext: s.xpToNext,
          totalXp: s.totalXp,
          aura: s.aura,
          xpToday: s.xpToday,
          rank: s.rank,
          nextRank: s.nextRank,
          ranks: s.ranks,
          quests: s.quests,
          dailyQuests: s.dailyQuests,
          rewards: s.rewards,
          gained: s.gained,
          serverTime: s.serverTime);
    }
    if (!enabled) return;
    try {
      final res = await ApiClient.shared.put<Map<String, dynamic>>(path, data: {
        if (name != null) 'name': MochiProfile.name.value,
        if (flavour != null) 'flavour': flavour.name.toUpperCase(),
      });
      await LocalCache.shared.saveString(_pushedKey, 'yes');
      if (res.data != null) await _apply(res.data!);
    } catch (_) {
      // Saved on the phone; the next refresh pushes it again.
      await LocalCache.shared.remove(_pushedKey).catchError((_) {});
    }
  }
}
