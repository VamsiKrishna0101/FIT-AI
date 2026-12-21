import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/navigation/onboarding_page_route.dart';
import '../../core/theme/ds_colors.dart';
import '../onboarding/components/coach_mascot.dart';
import 'mochi_flavour.dart';
import 'mochi_outfit.dart';
import 'mochi_repository.dart';
import 'mochi_shop.dart';
import 'mochi_visuals.dart';

/// Mochi's own page, laid out like Today: Mochi in its XP ring with level and
/// rank, a shop row, what Mochi is wearing, and every rank with its reward.
/// Rename and change colour here.
class MochiProfileView extends StatefulWidget {
  const MochiProfileView({super.key});
  @override
  State<MochiProfileView> createState() => _MochiProfileViewState();
}

class _MochiProfileViewState extends State<MochiProfileView> {
  final _repo = MochiRepository.shared;
  MochiCatalog? _catalog;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final c = await MochiCatalog.load();
      if (mounted) setState(() => _catalog = c);
    } catch (_) {
      // Mochi still shows; the shop row falls back to a plain link.
    }
  }

  Future<void> _rename(String current) async {
    final name = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141415),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _RenameSheet(current: current),
    );
    if (name == null || name.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    await _repo.update(name: name);
  }

  Future<void> _pickFlavour(MochiFlavour f) async {
    if (f == MochiProfile.flavour.value) return;
    HapticFeedback.selectionClick();
    await _repo.update(flavour: f);
  }

  Future<void> _shop({bool auras = false, String? item}) async {
    await Navigator.of(context).push(AppPageRoute(
        builder: (_) => MochiShop(auras: auras, item: item)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: ValueListenableBuilder<MochiState?>(
          valueListenable: _repo.state,
          builder: (context, live, _) {
            final s = live ?? MochiState.starter();
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: MochiTopBar(title: 'Mochi', aura: s.aura),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: Colors.black,
                  backgroundColor: Colors.white,
                  onRefresh: _reload,
                  child: ListView(
                    key: const ValueKey('mochi-profile-list'),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                    children: [
                      _Hero(state: s, onRename: () => _rename(s.name)),
                      _Section('Shop',
                          trailing: 'See all',
                          key: const ValueKey('mochi-profile-shop'),
                          onTap: _shop),
                      _ShopRow(
                          state: s,
                          catalog: _catalog,
                          onOpen: (item) => item == null
                              ? _shop()
                              : _shop(auras: !item.outfit, item: item.id)),
                      const _Section('Your look'),
                      _Look(
                          state: s,
                          catalog: _catalog,
                          onOutfit: () => _shop(item: s.look?.outfit),
                          onAura: () =>
                              _shop(auras: true, item: s.look?.workoutAura),
                          onFlavour: _pickFlavour),
                      _Section('Ranks',
                          trailing: s.nextRank == null
                              ? null
                              : '${s.nextRank!.level - s.level} levels to ${MochiState.rankLabel(s.nextRank!.name)}'),
                      _Ranks(state: s),
                    ],
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTap;
  const _Section(this.title, {super.key, this.trailing, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(2, 24, 2, 10),
          child: Row(children: [
            Expanded(
                child: Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -.3))),
            if (trailing != null)
              Text(trailing!,
                  style: const TextStyle(color: DSColors.muted, fontSize: 13)),
            if (onTap != null) ...[
              const SizedBox(width: 3),
              const Icon(Icons.chevron_right_rounded,
                  color: DSColors.muted, size: 18),
            ],
          ]),
        ),
      );
}

class _Hero extends StatelessWidget {
  final MochiState state;
  final VoidCallback onRename;
  const _Hero({required this.state, required this.onRename});
  @override
  Widget build(BuildContext context) {
    final s = state;
    const ring = 204.0, inner = ring - 4.5 * 4.4;
    final maxed = s.level >= MochiState.maxLevel || s.xpToNext <= 0;
    return MochiCard(
      hero: true,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(children: [
        MochiXpRing(
          key: const ValueKey('mochi-profile-ring'),
          progress: maxed ? 1 : s.xp / s.xpToNext,
          size: ring,
          stroke: 4.5,
          color: RankBadge.styleOf(s.rank).glow,
          child: Padding(
            padding: const EdgeInsets.only(top: inner * .06),
            child: Center(
              child: MochiFullBody(
                  key: const ValueKey('mochi-profile-body'),
                  look: s.look,
                  flavour: s.flavour,
                  size: inner * .9),
            ),
          ),
        ),
        const SizedBox(height: 12),
        InkWell(
          key: const ValueKey('mochi-profile-rename'),
          onTap: onRename,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Flexible(
                child: Text(s.name,
                    key: const ValueKey('mochi-profile-name'),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.6)),
              ),
              const SizedBox(width: 7),
              const Icon(Icons.edit_rounded, color: DSColors.muted, size: 16),
            ]),
          ),
        ),
        const SizedBox(height: 6),
        Row(mainAxisSize: MainAxisSize.min, children: [
          RankBadge(rank: s.rank, size: 24),
          const SizedBox(width: 7),
          Text('Level ${s.level} · ${MochiState.rankLabel(s.rank)}',
              key: const ValueKey('mochi-profile-level'),
              style: const TextStyle(color: DSColors.silver, fontSize: 14)),
        ]),
        const SizedBox(height: 8),
        Text(maxed ? 'Max level' : '${s.xpToNext - s.xp} XP to level ${s.level + 1}',
            key: const ValueKey('mochi-profile-xp-left'),
            style: const TextStyle(color: DSColors.muted, fontSize: 13)),
      ]),
    );
  }
}

/// A peek at the shop: three things you can buy next, cheapest outfits
/// first. Without the catalog it is a plain link into the shop.
class _ShopRow extends StatelessWidget {
  final MochiState state;
  final MochiCatalog? catalog;
  final ValueChanged<MochiShopItem?> onOpen;
  const _ShopRow(
      {required this.state, required this.catalog, required this.onOpen});
  @override
  Widget build(BuildContext context) {
    final look = state.look;
    final c = catalog;
    if (look == null || c == null) {
      return Material(
        color: DSColors.bgCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: DSColors.border, width: .7)),
        child: InkWell(
          key: const ValueKey('mochi-profile-shop-link'),
          borderRadius: BorderRadius.circular(18),
          onTap: () => onOpen(null),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Row(children: [
              Icon(Icons.checkroom_rounded, color: DSColors.silver, size: 22),
              SizedBox(width: 12),
              Expanded(
                  child: Text('Outfits and workout auras',
                      style: TextStyle(color: Colors.white, fontSize: 15))),
              Icon(Icons.chevron_right_rounded,
                  color: DSColors.muted, size: 20),
            ]),
          ),
        ),
      );
    }
    final next = [
      ...c.items.where((i) => i.outfit && !i.owned(look)),
      ...c.items.where((i) => !i.outfit && !i.owned(look)),
    ]..sort((a, b) => a.outfit == b.outfit
        ? a.price.compareTo(b.price)
        : (a.outfit ? -1 : 1));
    final shown = (next.isEmpty ? c.items : next).take(3).toList();
    return Row(children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 150,
            child: i < shown.length
                ? MochiShopTile(
                    item: shown[i], look: look, onTap: () => onOpen(shown[i]))
                : const SizedBox(),
          ),
        ),
      ],
    ]);
  }
}

/// What Mochi wears now, and its colour. Each row opens the shop there.
class _Look extends StatelessWidget {
  final MochiState state;
  final MochiCatalog? catalog;
  final VoidCallback onOutfit, onAura;
  final ValueChanged<MochiFlavour> onFlavour;
  const _Look(
      {required this.state,
      required this.catalog,
      required this.onOutfit,
      required this.onAura,
      required this.onFlavour});

  static String _title(String slug) => slug
      .split('-')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final look = state.look;
    Widget row(String key, String label, String id, VoidCallback onTap) =>
        InkWell(
          key: ValueKey(key),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
            child: Row(children: [
              Container(
                width: 42,
                height: 46,
                decoration: BoxDecoration(
                    color: DSColors.bgInset,
                    borderRadius: BorderRadius.circular(10)),
                child: Image.asset('assets/mochi/$id.webp',
                    errorBuilder: (_, __, ___) => const SizedBox()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: const TextStyle(
                              color: DSColors.muted, fontSize: 12)),
                      const SizedBox(height: 2),
                      Text(catalog?.byId(id)?.name ?? _title(id),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w500)),
                    ]),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: DSColors.muted, size: 20),
            ]),
          ),
        );
    return Material(
      color: DSColors.bgCard,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: DSColors.border, width: .7)),
      child: Column(children: [
        if (look != null) ...[
          row('mochi-look-outfit', 'Outfit', look.outfit, onOutfit),
          const Divider(height: 1, color: DSColors.border),
          row('mochi-look-aura', 'Workout aura', look.workoutAura, onAura),
          const Divider(height: 1, color: DSColors.border),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(children: [
            const Expanded(
                child: Text('Colour',
                    style: TextStyle(color: Colors.white, fontSize: 15))),
            ValueListenableBuilder<MochiFlavour>(
              valueListenable: MochiProfile.flavour,
              builder: (context, own, _) => Row(children: [
                for (final f in MochiFlavour.values)
                  Semantics(
                    button: true,
                    selected: f == own,
                    label: f.label,
                    child: GestureDetector(
                      key: ValueKey('mochi-profile-flavour-${f.name}'),
                      onTap: () => onFlavour(f),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: f == own
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 1.6)),
                        child: CoachMascot(size: 30, flavour: f),
                      ),
                    ),
                  ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// Every rank: where you are, what is done, and the Aura each one pays.
class _Ranks extends StatelessWidget {
  final MochiState state;
  const _Ranks({required this.state});
  @override
  Widget build(BuildContext context) {
    final ranks = state.ranks;
    final current = ranks.lastIndexWhere((r) => state.level >= r.level);
    return MochiCard(
      padding: EdgeInsets.zero,
      child: Column(children: [
        for (var i = 0; i < ranks.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: DSColors.border),
          Container(
            key: ValueKey('mochi-rank-${ranks[i].name}'),
            color: i == current ? DSColors.bgRaised : null,
            padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
            child: Opacity(
              opacity: i > current ? .55 : 1,
              child: Row(children: [
                RankBadge(
                    rank: ranks[i].name,
                    size: i == current ? 36 : 32,
                    lit: i <= current),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(MochiState.rankLabel(ranks[i].name),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w500)),
                        const SizedBox(height: 2),
                        Text(
                            i == current
                                ? 'You are here'
                                : 'Level ${ranks[i].level}',
                            style: const TextStyle(
                                color: DSColors.muted, fontSize: 12.5)),
                      ]),
                ),
                if (i < current)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                        color: Color(0xFFE9E9EC), shape: BoxShape.circle),
                    child: const Icon(Icons.check_rounded,
                        size: 15, color: Colors.black),
                  )
                else if (ranks[i].aura > 0)
                  Row(children: [
                    const AuraCrystal(size: 12),
                    const SizedBox(width: 4),
                    Text('+${ranks[i].aura}',
                        style: const TextStyle(
                            color: DSColors.silver, fontSize: 13)),
                  ]),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

/// Owns its text controller, so it lives exactly as long as the sheet.
class _RenameSheet extends StatefulWidget {
  final String current;
  const _RenameSheet({required this.current});
  @override
  State<_RenameSheet> createState() => _RenameSheetState();
}

class _RenameSheetState extends State<_RenameSheet> {
  late final _controller = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Rename your Mochi',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('mochi-rename-field'),
            controller: _controller,
            autofocus: true,
            maxLength: MochiProfile.maxNameLength,
            textCapitalization: TextCapitalization.words,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            cursorColor: Colors.white,
            decoration: InputDecoration(
              counterStyle: const TextStyle(color: DSColors.muted),
              filled: true,
              fillColor: DSColors.bgCard,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none),
            ),
            onSubmitted: (v) => Navigator.pop(context, v),
          ),
          const SizedBox(height: 12),
          _PillButton(
              key: const ValueKey('mochi-rename-save'),
              label: 'Save',
              onTap: () => Navigator.pop(context, _controller.text)),
        ]),
      );
}

class _PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PillButton({super.key, required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton(
          style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFF2F2F4),
              foregroundColor: Colors.black,
              shape: const StadiumBorder()),
          onPressed: onTap,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 16.5, fontWeight: FontWeight.w600)),
        ),
      );
}
