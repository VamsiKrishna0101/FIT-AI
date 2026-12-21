import 'package:flutter/material.dart';

import '../../core/navigation/onboarding_page_route.dart';
import '../onboarding/components/coach_mascot.dart';
import 'mochi_outfit.dart';
import 'mochi_profile_view.dart';
import 'mochi_repository.dart';
import 'mochi_victory_view.dart';
import 'mochi_visuals.dart';

/// Mochi at the top of Today: the equipped outfit, a ring that fills with XP
/// toward the next level, and the rank gem. This is the only gamification on
/// Today; a tap opens Mochi for level, Aura, shop and wardrobe.
///
/// It also plays the victory screen when new XP arrives while Today is the
/// screen in front, and refreshes Mochi whenever Today reloads.
class MochiBadge extends StatefulWidget {
  /// Changes whenever Today reloads, so Mochi checks for new XP too.
  final Object? refreshToken;
  final CoachMood mood;
  final double size;
  const MochiBadge(
      {super.key,
      this.refreshToken,
      this.mood = CoachMood.listening,
      this.size = 46});

  @override
  State<MochiBadge> createState() => _MochiBadgeState();
}

class _MochiBadgeState extends State<MochiBadge> {
  final _repo = MochiRepository.shared;
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    _repo.celebration.addListener(_maybeCelebrate);
    _repo.refresh();
  }

  @override
  void didUpdateWidget(MochiBadge old) {
    super.didUpdateWidget(old);
    if (!identical(old.refreshToken, widget.refreshToken)) _repo.refresh();
  }

  @override
  void dispose() {
    _repo.celebration.removeListener(_maybeCelebrate);
    super.dispose();
  }

  void _maybeCelebrate() {
    final c = _repo.celebration.value;
    if (c == null || _showing || !mounted) return;
    // Only when Today is the screen in front.
    if (!(ModalRoute.of(context)?.isCurrent ?? false) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await MochiVictoryView.show(context, c);
      await _repo.markSeen();
      _showing = false;
    });
  }

  void _open() => Navigator.of(context)
      .push(AppPageRoute(builder: (_) => const MochiProfileView()));

  @override
  Widget build(BuildContext context) {
    // XP earned on another screen plays when Today is back in front.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCelebrate());
    final size = widget.size;
    return ValueListenableBuilder<MochiState?>(
      valueListenable: _repo.state,
      builder: (context, live, _) {
        final s = live ?? MochiState.starter();
        final progress =
            s.xpToNext <= 0 ? 1.0 : (s.xp / s.xpToNext).clamp(0.0, 1.0);
        final ring = RankBadge.styleOf(s.rank).glow;
        final inner = size * .78;
        return Semantics(
          button: true,
          label: 'Mochi, level ${s.level}, ${RankBadge.labelOf(s.rank)}',
          onTap: _open,
          excludeSemantics: true,
          child: GestureDetector(
            key: const ValueKey('mochi-badge'),
            behavior: HitTestBehavior.opaque,
            onTap: _open,
            child: SizedBox.square(
              dimension: size,
              child: Stack(clipBehavior: Clip.none, children: [
                MochiXpRing(
                  key: const ValueKey('mochi-badge-ring'),
                  progress: progress,
                  size: size,
                  color: ring,
                  // The outfit art is full body: zoom to head and
                  // shoulders so the outfit reads at badge size.
                  child: OverflowBox(
                    maxWidth: inner * 1.7,
                    maxHeight: inner * 1.7,
                    alignment: const Alignment(0, -.55),
                    child: MochiFullBody(
                        look: s.look,
                        flavour: s.flavour,
                        size: inner * 1.7,
                        mood: widget.mood),
                  ),
                ),
                Positioned(
                  right: -size * .08,
                  bottom: -size * .08,
                  child: RankBadge(
                      key: const ValueKey('mochi-badge-rank'),
                      rank: s.rank,
                      size: size * .44),
                ),
              ]),
            ),
          ),
        );
      },
    );
  }
}
