import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/navigation/onboarding_page_route.dart';
import '../../core/theme/ds_colors.dart';
import '../../core/theme/ds_motion.dart';
import 'mochi_drawing.dart';
import 'mochi_flavour.dart';
import 'mochi_outfit.dart';
import 'mochi_repository.dart';
import 'mochi_ride_bar.dart';
import 'mochi_shop.dart';
import 'mochi_visuals.dart';

/// Mochi's own page: Mochi in its outfit's scene, the level and XP, what to
/// save up for, the road of ranks, and its look. Rename and recolour here.
class MochiProfileView extends StatefulWidget {
  const MochiProfileView({super.key});
  @override
  State<MochiProfileView> createState() => _MochiProfileViewState();
}

class _MochiProfileViewState extends State<MochiProfileView> {
  final _repo = MochiRepository.shared;
  final _scroll = ScrollController();

  /// Names and colours from the app itself, until the server answers.
  MochiCatalog _catalog = const MochiCatalog([], true);

  /// The coloured stage has scrolled under the top bar.
  bool _past = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    MochiCatalog.bundled().then((items) {
      if (mounted && _catalog.items.isEmpty) {
        setState(() => _catalog = MochiCatalog(items, true));
      }
    });
    _reload();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final past = _scroll.offset > _Stage.height - 60;
    if (past != _past) setState(() => _past = past);
  }

  Future<void> _reload() async {
    try {
      final c = await MochiCatalog.load();
      if (mounted) setState(() => _catalog = c);
    } catch (_) {
      // Offline: Mochi still shows, with the list the app came with.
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

  Future<void> _shop({String? item, bool forms = false}) async {
    await Navigator.of(context).push(
        AppPageRoute(builder: (_) => MochiShop(item: item, forms: forms)));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MochiState?>(
        valueListenable: _repo.state,
        builder: (context, live, _) {
          final s = live ?? MochiState.starter();
          final look = s.look ?? MochiLook.starter;
          final outfit = _catalog.byId(look.outfit);
          final form = look.form == null ? null : _catalog.byId(look.form!);
          final top = MediaQuery.paddingOf(context).top;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value:
                _past ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: Colors.black,
              body: Stack(children: [
                RefreshIndicator(
                  color: Colors.black,
                  backgroundColor: Colors.white,
                  edgeOffset: top + 40,
                  onRefresh: _reload,
                  child: ListView(
                    key: const ValueKey('mochi-profile-list'),
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics()),
                    padding: EdgeInsets.only(
                        bottom: MediaQuery.paddingOf(context).bottom + 32),
                    children: [
                      _Stage(
                          state: s,
                          look: look,
                          outfit: outfit?.name,
                          onRename: () => _rename(s.name),
                          onShop: _shop),
                      _Level(state: s),
                      _Goal(
                          state: s,
                          look: look,
                          catalog: _catalog,
                          onOpen: (i) => _shop(item: i.id, forms: i.form)),
                      _Section('Ranks',
                          trailing: s.nextRank == null
                              ? null
                              : '${s.nextRank!.level - s.level} levels to ${s.nextRank!.name}'),
                      _Road(state: s),
                      const _Section('Look'),
                      _Looks(
                          look: look,
                          flavour: s.flavour,
                          outfit: outfit,
                          form: form,
                          onOutfit: () => _shop(item: look.outfit),
                          onForm: () => _shop(item: look.form, forms: true)),
                      const _Section('Colour'),
                      _Colours(onPick: _pickFlavour),
                    ],
                  ),
                ),
                _TopBar(aura: s.aura, past: _past),
              ]),
            ),
          );
        },
      );
}

/// Back and the Aura balance, always in reach.
class _TopBar extends StatelessWidget {
  final int aura;
  final bool past;
  const _TopBar({required this.aura, required this.past});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [
              .6,
              1
            ],
                colors: [
              past ? Colors.black : const Color(0x00000000),
              const Color(0x00000000)
            ])),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    key: const ValueKey('mochi-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.maybePop(context),
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        color: past ? Colors.white : mochiInk, size: 18),
                    style: IconButton.styleFrom(
                        backgroundColor: past
                            ? const Color(0xFF2A2A2D)
                            : mochiInk.withValues(alpha: .1),
                        fixedSize: const Size.square(44)),
                  ),
                  MochiAuraPill(
                      key: const ValueKey('mochi-profile-aura'), aura: aura),
                ]),
          ),
        ),
      );
}

class _Section extends StatelessWidget {
  final String title;
  final String? trailing;
  const _Section(this.title, {this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 12),
        child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                  child: Semantics(
                header: true,
                child: Text(title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.5)),
              )),
              if (trailing != null)
                Text(trailing!,
                    style: const TextStyle(
                        color: _muted,
                        fontSize: 14,
                        letterSpacing: -.15,
                        fontWeight: FontWeight.w500)),
            ]),
      );
}

const _muted = Color(0xFFA5A5AC), _surface = Color(0xFF1C1C1E);

/// Mochi in its outfit's own scene, with its name and the way to the shop.
class _Stage extends StatelessWidget {
  final MochiState state;
  final MochiLook look;
  final String? outfit;
  final VoidCallback onRename, onShop;
  const _Stage(
      {required this.state,
      required this.look,
      required this.outfit,
      required this.onRename,
      required this.onShop});

  /// Below the status bar.
  static const height = 322.0;

  @override
  Widget build(BuildContext context) {
    final colour = MochiDrawing.colour(look.art);
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(40)),
      child: Container(
        color: colour,
        height: top + height,
        child: Stack(fit: StackFit.expand, children: [
          MochiSceneView(outfit: look.outfit),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 118,
              width: double.infinity,
              child: DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, .62],
                          colors: [colour.withValues(alpha: 0), colour]))),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 68,
            height: 220,
            child: OverflowBox(
              maxHeight: 262,
              alignment: Alignment.bottomCenter,
              child: Semantics(
                image: true,
                label: outfit == null ? 'Mochi' : 'Mochi in $outfit',
                child: MochiFullBody(
                    key: const ValueKey('mochi-profile-body'),
                    look: look,
                    flavour: state.flavour,
                    size: 262),
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 16,
            bottom: 16,
            child: Row(children: [
              Expanded(
                child: Semantics(
                  button: true,
                  hint: 'Rename',
                  child: InkWell(
                    key: const ValueKey('mochi-profile-rename'),
                    onTap: onRename,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(mainAxisSize: MainAxisSize.min, children: [
                              Flexible(
                                child: Text(state.name,
                                    key: const ValueKey('mochi-profile-name'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        color: mochiInk,
                                        fontSize: 25,
                                        height: 1.15,
                                        letterSpacing: -1,
                                        fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 7),
                              Icon(Icons.edit_rounded,
                                  color: mochiInk.withValues(alpha: .6),
                                  size: 16),
                            ]),
                            if (outfit != null)
                              Text(outfit!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: mochiInk.withValues(alpha: .76),
                                      fontSize: 14,
                                      letterSpacing: -.15,
                                      fontWeight: FontWeight.w500)),
                          ]),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                key: const ValueKey('mochi-profile-shop'),
                onPressed: onShop,
                style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 50),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    backgroundColor: mochiInk,
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder()),
                child: const Text('Shop',
                    style: TextStyle(
                        fontSize: 16,
                        letterSpacing: -.3,
                        fontWeight: FontWeight.w600)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The level as the one big number, over the XP bar.
class _Level extends StatelessWidget {
  final MochiState state;
  const _Level({required this.state});

  @override
  Widget build(BuildContext context) {
    final s = state;
    final maxed = s.level >= MochiState.maxLevel || s.xpToNext <= 0;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(children: [
        Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text.rich(
                  key: const ValueKey('mochi-profile-level'),
                  TextSpan(
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w600),
                      children: [
                        const TextSpan(
                            text: 'Level ',
                            style:
                                TextStyle(fontSize: 18, letterSpacing: -.4)),
                        TextSpan(
                            text: '${s.level}',
                            style: const TextStyle(
                                fontSize: 52,
                                height: 1,
                                letterSpacing: -2,
                                fontWeight: FontWeight.w700)),
                      ])),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                    maxed
                        ? 'Max level'
                        : '${s.xpToNext - s.xp} XP to level ${s.level + 1}',
                    key: const ValueKey('mochi-profile-xp-left'),
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                        color: _muted,
                        fontSize: 14,
                        letterSpacing: -.15,
                        fontWeight: FontWeight.w500)),
              ),
            ]),
        MochiRideBar(
            key: const ValueKey('mochi-profile-xp'),
            progress: maxed ? 1 : s.xp / s.xpToNext,
            flavour: s.flavour),
      ]),
    );
  }
}

/// The next thing Mochi can have, and how far away it is.
class _Goal extends StatelessWidget {
  final MochiState state;
  final MochiLook look;
  final MochiCatalog catalog;
  final ValueChanged<MochiShopItem> onOpen;
  const _Goal(
      {required this.state,
      required this.look,
      required this.catalog,
      required this.onOpen});

  /// Aura a finished workout pays.
  static const _perWorkout = 20;

  @override
  Widget build(BuildContext context) {
    final aura = state.aura;
    final open = catalog.items
        .where((i) => !i.owned(look) && MochiDrawing.has(i.art(look)))
        .toList()
      ..sort((a, b) => a.price.compareTo(b.price));
    if (open.isEmpty) return const SizedBox.shrink();
    final ready = open.where((i) => i.price <= aura).lastOrNull;
    final item = ready ?? open.first;
    final left = item.price - aura;
    final workouts = (left / _perWorkout).ceil();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('mochi-profile-goal'),
          onTap: () => onOpen(item),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
            child: Row(children: [
              _Thumb(
                  item: item,
                  art: item.art(look),
                  flavour: state.flavour,
                  width: 84,
                  height: 78),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          ready != null
                              ? 'You can get ${item.name}'
                              : '${item.name} is next',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              letterSpacing: -.4,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Text(
                          ready != null
                              ? '${item.price} of your $aura Aura'
                              : '$left more Aura, about $workouts '
                                  '${workouts == 1 ? 'workout' : 'workouts'}',
                          style: const TextStyle(
                              color: _muted,
                              fontSize: 14,
                              letterSpacing: -.15,
                              fontWeight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                            value: (aura / item.price).clamp(0.0, 1.0),
                            minHeight: 8,
                            color: Colors.white,
                            backgroundColor: const Color(0xFF38383B)),
                      ),
                    ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Mochi in one item, on that item's colour and scene.
class _Thumb extends StatelessWidget {
  final MochiShopItem? item;
  final String art;
  final MochiFlavour flavour;
  final double width, height;
  const _Thumb(
      {required this.item,
      required this.art,
      required this.flavour,
      required this.width,
      required this.height});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: width,
          height: height,
          color: item?.colour ?? const Color(0xFF2A2A2D),
          child: Stack(alignment: Alignment.center, children: [
            if (item != null)
              Positioned.fill(
                  child: Opacity(
                      opacity: .8, child: MochiSceneView(outfit: item!.id))),
            Padding(
              padding: EdgeInsets.only(top: height * .08),
              child: MochiStill(
                  outfit: art, flavour: flavour, width: height * 1.05),
            ),
          ]),
        ),
      );
}

/// Every rank as a stop on one road, with what Mochi gets there.
class _Road extends StatefulWidget {
  final MochiState state;
  const _Road({required this.state});

  static const _stop = 112.0;

  @override
  State<_Road> createState() => _RoadState();
}

class _RoadState extends State<_Road> {
  static int _at(MochiState s) =>
      s.ranks.lastIndexWhere((r) => s.level >= r.level).clamp(0, 99);

  /// Starts one stop before where Mochi is.
  late final _scroll = ScrollController(
      initialScrollOffset: ((_at(widget.state) - 1) * _Road._stop)
          .clamp(0, double.infinity)
          .toDouble());

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ranks = widget.state.ranks, current = _at(widget.state);
    return SingleChildScrollView(
      key: const ValueKey('mochi-profile-road'),
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final (i, r) in ranks.indexed)
          SizedBox(
            key: ValueKey('mochi-rank-${r.name}'),
            width: _Road._stop,
            child: MergeSemantics(
              child: Column(children: [
                ColorFiltered(
                  // Ranks ahead wait in the dark.
                  colorFilter: i > current
                      ? const ColorFilter.matrix([
                          .30, .08, .02, 0, 0, //
                          .04, .32, .02, 0, 0, //
                          .04, .08, .30, 0, 0, //
                          0, 0, 0, 1, 0,
                        ])
                      : const ColorFilter.mode(
                          Color(0x00000000), BlendMode.dst),
                  child: SizedBox(
                    height: 126,
                    child: Stack(alignment: Alignment.topCenter, children: [
                      Positioned(
                          left: 5,
                          right: 5,
                          bottom: 0,
                          height: 46,
                          child: CustomPaint(
                              painter: _Plinth(mochiRankColour(r.name)))),
                      Positioned(
                          bottom: 27,
                          child: MochiStill(
                              outfit: 'rank-${r.name}',
                              flavour: widget.state.flavour,
                              width: 98)),
                    ]),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                    i == current
                        ? '${r.name}, you’re here'
                        : '${r.name}, level ${r.level}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        color: i == current ? Colors.white : _muted,
                        fontSize: 13,
                        letterSpacing: -.15,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(mochiRankReward(r.name),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: _muted, fontSize: 12.5, letterSpacing: -.1)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// The round stand a rank's Mochi is on.
class _Plinth extends CustomPainter {
  final Color colour;
  const _Plinth(this.colour);

  @override
  void paint(Canvas canvas, Size size) {
    const lid = 20.0;
    final top = Rect.fromLTWH(0, 0, size.width, lid);
    final side = Path()
      ..moveTo(0, lid / 2)
      ..lineTo(0, size.height - lid / 2)
      ..arcTo(Rect.fromLTWH(0, size.height - lid, size.width, lid), math.pi,
          -math.pi, false)
      ..lineTo(size.width, lid / 2)
      ..close();
    canvas.drawPath(
        side,
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colour,
                Color.lerp(colour, Colors.black, .45)!
              ]).createShader(Offset.zero & size));
    canvas.drawOval(top, Paint()..color = Color.lerp(colour, Colors.white, .5)!);
  }

  @override
  bool shouldRepaint(_Plinth old) => old.colour != colour;
}

/// What Mochi wears and what it turns into. Each opens the shop there.
class _Looks extends StatelessWidget {
  final MochiLook look;
  final MochiFlavour flavour;
  final MochiShopItem? outfit, form;
  final VoidCallback onOutfit, onForm;
  const _Looks(
      {required this.look,
      required this.flavour,
      required this.outfit,
      required this.form,
      required this.onOutfit,
      required this.onForm});

  @override
  Widget build(BuildContext context) {
    Widget card(String key, String label, String name, MochiShopItem? item,
            String art, VoidCallback onTap) =>
        Expanded(
          child: Material(
            color: _surface,
            borderRadius: BorderRadius.circular(28),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey(key),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Thumb(
                          item: item,
                          art: art,
                          flavour: flavour,
                          width: double.infinity,
                          height: 112),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      letterSpacing: -.3,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: _muted,
                                      fontSize: 13,
                                      letterSpacing: -.1)),
                            ]),
                      ),
                    ]),
              ),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        card('mochi-look-outfit', 'Outfit', outfit?.name ?? 'Outfit', outfit,
            look.art, onOutfit),
        const SizedBox(width: 10),
        card('mochi-look-form', 'After a workout', form?.name ?? 'Transform',
            form, look.form ?? MochiDrawing.bare, onForm),
      ]),
    );
  }
}

/// The four Mochi colours.
class _Colours extends StatelessWidget {
  final ValueChanged<MochiFlavour> onPick;
  const _Colours({required this.onPick});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MochiFlavour>(
        valueListenable: MochiProfile.flavour,
        builder: (context, own, _) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            for (final f in MochiFlavour.values) ...[
              if (f.index > 0) const SizedBox(width: 10),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: f == own,
                  label: f.label,
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: ValueKey('mochi-profile-flavour-${f.name}'),
                    onTap: () => onPick(f),
                    child: Column(children: [
                      AnimatedContainer(
                        duration: DSMotion.reduced(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 200),
                        height: 78,
                        alignment: const Alignment(0, .3),
                        decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                                color: f == own
                                    ? Colors.white
                                    : const Color(0x00FFFFFF),
                                width: 2.5)),
                        child: MochiStill(
                            outfit: MochiDrawing.bare, flavour: f, width: 74),
                      ),
                      const SizedBox(height: 7),
                      Text(f.label,
                          style: TextStyle(
                              color: f == own ? Colors.white : _muted,
                              fontSize: 13,
                              letterSpacing: -.1,
                              fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
              ),
            ],
          ]),
        ),
      );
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
