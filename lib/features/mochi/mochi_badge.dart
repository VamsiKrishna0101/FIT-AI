import 'package:flutter/material.dart';

import '../../core/navigation/onboarding_page_route.dart';
import '../../core/components/motion.dart';
import 'mochi_drawing.dart';
import 'mochi_outfit.dart';
import 'mochi_profile_view.dart';
import 'mochi_repository.dart';
import 'mochi_victory_view.dart';
import 'mochi_visuals.dart';

/// Mochi in its outfit, standing in the round glass button beside the tab bar
/// on every tab. The bar draws the glass. A tap opens Mochi.
///
/// It also plays the victory screen when new XP arrives while the dashboard is
/// the screen in front.
class MochiBadge extends StatefulWidget {
  final double size;
  const MochiBadge({super.key, this.size = 56});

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
  void dispose() {
    _repo.celebration.removeListener(_maybeCelebrate);
    super.dispose();
  }

  void _maybeCelebrate() {
    final c = _repo.celebration.value;
    if (c == null || _showing || !mounted) return;
    // Only when the dashboard is the screen in front.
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
    // XP earned on another screen plays when the dashboard is back in front.
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeCelebrate());
    final size = widget.size;
    return ValueListenableBuilder<MochiState?>(
      valueListenable: _repo.state,
      builder: (context, live, _) {
        final s = live ?? MochiState.starter();
        final look = s.look ?? MochiLook.starter;
        return Semantics(
          button: true,
          label: 'Mochi, level ${s.level}, ${RankBadge.labelOf(s.rank)}',
          onTap: _open,
          excludeSemantics: true,
          child: MotionPress(
            child: GestureDetector(
              key: const ValueKey('mochi-badge'),
              behavior: HitTestBehavior.opaque,
              onTap: _open,
              child: SizedBox.square(
                dimension: size,
                child: OverflowBox(
                  maxWidth: size * _mochi,
                  maxHeight: size * _mochi,
                  alignment: Alignment.topCenter,
                  // Still, not breathing: this button is on every tab.
                  child: Transform.translate(
                    offset: Offset(
                        0,
                        size *
                            (_feet -
                                _mochi *
                                    MochiDrawing.ground /
                                    MochiDrawing.size.width)),
                    child: MochiStill(
                        key: const ValueKey('mochi-badge-body'),
                        outfit: look.art,
                        flavour: s.flavour,
                        face: MochiFace.happy,
                        width: size * _mochi),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Against the button's width: Mochi's drawing, and how far down its feet stand.
const _mochi = 1.0, _feet = .85;
