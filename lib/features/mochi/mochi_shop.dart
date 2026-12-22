import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/ds_colors.dart';
import '../../core/theme/ds_motion.dart';
import '../subscription/pro_access.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';
import 'mochi_new_outfit_view.dart';
import 'mochi_outfit.dart';
import 'mochi_repository.dart';
import 'mochi_transform.dart';
import 'mochi_visuals.dart';

/// One outfit or transformation from the server's catalog.
class MochiShopItem {
  final String id, name, detail, group;

  /// The name on a small tile.
  final String short;

  /// The colour of its tile and scene.
  final Color colour;
  final int price;

  /// A transformation: Mochi turns into it when a workout is finished.
  final bool form;
  MochiShopItem(Map j)
      : id = j['slug'],
        name = j['name'],
        short = j['short'] ?? j['name'],
        detail = j['note'],
        group = j['group'] ?? '',
        colour = Color(int.parse('ff${j['colour']}', radix: 16)),
        price = j['price'],
        form = j['form'] == true;

  bool owned(MochiLook look) => price == 0 || look.owned.contains(id);
  bool equipped(MochiLook look) => id == (form ? look.form : look.outfit);
  String art(MochiLook look) => MochiDrawing.art(id, look.rank);

  /// Night scenes carry white text.
  bool get night => colour.computeLuminance() < .24;
  Color get ink => night ? Colors.white : mochiInk;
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
    final j = await repo.closet();
    final look = repo.state.value?.look;
    if (look == null || look.version != j['version']) {
      throw const FormatException('Look out of date');
    }
    return MochiCatalog(
        (j['items'] as List).cast<Map>().map(MochiShopItem.new).toList(),
        j['premium'] == true);
  }

  /// The catalogue that ships with the app: names, prices and colours without
  /// asking the server.
  static Future<List<MochiShopItem>> bundled() async {
    try {
      final source =
          await rootBundle.loadString('assets/mochi/shop_catalog.json');
      return (jsonDecode(source) as List)
          .cast<Map>()
          .map(MochiShopItem.new)
          .toList();
    } on FlutterError {
      return const [];
    }
  }

  MochiShopItem? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }
}

/// Mochi's shop: the picked item on a stage with its own scene, and every
/// outfit or transformation on a shelf below. Tapping one puts it on Mochi
/// straight away.
class MochiShop extends StatefulWidget {
  /// The item to show first.
  final String? item;

  /// Opens on the transformations.
  final bool forms;
  const MochiShop({super.key, this.item, this.forms = false});

  @override
  State<MochiShop> createState() => _MochiShopState();
}

class _MochiShopState extends State<MochiShop> {
  final _repo = MochiRepository.shared;
  List<MochiShopItem> _items = [];
  MochiCatalog? _catalog;
  bool _connecting = true, _busy = false;
  late bool _forms = widget.forms;

  /// The picked item on each tab.
  late String? _outfit = widget.forms ? null : widget.item;
  late String? _form = widget.forms ? widget.item : null;
  String? get _picked => _forms ? _form : _outfit;
  set _picked(String? id) => _forms ? _form = id : _outfit = id;

  @override
  void initState() {
    super.initState();
    unawaited(_loadBundled());
    unawaited(_connect());
  }

  Future<void> _loadBundled() async {
    final bundled = await MochiCatalog.bundled();
    if (mounted && _catalog == null) setState(() => _items = bundled);
  }

  Future<void> _connect() async {
    if (!_connecting) setState(() => _connecting = true);
    MochiCatalog? catalog;
    try {
      catalog = await MochiCatalog.load();
    } catch (_) {
      // Offline: everything can still be tried on.
    }
    if (!mounted) return;
    setState(() {
      _connecting = false;
      _catalog = catalog;
      // Items this app version can't draw stay out of the shop.
      if (catalog != null) {
        _items = catalog.items.where((i) => MochiDrawing.has(i.id)).toList();
      }
    });
  }

  List<MochiShopItem> get _shelf =>
      _items.where((i) => i.form == _forms).toList();

  /// The tapped item, or something new to look at.
  MochiShopItem? _shown(MochiLook look) {
    final items = _shelf;
    for (final i in items) {
      if (i.id == _picked) return i;
    }
    if (items.isEmpty) return null;
    // Keep the first pick, so it doesn't change once the server answers.
    final first = items.firstWhere(
        (i) => (i.id == 'shark' || i.id == 'star') && !i.owned(look),
        orElse: () => items.firstWhere((i) => !i.owned(look),
            orElse: () => items.first));
    _picked = first.id;
    return first;
  }

  void _pick(MochiShopItem item) {
    if (_busy || item.id == _picked) return;
    HapticFeedback.selectionClick();
    setState(() => _picked = item.id);
  }

  void _tab(bool forms) {
    if (_busy || forms == _forms) return;
    HapticFeedback.selectionClick();
    setState(() => _forms = forms);
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: DSColors.bgCard,
        content: Text(message, style: const TextStyle(color: Colors.white))));

  Future<void> _act(MochiShopItem item, MochiLook look, int aura) async {
    final catalog = _catalog;
    if (catalog == null) {
      await _connect();
      if (mounted && _catalog == null) {
        _say('The shop is offline. You can still try everything on.');
      }
      return;
    }
    if (item.owned(look)) {
      await _send(item, off: item.form && item.equipped(look));
      return;
    }
    if (!catalog.premium) {
      await showProSheet(context, ProFeature.shop);
      if (mounted) await _connect();
      return;
    }
    final confirmed = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: const Color(0xFF141415),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
        builder: (_) => _ConfirmSheet(item: item, left: aura - item.price));
    if (confirmed != true || !mounted) return;
    if (!await _send(item, price: item.price) || !mounted) return;
    HapticFeedback.mediumImpact();
    final wear = await MochiNewOutfitView.show(context,
        item: item,
        flavour: _repo.state.value?.flavour ?? MochiProfile.flavour.value,
        rank: look.rank,
        aura: _repo.state.value?.aura ?? 0);
    if (wear && mounted) await _send(item);
  }

  /// Buys (with a [price]), puts on or turns [off]. True once the server has
  /// saved it.
  Future<bool> _send(MochiShopItem item,
      {int? price, bool off = false}) async {
    setState(() => _busy = true);
    try {
      await _repo.equip(item.id, price: price, off: off);
      return true;
    } catch (failure) {
      final response = failure is DioException ? failure.response : null;
      final body = response?.data;
      if (mounted) {
        _say(body is Map && body['error'] is String
            ? body['error'] as String
            : 'Couldn’t save your change. Please try again.');
      }
      if (response?.statusCode == 402) {
        _catalog = MochiCatalog(_catalog?.items ?? _items, false);
      }
      await _repo.refresh(force: true);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: ValueListenableBuilder(
          valueListenable: _repo.state,
          builder: (context, live, _) {
            final state = live ?? MochiState.starter();
            final look = state.look ?? MochiLook.starter;
            final item = _shown(look);
            if (item == null) return _empty();
            final height = MediaQuery.sizeOf(context).height;
            return Column(children: [
              _Stage(
                item: item,
                look: look,
                flavour: state.flavour,
                aura: state.aura,
                height: (height * .54).clamp(320.0, 520.0),
                action: _action(item, look, state.aura),
              ),
              if (_items.any((i) => i.form))
                _Tabs(forms: _forms, onTap: _tab),
              Expanded(
                  child: _Shelf(
                      key: ValueKey('mochi-shop-shelf-$_forms'),
                      items: _shelf,
                      look: look,
                      flavour: state.flavour,
                      picked: item.id,
                      onPick: _pick)),
            ]);
          },
        ),
      );

  Widget _empty() => SafeArea(
        child: Column(children: [
          const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: BackButton(color: Colors.white))),
          Expanded(
              child: Center(
                  child: _connecting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : TextButton(
                          onPressed: _connect,
                          child: const Text('Reload shop',
                              style: TextStyle(color: Colors.white))))),
        ]),
      );

  Widget _action(MochiShopItem item, MochiLook look, int aura) {
    void act() => _act(item, look, aura);
    final night = item.night;
    if (_busy) return _Action('One moment…', night: night);
    if (item.equipped(look) && !item.form) {
      return _Action('Wearing', night: night);
    }
    if (_catalog == null) {
      return _connecting
          ? _Action('Connecting…', night: night)
          : _Action('Reconnect', night: night, onTap: act);
    }
    if (item.equipped(look)) {
      return _Action('Turn off', night: night, quiet: true, onTap: act);
    }
    if (item.owned(look)) {
      return _Action(item.form ? 'Use' : 'Wear', night: night, onTap: act);
    }
    if (!_catalog!.premium) {
      return _Action('Get with Pro', night: night, onTap: act);
    }
    if (aura < item.price) {
      return _Action('${item.price - aura} more', night: night, gemAfter: true);
    }
    return _Action('Get for', price: item.price, night: night, onTap: act);
  }
}

/// Mochi in the picked look, in its scene, with the name and one button.
class _Stage extends StatelessWidget {
  final MochiShopItem item;
  final MochiLook look;
  final MochiFlavour flavour;
  final int aura;
  final double height;
  final Widget action;
  const _Stage(
      {required this.item,
      required this.look,
      required this.flavour,
      required this.aura,
      required this.height,
      required this.action});

  @override
  Widget build(BuildContext context) {
    final still = DSMotion.reduced(context);
    final top = MediaQuery.paddingOf(context).top;
    final width = MediaQuery.sizeOf(context).width;
    // Between the top bar and the name, never wider than the screen.
    final room = height - top - 56 - 74;
    final body = (room / .84).clamp(150.0, width * .84);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: item.night
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
        child: SizedBox(
          height: height,
          child: Stack(fit: StackFit.expand, children: [
            AnimatedSwitcher(
              duration: Duration(milliseconds: still ? 0 : 320),
              child: ColoredBox(
                  key: ValueKey(item.id),
                  color: item.colour,
                  child: Stack(fit: StackFit.expand, children: [
                    MochiSceneView(outfit: item.id),
                    // Calms the scene behind the name.
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                          height: 128,
                          width: double.infinity,
                          child: DecoratedBox(
                              decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      stops: const [
                                0,
                                .62
                              ],
                                      colors: [
                                item.colour.withValues(alpha: 0),
                                item.colour
                              ])))),
                    ),
                  ])),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 74,
              child: Center(
                child: _Pop(
                  // A transformation has its own, longer entrance.
                  id: item.form ? 'form' : item.id,
                  still: still || item.form,
                  child: SizedBox(
                    width: body,
                    height: body * .84,
                    child: OverflowBox(
                      maxHeight: body,
                      child: Semantics(
                        image: true,
                        label: item.form
                            ? 'Mochi as ${item.name}'
                            : 'Mochi in ${item.name}',
                        child: item.form
                            ? Center(
                                child: MochiTransform(
                                    from: look.art,
                                    to: item.id,
                                    flavour: flavour,
                                    size: body * .79))
                            : MochiFullBody(
                                look: MochiLook('', item.id, const {},
                                    rank: look.rank),
                                flavour: flavour,
                                size: body),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: top + 8,
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      tooltip: 'Back',
                      onPressed: () => Navigator.maybePop(context),
                      icon: Icon(Icons.arrow_back_ios_new_rounded,
                          color: item.ink, size: 18),
                      style: IconButton.styleFrom(
                          backgroundColor: item.ink
                              .withValues(alpha: item.night ? .16 : .1),
                          fixedSize: const Size.square(44)),
                    ),
                    MochiAuraPill(
                        key: const ValueKey('mochi-shop-aura'), aura: aura),
                  ]),
            ),
            Positioned(
              left: 20,
              right: 16,
              bottom: 16,
              child: Row(children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(item.name,
                              key: const ValueKey('mochi-shop-name'),
                              maxLines: 1,
                              style: TextStyle(
                                  color: item.ink,
                                  fontSize: 25,
                                  height: 1.1,
                                  letterSpacing: -1,
                                  fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(height: 4),
                        Text(item.detail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: item.ink.withValues(alpha: .76),
                                fontSize: 14,
                                letterSpacing: -.15,
                                fontWeight: FontWeight.w500)),
                      ]),
                ),
                const SizedBox(width: 10),
                // Large text shrinks to fit rather than push the name out.
                ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: width * .56),
                    child: FittedBox(fit: BoxFit.scaleDown, child: action)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Mochi lands with a squash each time it changes clothes.
class _Pop extends StatefulWidget {
  final String id;
  final bool still;
  final Widget child;
  const _Pop({required this.id, required this.still, required this.child});

  @override
  State<_Pop> createState() => _PopState();
}

class _PopState extends State<_Pop> with SingleTickerProviderStateMixin {
  late final _t = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520), value: 1);
  static final _x = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1.2, end: .88), weight: 40),
    TweenSequenceItem(tween: Tween(begin: .88, end: 1.03), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.03, end: 1), weight: 25),
  ]);
  static final _y = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: .6, end: 1.14), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1.14, end: .97), weight: 35),
    TweenSequenceItem(tween: Tween(begin: .97, end: 1), weight: 25),
  ]);

  @override
  void didUpdateWidget(_Pop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id && !widget.still) _t.forward(from: 0);
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) => Transform(
          alignment: const Alignment(0, .9),
          transform: Matrix4.diagonal3Values(
              _x.transform(_t.value), _y.transform(_t.value), 1),
          child: child));
}

/// Outfits or transformations.
class _Tabs extends StatelessWidget {
  final bool forms;
  final ValueChanged<bool> onTap;
  const _Tabs({required this.forms, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: const Color(0xFF1C1C1E),
              borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Row(children: [
              for (final (label, value) in const [
                ('Outfits', false),
                ('Transformations', true)
              ])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == forms,
                    child: GestureDetector(
                      key: ValueKey('mochi-shop-tab-$label'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(value),
                      child: AnimatedContainer(
                        duration: DSMotion.reduced(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        height: 40,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                            color: value == forms
                                ? Colors.white
                                : const Color(0x00FFFFFF),
                            borderRadius: BorderRadius.circular(20)),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(label,
                              style: TextStyle(
                                  color: value == forms
                                      ? const Color(0xFF111111)
                                      : const Color(0xFFA5A5AC),
                                  fontSize: 15,
                                  letterSpacing: -.2,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      );
}

/// The one button on the stage. Quiet when there is nothing to tap.
class _Action extends StatelessWidget {
  final String label;
  final int? price;
  final bool gemAfter, night, quiet;
  final VoidCallback? onTap;
  const _Action(this.label,
      {this.price,
      this.gemAfter = false,
      this.night = false,
      bool quiet = false,
      this.onTap})
      : quiet = quiet || onTap == null;

  @override
  Widget build(BuildContext context) {
    // Dark on a light scene, white on a night scene.
    final fill = night ? Colors.white : mochiInk;
    final ink = quiet == night ? Colors.white : mochiInk;
    final style = TextStyle(
        color: ink,
        fontSize: 16,
        letterSpacing: -.3,
        fontWeight: FontWeight.w600);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: price != null
          ? '$label $price Aura'
          : gemAfter
              ? '$label Aura'
              : label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: quiet ? fill.withValues(alpha: night ? .2 : .12) : fill,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('mochi-shop-action'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 19),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(label, style: style),
                if (price != null || gemAfter) ...[
                  const SizedBox(width: 7),
                  const AuraGem(size: 20),
                ],
                if (price != null) ...[
                  const SizedBox(width: 6),
                  Text('$price', style: style),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  final List<MochiShopItem> items;
  final MochiLook look;
  final MochiFlavour flavour;
  final String picked;
  final ValueChanged<MochiShopItem> onPick;
  const _Shelf(
      {super.key,
      required this.items,
      required this.look,
      required this.flavour,
      required this.picked,
      required this.onPick});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<MochiShopItem>>{};
    for (final i in items) {
      (groups[i.group] ??= []).add(i);
    }
    return ShaderMask(
      // Tiles fade out where the shelf runs on.
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [.86, 1],
          colors: [Colors.white, Color(0x00FFFFFF)]).createShader(r),
      child: CustomScrollView(
        key: const ValueKey('mochi-shop-shelf'),
        slivers: [
          for (final MapEntry(key: name, value: list) in groups.entries) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 11),
                child: list.first.form
                    ? const Text('Mochi transforms when you finish a workout.',
                        style: TextStyle(
                            color: Color(0xFFA5A5AC),
                            fontSize: 14,
                            letterSpacing: -.15))
                    : Text(name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            letterSpacing: -.4,
                            fontWeight: FontWeight.w600)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 150,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 12,
                    mainAxisExtent: MochiShopTile.heightOf(context)),
                itemCount: list.length,
                itemBuilder: (_, i) => MochiShopTile(
                    item: list[i],
                    look: look,
                    flavour: flavour,
                    selected: list[i].id == picked,
                    onTap: () => onPick(list[i])),
              ),
            ),
          ],
          SliverToBoxAdapter(
              child:
                  SizedBox(height: 44 + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
    );
  }
}

/// An outfit on its own colour with its name and price. Also used by the
/// short row on Mochi's page.
class MochiShopTile extends StatelessWidget {
  final MochiShopItem item;
  final MochiLook look;
  final MochiFlavour flavour;
  final bool selected;
  final VoidCallback onTap;
  const MochiShopTile(
      {super.key,
      required this.item,
      required this.look,
      required this.flavour,
      required this.onTap,
      this.selected = false});

  static double heightOf(BuildContext context) =>
      104 + 10 + MediaQuery.textScalerOf(context).scale(36);

  @override
  Widget build(BuildContext context) {
    final status = item.equipped(look)
        ? (item.form ? 'On' : 'Wearing')
        : item.price == 0
            ? 'Free'
            : item.owned(look)
                ? 'Owned'
                : null;
    return Semantics(
      button: true,
      selected: selected,
      label: '${item.name}, ${status ?? '${item.price} Aura'}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: ValueKey('mochi-shop-item-${item.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: 104,
            child: Stack(clipBehavior: Clip.none, children: [
              if (selected)
                Positioned.fill(
                    left: -5,
                    top: -5,
                    right: -5,
                    bottom: -5,
                    child: DecoratedBox(
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(31),
                            border:
                                Border.all(color: Colors.white, width: 2.5)))),
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: ColoredBox(
                    color: item.colour,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Center(
                          child: MochiStill(
                              outfit: item.art(look),
                              flavour: flavour,
                              width: 104)),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(item.short,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.25,
                    letterSpacing: -.2,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(children: [
              if (status == null) ...[
                const AuraGem(size: 13),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(status ?? '${item.price}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Color(0xFFA5A5AC),
                        fontSize: 12.5,
                        height: 1.25,
                        fontWeight: FontWeight.w500)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// One short question before Aura is spent.
class _ConfirmSheet extends StatelessWidget {
  final MochiShopItem item;
  final int left;
  const _ConfirmSheet({required this.item, required this.left});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 14),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('Get ${item.name}?',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    letterSpacing: -.8,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 7),
            Text('It costs ${item.price} Aura. You’ll have $left left.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFA5A5AC), fontSize: 15)),
            const SizedBox(height: 22),
            MochiWideButton(
                key: const ValueKey('mochi-shop-confirm'),
                label: 'Get it',
                fill: Colors.white,
                ink: Colors.black,
                onTap: () => Navigator.pop(context, true)),
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    foregroundColor: Colors.white),
                child: const Text('Not now', style: TextStyle(fontSize: 16))),
          ]),
        ),
      );
}
