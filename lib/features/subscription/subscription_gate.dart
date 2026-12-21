import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/branding/setcraft_launch_screen.dart';
import '../../core/network/api_client.dart';
import 'free_steps.dart';
import 'pro_access.dart';
import 'subscription_service.dart';
import 'subscription_view.dart';

/// Opens the app for Pro members and for anyone who chose "Continue free".
/// Everyone else sees the paywall first. The server guards each Pro action.
class SubscriptionGate extends StatefulWidget {
  final Widget child;
  final SubscriptionService? service;
  final SubscriptionPreparation? preparation;
  final Future<void> Function()? enableReminders;
  const SubscriptionGate(
      {super.key,
      required this.child,
      this.service,
      this.preparation,
      this.enableReminders});

  @override
  State<SubscriptionGate> createState() => _SubscriptionGateState();
}

class _SubscriptionGateState extends State<SubscriptionGate>
    with WidgetsBindingObserver {
  late final service = widget.service ?? SubscriptionService.shared;
  bool _loaded = false, _free = false, _refreshing = false;
  Timer? _timer;

  bool get _hasAccess => service.access?.hasAccess == true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ApiClient.subscriptionRequired.addListener(_required);
    service.addListener(_accessChanged);
    final preparation = widget.preparation;
    final prepared = preparation != null &&
        identical(preparation.service, service) &&
        preparation.isCurrent;
    if (prepared) {
      // Sign-in already read the choice, so no second launch screen appears.
      _loaded = true;
      _free = FreeChoice.last;
      _accessChanged();
    } else {
      _initialize();
    }
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _refresh());
  }

  Future<void> _initialize() async {
    final free = await FreeChoice.made();
    try {
      await service.initialize();
    } catch (_) {
      // The paywall explains the problem and offers a retry. A member who
      // chose the free version keeps training offline.
    }
    if (!mounted) return;
    setState(() {
      _loaded = true;
      _free = free && !_hasAccess;
    });
  }

  /// Pro replaces the free choice, so a membership that ends later shows the
  /// paywall once more before the member continues free.
  void _accessChanged() {
    if (!_hasAccess) return;
    _free = false;
    unawaited(FreeChoice.clear());
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await service.refresh();
    } catch (_) {
      // Keep the last confirmed state; the next refresh tries again.
    } finally {
      _refreshing = false;
    }
  }

  void _continueFree() {
    setState(() => _free = true);
    unawaited(FreeChoice.save());
  }

  /// The server refused a Pro action. Offer Pro over the open screen without
  /// closing it or losing what was typed there.
  Future<void> _required() async {
    await _refresh();
    if (!mounted || _hasAccess) return;
    // The full paywall is already on screen.
    if (!_free && ModalRoute.of(context)?.isCurrent != false) return;
    await showProSheet(context, ProFeature.any, service: service);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    service.removeListener(_accessChanged);
    ApiClient.subscriptionRequired.removeListener(_required);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: service,
      builder: (context, _) => !_loaded
          ? const SetcraftLaunchScreen()
          : _hasAccess || _free
              ? FreeStepsGate(
                  service: service,
                  enableReminders: widget.enableReminders,
                  child: widget.child)
              : SubscriptionView(
                  service: service,
                  preparation: widget.preparation,
                  onContinue: () {},
                  onContinueFree: _continueFree));
}
