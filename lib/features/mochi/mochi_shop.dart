import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'mochi_outfit.dart';
import 'mochi_repository.dart';
import 'mochi_visuals.dart';
import '../subscription/pro_access.dart';

/// One outfit or workout aura from the server's catalog.
class MochiShopItem {
  final String id, name, detail;
  final Color glow;
  final int price;
  final bool outfit;
  MochiShopItem(Map j)
      : id = j['slug'],
        name = j['name'],
        detail = j['exercise'],
        glow = Color(int.parse('ff${j['fire']}', radix: 16)),
        price = j['price'],
        outfit = j['slot'] == 'outfit';

  bool owned(MochiLook look) => price == 0 || look.owned.contains(id);
  bool equipped(MochiLook look) =>
      id == (outfit ? look.outfit : look.workoutAura);

  /// The still picture bundled with the app, used for tiles and rows.
  Widget thumb({BoxFit fit = BoxFit.contain}) =>
      Image.asset('assets/mochi/$id.webp',
          fit: fit,
          errorBuilder: (_, __, ___) => Icon(
              outfit ? Icons.checkroom_rounded : Icons.bolt_rounded,
              color: glow));
}

/// The catalog and whether this account can buy (Pro), checked against the
/// look version the server just sent.
class MochiCatalog {
  final List<MochiShopItem> items;
  final bool premium;
  const MochiCatalog(this.items, this.premium);

  static Future<MochiCatalog> load({bool refresh = true}) async {
    final repo = MochiRepository.shared;
    if (refresh) await repo.refresh(force: true);
    final j = await repo.wardrobe();
    final look = repo.state.value?.look;
    if (look == null || look.version != j['version']) {
      throw const FormatException('Look out of date');
    }
    return MochiCatalog(
        (j['items'] as List).cast<Map>().map(MochiShopItem.new).toList(),
        j['premium'] == true);
  }

  MochiShopItem? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }
}

const _background = Color(0xFF171323);
const _surface = Color(0xFF231B31);
const _peach = Color(0xFFFFCEAF);
const _cream = Color(0xFFFFF4ED);
const _muted = Color(0xFFC4B4CD);
const _edge = Color(0xFF453852);

Color _tint(Color color) => Color.lerp(color, _cream, .62)!;

class MochiShop extends StatefulWidget {
  final bool auras;
  final String? item;
  const MochiShop({super.key, this.auras = false, this.item});

  @override
  State<MochiShop> createState() => _MochiShopState();
}

class _MochiShopState extends State<MochiShop> {
  final repo = MochiRepository.shared;
  final online = ValueNotifier<MochiCatalog?>(null);
  final scroll = ScrollController();
  List<MochiShopItem> items = [];
  late bool outfits = !widget.auras;
  bool connecting = true;
  bool openedDeepLink = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBundled());
    unawaited(_connect());
  }

  Future<void> _loadBundled() async {
    try {
      final source =
          await rootBundle.loadString('assets/mochi/shop_catalog.json');
      final bundled = (jsonDecode(source) as List)
          .cast<Map>()
          .map(MochiShopItem.new)
          .toList();
      if (!mounted || online.value != null) return;
      _showItems(bundled);
    } on FlutterError {
      // The catalogue request can still provide the list.
    }
  }

  Future<void> _connect() async {
    if (!connecting) setState(() => connecting = true);
    try {
      final catalog = await MochiCatalog.load();
      if (!mounted) return;
      online.value = catalog;
      _showItems(catalog.items);
    } catch (_) {
      if (mounted) online.value = null;
    } finally {
      if (mounted) setState(() => connecting = false);
    }
  }

  void _showItems(List<MochiShopItem> next) {
    final entry = next.where((item) => item.id == widget.item).firstOrNull;
    setState(() {
      items = next;
      if (!openedDeepLink && entry != null) outfits = entry.outfit;
    });
    if (!openedDeepLink && entry != null) {
      openedDeepLink = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          _preview(entry);
        }
      });
    }
  }

  @override
  void dispose() {
    scroll.dispose();
    online.dispose();
    super.dispose();
  }

  void _preview(MochiShopItem item) {
    unawaited(showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: _surface,
      barrierColor: const Color(0xAA100B18),
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
      builder: (_) => _TryOn(item: item, online: online, reconnect: _connect),
    ));
  }

  void _category(bool value) {
    if (outfits == value) return;
    setState(() => outfits = value);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(
        textTheme: Theme.of(context).textTheme.apply(fontFamily: 'Nunito'),
      ),
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ValueListenableBuilder(
                valueListenable: repo.state,
                builder: (context, state, _) {
                  final look = state?.look ?? MochiLook.starter;
                  return Column(children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 5, 16, 8),
                      child: Row(children: [
                        _CircleButton(
                            label: 'Back',
                            icon: Icons.arrow_back_rounded,
                            onPressed: () => Navigator.maybePop(context)),
                        const SizedBox(width: 12),
                        const Expanded(
                            child: Text('Shop',
                                maxLines: 1,
                                style: TextStyle(
                                    color: _cream,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w900))),
                        _Balance(aura: state?.aura ?? 0),
                      ]),
                    ),
                    Expanded(child: _catalog(look)),
                  ]);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _catalog(MochiLook look) {
    final options = items.where((item) => item.outfit == outfits).toList();
    final featuredId = outfits ? 'dawn-seraph' : 'solar-impact';
    final featured =
        options.where((item) => item.id == featuredId).firstOrNull ??
            options.firstOrNull;
    return CustomScrollView(
      controller: scroll,
      slivers: [
        if (featured != null)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            sliver: SliverToBoxAdapter(
              child: _Featured(item: featured, onTap: () => _preview(featured)),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
              child: _Categories(outfits: outfits, onChange: _category)),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 17, 18, 11),
          sliver: SliverToBoxAdapter(
            child: Row(children: [
              Expanded(
                  child: Text(outfits ? 'All outfits' : 'All workout auras',
                      style: const TextStyle(
                          color: _cream,
                          fontSize: 19,
                          fontWeight: FontWeight.w900))),
              if (options.isNotEmpty)
                Text('${options.length} looks',
                    style: const TextStyle(color: _muted, fontSize: 13)),
            ]),
          ),
        ),
        if (options.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
                child: items.isNotEmpty
                    ? const Text('More looks are coming.',
                        style: TextStyle(color: _muted))
                    : connecting
                        ? const CircularProgressIndicator(color: _peach)
                        : TextButton(
                            onPressed: _connect,
                            child: const Text('Reload shop'))),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverLayoutBuilder(builder: (context, constraints) {
              final width = constraints.crossAxisExtent;
              return SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: width >= 522 ? 4 : (width >= 292 ? 3 : 2),
                  crossAxisSpacing: 9,
                  mainAxisSpacing: 9,
                  mainAxisExtent: width >= 522 ? 168 : 144,
                ),
                itemCount: options.length,
                itemBuilder: (_, index) {
                  final item = options[index];
                  return MochiShopTile(
                      item: item,
                      look: look,
                      colorTiles: true,
                      onTap: () => _preview(item));
                },
              );
            }),
          ),
        SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}

class _Featured extends StatelessWidget {
  final MochiShopItem item;
  final VoidCallback onTap;
  const _Featured({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = _tint(item.glow);
    return Material(
      color: const Color(0xFF332344),
      borderRadius: BorderRadius.circular(27),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            const Color(0xFF36254A),
            Color.lerp(const Color(0xFF3D264B), item.glow, .32)!,
            const Color(0xFF29223B),
          ], begin: Alignment.bottomLeft, end: Alignment.topRight),
          borderRadius: BorderRadius.circular(27),
          border: Border.all(color: color.withValues(alpha: .24)),
        ),
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 172,
            child: Stack(children: [
              Positioned(
                  right: -14,
                  top: -13,
                  bottom: -14,
                  width: 209,
                  child: ExcludeSemantics(child: item.thumb())),
              Positioned(
                  right: 18,
                  top: 24,
                  child: MochiSparkle(size: 19, color: color)),
              Positioned(
                  right: 139,
                  bottom: 24,
                  child: MochiSparkle(size: 11, color: color)),
              Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: .56,
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(17, 11, 4, 11),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  item.outfit
                                      ? 'Featured outfit'
                                      : 'Featured aura',
                                  style: TextStyle(
                                      color: color,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 5),
                              Text(item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: _cream,
                                      fontSize: 28,
                                      height: 1.02,
                                      letterSpacing: -.8,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 13),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(14)),
                                child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                        horizontal: 11, vertical: 6),
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text('Try on',
                                              style: TextStyle(
                                                  color: _background,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w900)),
                                          SizedBox(width: 5),
                                          Icon(Icons.arrow_forward_rounded,
                                              size: 14, color: _background),
                                        ])),
                              ),
                            ])),
                  )),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  final bool outfits;
  final ValueChanged<bool> onChange;
  const _Categories({required this.outfits, required this.onChange});

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final (value, title, icon) in [
          (true, 'Outfits', Icons.checkroom_rounded),
          (false, 'Workout auras', Icons.flash_on_rounded),
        ]) ...[
          if (!value) const SizedBox(width: 9),
          Expanded(
              child: Semantics(
            selected: outfits == value,
            button: true,
            child: Material(
              color: value == outfits ? const Color(0xFFEDDDFB) : _surface,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                      color: value == outfits ? Colors.transparent : _edge)),
              child: InkWell(
                key: ValueKey('mochi-shop-tab-${value ? 'outfits' : 'auras'}'),
                borderRadius: BorderRadius.circular(18),
                onTap: () => onChange(value),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 13),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon,
                            size: 17,
                            color: value == outfits ? _background : _muted),
                        const SizedBox(width: 6),
                        Flexible(
                            child: Text(title,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color:
                                        value == outfits ? _background : _cream,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13))),
                      ]),
                ),
              ),
            ),
          )),
        ],
      ]);
}

class _Balance extends StatelessWidget {
  final int aura;
  const _Balance({required this.aura});

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$aura Aura',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
              color: const Color(0xFF3C2C4A),
              borderRadius: BorderRadius.circular(24)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const AuraCrystal(size: 16, color: _peach),
            const SizedBox(width: 6),
            Text('$aura',
                style: const TextStyle(
                    color: _cream, fontSize: 15, fontWeight: FontWeight.w900)),
          ]),
        ),
      );
}

class _CircleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  const _CircleButton(
      {required this.label, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(icon, color: _cream, size: 21),
        style: IconButton.styleFrom(
            backgroundColor: _surface, fixedSize: const Size.square(44)),
      );
}

/// Also used by the compact row on Mochi's profile.
class MochiShopTile extends StatelessWidget {
  final MochiShopItem item;
  final MochiLook look;
  final VoidCallback onTap;
  final bool colorTiles;
  const MochiShopTile(
      {super.key,
      required this.item,
      required this.look,
      required this.onTap,
      this.colorTiles = false});

  @override
  Widget build(BuildContext context) {
    final wearing = item.equipped(look);
    final owned = item.owned(look);
    final tint = _tint(item.glow);
    final base = colorTiles ? _surface : const Color(0xFF242229);
    return Material(
      color: base,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(19),
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [Color.lerp(base, item.glow, .24)!, base],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter),
          borderRadius: BorderRadius.circular(19),
          border:
              Border.all(color: tint.withValues(alpha: wearing ? .63 : .18)),
        ),
        child: InkWell(
          key: ValueKey('mochi-shop-item-${item.id}'),
          onTap: onTap,
          child: Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 8, 5, 9),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: item.thumb()),
                    const SizedBox(height: 2),
                    Text(item.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: _cream,
                            fontSize: 12.5,
                            height: 1.1,
                            fontWeight: FontWeight.w900)),
                    const SizedBox(height: 5),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (!owned) ...[
                        AuraCrystal(size: 11, color: tint),
                        const SizedBox(width: 4),
                      ],
                      Text(
                          wearing
                              ? 'Wearing'
                              : item.price == 0
                                  ? 'Free'
                                  : owned
                                      ? 'Owned'
                                      : '${item.price}',
                          style: TextStyle(
                              color: tint,
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ]),
            ),
            if (wearing || !owned)
              Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color:
                          wearing ? tint : _background.withValues(alpha: .66),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                        wearing
                            ? Icons.check_rounded
                            : Icons.lock_outline_rounded,
                        size: 11,
                        color: wearing ? _background : tint),
                  )),
          ]),
        ),
      ),
    );
  }
}

class _TryOn extends StatefulWidget {
  final MochiShopItem item;
  final ValueNotifier<MochiCatalog?> online;
  final Future<void> Function() reconnect;
  const _TryOn(
      {required this.item, required this.online, required this.reconnect});

  @override
  State<_TryOn> createState() => _TryOnState();
}

class _TryOnState extends State<_TryOn> {
  final repo = MochiRepository.shared;
  bool alternate = false;
  bool busy = false;
  int replay = 0;
  String? error;

  Future<void> _act(MochiShopItem item, MochiLook look, int balance,
      MochiCatalog? catalog) async {
    if (catalog == null) {
      setState(() {
        busy = true;
        error = null;
      });
      try {
        await widget.reconnect();
        if (mounted && widget.online.value == null) {
          setState(() =>
              error = 'The shop is offline. You can still try on every look.');
        }
      } finally {
        if (mounted) setState(() => busy = false);
      }
      return;
    }
    final buy = !item.owned(look);
    if (buy && !catalog.premium) {
      await showProSheet(context, ProFeature.shop);
      if (mounted) await widget.reconnect();
      return;
    }
    if (buy) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Unlock ${item.name}?'),
          content: Text(
              'Spend ${item.price} Aura to unlock this ${item.outfit ? 'outfit' : 'workout aura'}. You’ll have ${balance - item.price} Aura left.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Unlock and wear')),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await repo.equip(item.id, price: buy ? item.price : null);
    } catch (failure) {
      if (!mounted) return;
      final response = failure is DioException ? failure.response : null;
      if (response?.statusCode == 402) {
        widget.online.value = MochiCatalog(catalog.items, false);
      }
      final body = response?.data;
      setState(() => error = body is Map && body['error'] is String
          ? body['error'] as String
          : 'Couldn’t save your change. Please try again.');
      await repo.refresh(force: true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: Theme.of(context).copyWith(
          textTheme: Theme.of(context).textTheme.apply(fontFamily: 'Nunito'),
        ),
        child: ValueListenableBuilder(
          valueListenable: widget.online,
          builder: (context, catalog, _) => ValueListenableBuilder(
            valueListenable: repo.state,
            builder: (context, state, _) {
              final item = catalog?.byId(widget.item.id) ?? widget.item;
              final look = state?.look ?? MochiLook.starter;
              final preview = MochiLook(
                  look.version,
                  item.outfit
                      ? item.id
                      : alternate
                          ? look.outfit
                          : MochiLook.starter.outfit,
                  item.outfit ? look.workoutAura : item.id,
                  look.owned);
              final flavour = (state ?? MochiState.starter()).flavour;
              final workout = !item.outfit || alternate;
              final balance = state?.aura ?? 0;
              final wearing = item.equipped(look);
              final owned = item.owned(look);
              final short =
                  !owned && catalog?.premium == true && balance < item.price;
              final label = wearing
                  ? 'Wearing'
                  : catalog == null
                      ? 'Reconnect to shop'
                      : owned
                          ? 'Wear ${item.name}'
                          : catalog.premium == false
                              ? 'Unlock with Pro'
                              : short
                                  ? 'Earn ${item.price - balance} more Aura'
                                  : 'Unlock for ${item.price} Aura';
              final tint = _tint(item.glow);
              final showAlternate = item.outfit
                  ? catalog != null || item.id == MochiLook.starter.outfit
                  : catalog != null && look.outfit != MochiLook.starter.outfit;
              return FractionallySizedBox(
                heightFactor: .91,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(children: [
                      const SizedBox(height: 10),
                      Container(
                          width: 34,
                          height: 4,
                          decoration: BoxDecoration(
                              color: _edge,
                              borderRadius: BorderRadius.circular(4))),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 5, 13, 3),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  item.outfit
                                      ? 'Try on outfit'
                                      : 'Preview workout aura',
                                  style: const TextStyle(
                                      color: _cream,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800))),
                          _Balance(aura: balance),
                          const SizedBox(width: 4),
                          _CircleButton(
                              label: 'Close preview',
                              icon: Icons.close_rounded,
                              onPressed: () => Navigator.pop(context)),
                        ]),
                      ),
                      Expanded(
                          child: LayoutBuilder(builder: (context, constraints) {
                        final stageHeight =
                            (constraints.maxHeight - 120).clamp(180.0, 414.0);
                        return ListView(
                          padding: const EdgeInsets.fromLTRB(15, 4, 15, 15),
                          children: [
                            Container(
                              height: stageHeight,
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                    center: const Alignment(0, -.16),
                                    radius: .8,
                                    colors: [
                                      Color.lerp(const Color(0xFF342444),
                                          item.glow, .42)!,
                                      const Color(0xFF251A36),
                                      const Color(0xFF191425),
                                    ]),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(
                                    color: tint.withValues(alpha: .21)),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child:
                                  Stack(alignment: Alignment.center, children: [
                                Positioned(
                                    left: 23,
                                    top: 56,
                                    child: MochiSparkle(
                                        size: 18,
                                        color: tint.withValues(alpha: .64))),
                                Positioned(
                                    right: 38,
                                    bottom: 40,
                                    child: MochiSparkle(
                                        size: 14,
                                        color: tint.withValues(alpha: .57))),
                                Positioned(
                                    right: 63,
                                    top: 77,
                                    child: MochiSparkle(
                                        size: 8,
                                        color: tint.withValues(alpha: .65))),
                                Semantics(
                                  label: '${item.name} try-on preview',
                                  child: MochiOutfit(
                                    key: ValueKey(replay),
                                    path: preview.path(flavour.name,
                                        workout: workout),
                                    size: stageHeight,
                                    fallback: item.thumb(),
                                  ),
                                ),
                                Positioned(
                                    right: 9,
                                    top: 9,
                                    child: _CircleButton(
                                        label: 'Replay animation',
                                        icon: Icons.replay_rounded,
                                        onPressed: () =>
                                            setState(() => replay++))),
                                if (showAlternate)
                                  Positioned(
                                      left: 10,
                                      bottom: 10,
                                      child: TextButton.icon(
                                        onPressed: () => setState(
                                            () => alternate = !alternate),
                                        style: TextButton.styleFrom(
                                            backgroundColor: _surface,
                                            foregroundColor: _cream,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12)),
                                        icon: Icon(
                                            alternate
                                                ? Icons.restart_alt_rounded
                                                : item.outfit
                                                    ? Icons
                                                        .fitness_center_rounded
                                                    : Icons.checkroom_rounded,
                                            size: 16),
                                        label: Text(alternate
                                            ? (item.outfit
                                                ? 'Standing pose'
                                                : 'Starter outfit')
                                            : item.outfit
                                                ? 'Try a lift'
                                                : 'Use my outfit'),
                                      )),
                              ]),
                            ),
                            const SizedBox(height: 14),
                            Text(item.name,
                                key: const ValueKey('mochi-preview-name'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: _cream,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -.65,
                                    height: 1.05)),
                            if (item.detail.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(item.detail,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: _muted,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600)),
                            ],
                            const SizedBox(height: 10),
                            Center(
                                child: _PreviewPrice(
                                    item: item, owned: owned, tint: tint)),
                          ],
                        );
                      })),
                      SafeArea(
                        top: false,
                        minimum: const EdgeInsets.fromLTRB(16, 7, 16, 14),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          if (error != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: Text(error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      color: _peach, fontSize: 12)),
                            ),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton(
                              key: const ValueKey('mochi-shop-action'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(50),
                                backgroundColor: _peach,
                                foregroundColor: _background,
                                disabledBackgroundColor:
                                    const Color(0xFF3F3050),
                                disabledForegroundColor: _cream,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(17)),
                              ),
                              onPressed: wearing || short || busy
                                  ? null
                                  : () => _act(item, look, balance, catalog),
                              child: Text(busy ? 'One moment…' : label,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900)),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      );
}

class _PreviewPrice extends StatelessWidget {
  final MochiShopItem item;
  final bool owned;
  final Color tint;
  const _PreviewPrice(
      {required this.item, required this.owned, required this.tint});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: tint.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (!owned) ...[
            AuraCrystal(size: 13, color: tint),
            const SizedBox(width: 6),
          ],
          Text(
              item.price == 0
                  ? 'Included'
                  : owned
                      ? 'In your collection'
                      : '${item.price} Aura',
              style: TextStyle(
                  color: tint, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      );
}
