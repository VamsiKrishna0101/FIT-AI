import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/branding/setcraft_launch_screen.dart';
import '../../../core/components/animated_tab_stack.dart';
import '../../../core/components/liquid_silver_bottom_bar.dart';
import '../../../core/localization/setcraft_copy.dart';
import '../../../core/theme/ds_colors.dart';
import '../../../core/cache/app_data_mode.dart';
import '../../../core/health/health_sync_service.dart';
import '../../../core/health/phone_sleep_service.dart';
import '../../wellness/repositories/wellness_repository.dart';
import '../../body_scan/views/body_view.dart';
import '../../history/views/progress_view.dart';
import '../../progress/views/progress_overview_view.dart';
import '../../profile/views/profile_view.dart';
import '../../today/views/today_home_view.dart';
import '../../train/views/train_view.dart';
import '../../../core/navigation/onboarding_page_route.dart';
import '../../../core/storage/secure_session_store.dart';
import '../../notifications/services/notification_service.dart';
import '../../notifications/views/notification_settings_view.dart';
import '../../planner/views/weekly_plan_view.dart';
import '../../planner/services/weekly_plan_prompt_service.dart';
import '../../wellness/views/sleep_entry_view.dart';
import '../../nutrition/views/food_library_view.dart';
import '../../today/repositories/today_repository.dart';
import '../../subscription/subscription_view.dart';
import '../../subscription/subscription_service.dart';
import '../../rating/services/rate_app_service.dart';
import '../../mochi/mochi_badge.dart';
import '../../mochi/mochi_repository.dart';
import '../../tour/mochi_tour.dart';
import '../../subscription/pro_access.dart';

class MainDashboardScaffold extends StatefulWidget {
  final int initialIndex;

  const MainDashboardScaffold({super.key, this.initialIndex = 0});

  @override
  State<MainDashboardScaffold> createState() => _MainDashboardScaffoldState();
}

class _MainDashboardScaffoldState extends State<MainDashboardScaffold>
    with WidgetsBindingObserver {
  late int _currentIndex;
  final Set<int> _visitedTabs = {0};
  bool _modeReady = false;
  bool _checkingDashboardOpen = false;
  StreamSubscription<Map<String, String>>? _notifications;
  StreamSubscription<Object?>? _homeUpdates;

  /// Mochi's full tour points at the tab buttons and switches tabs.
  final _navTour = MochiTourController(null);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(
        HealthSyncService.shared.syncIfEnabled().catchError((Object _) {}));
    unawaited(_resumePhoneSleep());
    _currentIndex = widget.initialIndex.clamp(0, 3);
    _visitedTabs.add(_currentIndex);
    MochiTourHub.shell = _navTour;
    MochiTourHub.selectTab = _onTabSelected;
    MochiTourHub.currentTab = () => _currentIndex;
    AppDataMode.shared.addListener(_datasetChanged);
    SubscriptionService.shared.addListener(_datasetChanged);
    unawaited(_initializeMode());
    _notifications = NotificationService.shared.opened
        .listen((_) => unawaited(_handleDashboardOpen()));
    unawaited(NotificationService.shared.refresh());
    // Whatever reloads Today can have earned XP too.
    _homeUpdates = TodayRepository.shared.homeStream
        .listen((_) => unawaited(MochiRepository.shared.refresh()));
  }

  @override
  void dispose() {
    if (identical(MochiTourHub.shell, _navTour)) {
      MochiTourHub.shell = null;
      MochiTourHub.selectTab = null;
      MochiTourHub.currentTab = null;
    }
    _notifications?.cancel();
    _homeUpdates?.cancel();
    AppDataMode.shared.removeListener(_datasetChanged);
    SubscriptionService.shared.removeListener(_datasetChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _datasetChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(
          HealthSyncService.shared.syncIfEnabled().catchError((Object _) {}));
      unawaited(_resumePhoneSleep());
      unawaited(_handleDashboardOpen());
    }
  }

  Future<void> _resumePhoneSleep() async {
    if (!PhoneSleepService.shared.supported) return;
    try {
      await WellnessRepository.shared.wearableUsage();
      await PhoneSleepService.shared.resume();
    } catch (_) {
      /* No permission prompts or guessed preference when offline. */
    }
  }

  Future<void> _initializeMode() async {
    await AppDataMode.shared.initialize();
    if (mounted) setState(() => _modeReady = true);
    if (mounted) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => unawaited(_handleDashboardOpen()));
    }
  }

  Future<void> _handleDashboardOpen() async {
    if (!mounted || !_modeReady || _checkingDashboardOpen) return;
    _checkingDashboardOpen = true;
    try {
      final notificationHandled = await _takeNotification();
      if (notificationHandled ||
          !mounted ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final generate =
          await WeeklyPlanPromptService.shared.maybePromptOnAppOpen(context);
      if (generate && mounted && ModalRoute.of(context)?.isCurrent == true) {
        _openRoute(const WeeklyPlanView(startGenerationOnOpen: true));
      } else if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        await RateAppService.shared.maybePrompt(context);
      }
    } finally {
      _checkingDashboardOpen = false;
    }
  }

  Future<bool> _takeNotification() async {
    if (!mounted || !_modeReady) return false;
    final data = NotificationService.shared.takePending();
    if (data == null) return false;
    if (data['userId'] != await SecureSessionStore.shared.userId || !mounted) {
      return true;
    }
    final dashboard = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == dashboard);

    switch (data['type']) {
      case 'TRIAL_ENDING':
      case 'TRIAL_EXPIRED':
        _openRoute(const SubscriptionView());
        break;
      case 'REST_FINISHED':
      case 'WORKOUT':
        final date = DateTime.tryParse(data['date'] ?? '');
        if (date == null) break;
        _openRoute(TrainView(
            standalone: true,
            initialDate: data['date'],
            notificationId:
                data['type'] == 'WORKOUT' ? data['notificationId'] : null));
        break;
      case 'SUMMARY':
        final end = DateTime.tryParse(data['date'] ?? '');
        if (end == null) break;
        _openRoute(ProgressOverviewView(
            standalone: true,
            initialRange: DateTimeRange(
                start: DateTime(end.year, end.month, end.day - 6), end: end)));
        break;
      case 'PLAN_READY':
      case 'PLAN_AVAILABLE':
        if (!await ensurePro(context, ProFeature.plan) || !mounted) break;
        _openRoute(WeeklyPlanView(initialPlanId: data['targetId']));
        break;
      case 'CHECK_IN':
        if (!await ensurePro(context, ProFeature.recovery) || !mounted) break;
        await Navigator.of(context).push(AppPageRoute<void>(
            page: SleepEntryView(
                initialDate: DateTime.tryParse(data['date'] ?? ''))));
        TodayRepository.shared.invalidate();
        break;
      case 'MEAL':
        if (!await ensurePro(context, ProFeature.food) || !mounted) break;
        _openRoute(FoodLibraryView(
            initialDate: DateTime.tryParse(data['date'] ?? ''),
            initialMealType: data['targetId'] ?? 'LUNCH',
            onMealAdded: () => TodayRepository.shared.invalidate()));
        break;
      case 'TEST':
        _openRoute(const NotificationSettingsView());
        break;
    }
    return true;
  }

  void _onTabSelected(int index) {
    final next = index.clamp(0, 3);
    if (next == _currentIndex) return;
    setState(() {
      _currentIndex = next;
      _visitedTabs.add(next);
    });
  }

  void _openRoute(Widget page) {
    Navigator.of(context).push(AppPageRoute<void>(page: page));
  }

  @override
  Widget build(BuildContext context) {
    if (!_modeReady) return const SetcraftLaunchScreen();
    final copy = SetcraftCopy.of(context);
    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) _onTabSelected(0);
      },
      child: Scaffold(
        backgroundColor: DSColors.dashboardBg,
        extendBody: true,
        // Preserve the Scaffold's dock inset for each tab's scroll padding.
        body: AnimatedTabStack(
          key: ValueKey(AppDataMode.shared.dataset),
          index: _currentIndex,
          children: <Widget>[
            _visitedTabs.contains(0)
                ? TodayHomeView(
                    isActive: _currentIndex == 0,
                    onSelectTab: _onTabSelected,
                    onOpenProfile: () => _openRoute(const ProfileView()),
                  )
                : const SizedBox.shrink(),
            _visitedTabs.contains(1)
                ? TrainView(isActive: _currentIndex == 1)
                : const SizedBox.shrink(),
            _visitedTabs.contains(2)
                ? BodyView(
                    onTrain: () => _onTabSelected(1),
                    isActive: _currentIndex == 2)
                : const SizedBox.shrink(),
            _visitedTabs.contains(3)
                ? ProgressView(isActive: _currentIndex == 3)
                : const SizedBox.shrink(),
          ]
              .asMap()
              .entries
              .map((entry) => TickerMode(
                  enabled: _currentIndex == entry.key, child: entry.value))
              .toList(),
        ),
        bottomNavigationBar: MochiTourScope(
          controller: _navTour,
          child: LiquidSilverBottomBar(
            selectedIndex: _currentIndex,
            onTabSelected: _onTabSelected,
            labels: [
              copy.text('today'),
              copy.text('train'),
              copy.text('body'),
              copy.text('progress'),
            ],
            wrapTab: (index, button) => MochiTourTarget(
                id: MochiTourIds.nav(MochiTourTab.values[index]),
                child: button),
            trailing: const MochiBadge(),
          ),
        ),
      ),
    );
  }
}
