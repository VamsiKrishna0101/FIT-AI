import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/secure_session_store.dart';
import 'mochi_tour_overlay.dart';
import 'mochi_tour_steps.dart';

export 'mochi_tour_steps.dart';

/// Which tabs' tours this account has already seen, kept on the phone.
abstract final class MochiTourStore {
  static const _prefix = 'mochi_tour_seen_v1';

  /// Bumped when the tours are reset, so open tabs can show theirs again.
  static final resets = ValueNotifier<int>(0);

  static Future<String> _key(MochiTourTab tab) async {
    String? owner;
    try {
      owner = await SecureSessionStore.shared.userId;
    } catch (_) {
      owner = null;
    }
    return '${_prefix}_${tab.name}_${owner ?? 'guest'}';
  }

  static Future<bool> seen(MochiTourTab tab) async =>
      (await SharedPreferences.getInstance()).getBool(await _key(tab)) ?? false;

  static Future<void> markSeen(MochiTourTab tab) async =>
      (await SharedPreferences.getInstance()).setBool(await _key(tab), true);

  /// "Replay tour": every tab shows its tour again on the next visit.
  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    for (final tab in MochiTourTab.values) {
      await prefs.remove(await _key(tab));
    }
    resets.value++;
  }
}

/// Connects the tab tours to the tab screen, so one tour can walk through
/// every tab: Mochi switches tabs himself.
abstract final class MochiTourHub {
  static final _controllers = <MochiTourController>[];

  /// The bottom bar's boxes (each tab's button).
  static MochiTourController? shell;

  /// Set by the tab screen; null outside it (a screen opened on its own).
  static ValueSetter<int>? selectTab;
  static int Function()? currentTab;

  static MochiTourController? controllerFor(MochiTourTab tab) {
    MochiTourController? any;
    for (final controller in _controllers.reversed) {
      if (controller.tab != tab) continue;
      if (controller.isReady) return controller;
      any ??= controller;
    }
    return any;
  }

  /// Switches to [tab] if needed and waits until it has loaded.
  static Future<bool> show(MochiTourTab tab) async {
    final select = selectTab, current = currentTab;
    final switching =
        select != null && current != null && current() != tab.index;
    if (switching) {
      select(tab.index);
      await Future<void>.delayed(const Duration(milliseconds: 380));
    }
    for (var i = 0; i < 160; i++) {
      final controller = controllerFor(tab);
      if (controller?.isReady == true) {
        // Arrive at the top of the tab, as if opening it fresh.
        if (switching) await controller!.scrollBack();
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return false;
  }

  static Future<Rect?> reveal(MochiTourItem item, {required double topRoom}) {
    final id = item.step.target!;
    final controller = MochiTourIds.isNav(id) ? shell : controllerFor(item.tab);
    return controller?.reveal(id, topRoom: topRoom) ?? Future.value(null);
  }

  static Future<void> scrollBackAll() async {
    for (final controller in List.of(_controllers)) {
      await controller.scrollBack();
    }
  }
}

/// One tab's tour: the boxes it has marked and starting the walk-through.
/// The bottom bar has one too, with no tab.
class MochiTourController {
  final MochiTourTab? tab;
  MochiTourController(this.tab);

  /// The tab is showing, loaded and has real content.
  bool Function()? ready;
  bool get isReady => ready?.call() ?? true;

  /// True while any tour is on screen, so only one runs at a time.
  static bool running = false;

  /// Turned off in widget tests so existing tests never meet the tour.
  @visibleForTesting
  static bool enabled =
      kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST');

  final _targets = <String, BuildContext>{};
  bool _starting = false;

  /// This tab's tour was seen; skips the storage check on every build.
  bool _done = false;

  void _register(String id, BuildContext context) => _targets[id] = context;
  void _unregister(String id, BuildContext context) {
    if (identical(_targets[id], context)) _targets.remove(id);
  }

  BuildContext? _target(String id) {
    final context = _targets[id];
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (box.size.isEmpty) return null;
    return context;
  }

  ScrollPosition? get _scroll {
    for (final context in _targets.values) {
      if (!context.mounted) continue;
      final scrollable = Scrollable.maybeOf(context, axis: Axis.vertical);
      if (scrollable != null) return scrollable.position;
    }
    return null;
  }

  /// Brings the box into view below room for Mochi, and returns where it is
  /// on screen; null when the tab does not show that box right now.
  Future<Rect?> reveal(String id, {required double topRoom}) async {
    var context = _target(id);
    final scroll = _scroll;
    // Boxes further down a lazy list are only built once scrolled near.
    while (context == null &&
        scroll != null &&
        scroll.pixels < scroll.maxScrollExtent - 1) {
      await scroll.animateTo(
          math.min(scroll.pixels + scroll.viewportDimension * .8,
              scroll.maxScrollExtent),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic);
      await WidgetsBinding.instance.endOfFrame;
      context = _target(id);
    }
    if (context == null || !context.mounted) return null;

    final target = context;
    final inside = Scrollable.maybeOf(target, axis: Axis.vertical);
    if (inside != null && inside.context.mounted) {
      final box = target.findRenderObject() as RenderBox;
      final top = box.localToGlobal(Offset.zero).dy;
      final view =
          target.findAncestorRenderObjectOfType<RenderViewportBase>() ??
              target.findRenderObject() as RenderBox;
      final viewTop = view.localToGlobal(Offset.zero).dy;
      final viewBottom = viewTop + view.size.height;
      // Keep the whole box on screen when it fits, with room above for Mochi.
      var wanted = math.max(topRoom, viewTop + 12);
      final room = viewBottom - 100 - wanted;
      if (box.size.height > room) {
        wanted = math.max(viewTop + 12, viewBottom - 100 - box.size.height);
      }
      final position = inside.position;
      final next = (position.pixels + top - wanted)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      if ((next - position.pixels).abs() > 1) {
        await position.animateTo(next,
            duration: const Duration(milliseconds: 380),
            curve: Curves.easeOutCubic);
      }
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> scrollBack() async {
    final scroll = _scroll;
    if (scroll == null || scroll.pixels <= 0) return;
    await scroll.animateTo(0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic);
  }

  /// Shows this tab's tour once, when the tab is open, loaded and nothing
  /// else (a sheet, the paywall, a rating prompt) is on top of it.
  Future<void> maybeStart(BuildContext context, bool Function() ready) async {
    final tab = this.tab;
    if (tab == null || !enabled || _done || _starting || running) return;
    _starting = true;
    try {
      if (await MochiTourStore.seen(tab)) {
        _done = true;
        return;
      }
      // Let the tab settle, and wait out any prompt that is showing first.
      for (var tries = 0; tries < 30; tries++) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        if (!context.mounted || !ready()) return;
        if (running) return;
        if (ModalRoute.of(context)?.isCurrent == true) break;
        if (tries == 29) return;
      }
      if (!context.mounted || !ready()) return;
      final steps = mochiTourSteps[tab]!;
      if (!steps.any((s) => s.target != null && _target(s.target!) != null)) {
        return;
      }
      running = true;
      _done = true;
      await MochiTourStore.markSeen(tab);
      final items = await _items(tab);
      if (!context.mounted) return;
      await Navigator.of(context, rootNavigator: true)
          .push(MochiTourRoute(items: items));
      await MochiTourHub.scrollBackAll();
    } finally {
      running = false;
      _starting = false;
    }
  }
}

/// Today's tour on first login walks on through every tab not seen yet;
/// other tabs (or Today outside the tab screen) show only their own boxes.
Future<List<MochiTourItem>> _items(MochiTourTab tab) async {
  final steps = mochiTourSteps[tab]!;
  final own = [for (final step in steps) MochiTourItem(tab, step)];
  if (tab != MochiTourTab.today ||
      MochiTourHub.selectTab == null ||
      MochiTourHub.shell == null) {
    return own;
  }
  final rest = <MochiTourTab>[
    for (final next in MochiTourTab.values.skip(1))
      if (!await MochiTourStore.seen(next)) next
  ];
  if (rest.isEmpty) return own;
  final items = own.sublist(0, own.length - 1);
  var at = tab;
  for (final next in rest) {
    items.add(MochiTourItem(
        at,
        MochiTourStep(mochiTourHandoff[next]!,
            target: MochiTourIds.nav(next))));
    final inner = mochiTourSteps[next]!;
    // The handoff line replaces the tab's hello; one goodbye at the end.
    items.addAll([
      for (final step in inner.sublist(1, inner.length - 1))
        MochiTourItem(next, step)
    ]);
    at = next;
  }
  items.add(
      const MochiTourItem(MochiTourTab.today, MochiTourStep(mochiTourFinale)));
  return items;
}

/// Gives the boxes inside a tab access to that tab's tour.
class MochiTourScope extends InheritedWidget {
  final MochiTourController controller;
  const MochiTourScope(
      {super.key, required this.controller, required super.child});

  static MochiTourController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MochiTourScope>()?.controller;

  @override
  bool updateShouldNotify(MochiTourScope oldWidget) =>
      controller != oldWidget.controller;
}

/// Marks a box Mochi can light up and talk about. Does nothing outside a tab
/// (for example the same screen opened on its own from a notification).
class MochiTourTarget extends StatefulWidget {
  final String id;
  final Widget child;
  const MochiTourTarget({super.key, required this.id, required this.child});

  @override
  State<MochiTourTarget> createState() => _MochiTourTargetState();
}

class _MochiTourTargetState extends State<MochiTourTarget> {
  MochiTourController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = MochiTourScope.maybeOf(context);
    if (controller != _controller) {
      _controller?._unregister(widget.id, context);
      _controller = controller;
    }
    _controller?._register(widget.id, context);
  }

  @override
  void didUpdateWidget(MochiTourTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      _controller?._unregister(oldWidget.id, context);
      _controller?._register(widget.id, context);
    }
  }

  @override
  void dispose() {
    _controller?._unregister(widget.id, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// For a tab's State: owns the tour, starts it when the tab is ready and
/// again after "Replay tour".
mixin MochiTourHost<T extends StatefulWidget> on State<T> {
  late final MochiTourController tour = MochiTourController(tourTab);

  MochiTourTab get tourTab;

  /// The tab is the visible tab, finished loading and shows real content.
  bool get tourReady;

  @override
  void initState() {
    super.initState();
    tour.ready = () => mounted && tourReady;
    MochiTourHub._controllers.add(tour);
    MochiTourStore.resets.addListener(_replay);
  }

  void _replay() {
    tour._done = false;
    // Rebuilding runs checkTour from build once the tab is ready again.
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    MochiTourStore.resets.removeListener(_replay);
    MochiTourHub._controllers.remove(tour);
    super.dispose();
  }

  /// Call from build; cheap when the tour was already seen or is waiting.
  void checkTour() {
    if (!MochiTourController.enabled || !tourReady) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && tourReady) {
        unawaited(tour.maybeStart(context, () => mounted && tourReady));
      }
    });
  }

  Widget tourScope(Widget child) =>
      MochiTourScope(controller: tour, child: child);
}
