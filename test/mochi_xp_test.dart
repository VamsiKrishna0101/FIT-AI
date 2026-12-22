import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/components/liquid_silver_bottom_bar.dart';
import 'package:setcraft/features/mochi/mochi_flavour.dart';
import 'package:setcraft/features/mochi/mochi_victory_view.dart';
import 'package:setcraft/features/mochi/mochi_profile_view.dart';
import 'package:setcraft/features/mochi/mochi_repository.dart';
import 'package:setcraft/features/mochi/mochi_badge.dart';

const _boundary = ValueKey('mochi-xp-boundary');

Future<void> _capture(WidgetTester tester, String name) =>
    tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(_boundary))
          .toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/mochi-xp-preview/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });

Widget _app(Widget home) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Inter', brightness: Brightness.dark),
      builder: (context, child) =>
          RepaintBoundary(key: _boundary, child: child!),
      home: home,
    );

final _server = {
  'name': 'Biscuit',
  'flavour': 'MANGO',
  'level': 10,
  'xp': 10,
  'xpToNext': 185,
  'totalXp': 1000,
  'rank': 'D',
  'nextRank': {'name': 'C', 'level': 20, 'aura': 200},
  'ranks': [
    {'name': 'E', 'level': 1, 'aura': 0},
    {'name': 'D', 'level': 10, 'aura': 100},
    {'name': 'C', 'level': 20, 'aura': 200},
    {'name': 'B', 'level': 35, 'aura': 300},
    {'name': 'A', 'level': 50, 'aura': 500},
    {'name': 'S', 'level': 70, 'aura': 800},
    {'name': 'SS', 'level': 90, 'aura': 1500},
  ],
  'aura': 255,
  'dailyQuests': [
    {'id':'daily-1','quest':'Qdaily','label':'Show up for yourself',
      'description':'Finish today’s workout.','condition':'WORKOUT',
      'xp':40,'aura':20,'done':false,'period':'day','custom':true},
    {'id':'daily-2','quest':'Qcheck','label':'Check in with yourself',
      'condition':'CHECK_IN','xp':15,'aura':5,'done':true,'period':'day','custom':true},
  ],
  'xpToday': 135,
  'quests': [
    {'quest': 'WORKOUT', 'label': 'Workout complete', 'xp': 40, 'done': true, 'period': 'day'},
    {'quest': 'EXERCISES', 'label': 'Exercises done', 'xp': 30, 'done': true, 'earned': 30, 'period': 'day'},
    {'quest': 'CHECK_IN', 'label': 'Daily check-in', 'xp': 15, 'done': false, 'period': 'day'},
    {'quest': 'PR', 'label': 'New personal best', 'xp': 25, 'done': true, 'period': 'day'},
    {'quest': 'PHOTO', 'label': 'Progress photo', 'xp': 20, 'done': true, 'period': 'week'},
  ],
  'rewards': [
    {'id': 'a', 'date': '2026-12-19', 'quest': 'PHOTO', 'label': 'Progress photo', 'xp': 20, 'aura': 10, 'createdAt': '2026-12-19T09:00:03Z'},
    {'id': 'b', 'date': '2026-12-19', 'quest': 'PR', 'label': 'New personal best', 'xp': 25, 'aura': 10, 'createdAt': '2026-12-19T09:00:02Z'},
    {'id': 'c', 'date': '2026-12-19', 'quest': 'EXERCISES', 'label': 'Exercises done', 'xp': 30, 'aura': 0, 'createdAt': '2026-12-19T09:00:01Z'},
    {'id': 'd', 'date': '2026-12-19', 'quest': 'WORKOUT', 'label': 'Workout complete', 'xp': 40, 'aura': 20, 'createdAt': '2026-12-19T09:00:00Z'},
  ],
  'serverTime': '2026-12-19T09:00:05Z',
};

void main() {
  setUpAll(() async {
    // Mochi's outfit art goes through the image cache, which needs a folder.
    final tmp = Directory.systemTemp.createTempSync('mochi-xp').path;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => tmp);
    for (final f in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Nunito': 'assets/fonts/Nunito.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf'
    }.entries) {
      await (FontLoader(f.key)..addFont(rootBundle.load(f.value))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MochiRepository.enabled = false;
  });
  tearDown(() {
    MochiRepository.shared.state.value = null;
    MochiProfile.flavour.value = MochiFlavour.peach;
    MochiProfile.name.value = MochiProfile.defaultName;
  });

  test('App level maths matches the server: 50, 65, 80 ... capped at 600', () {
    expect(MochiState.xpForLevel(1), 50);
    expect(MochiState.xpForLevel(38), 600);
    expect(MochiState.xpForLevel(80), 600);
    expect(MochiState.levelOf(0), (1, 0));
    expect(MochiState.levelOf(49), (1, 49));
    expect(MochiState.levelOf(55), (2, 5)); // a first workout levels up
    expect(MochiState.levelOf(990), (10, 0));
    expect(MochiState.levelOf(1000), (10, 10));
    expect(MochiState.levelOf(31040).$1, 70);
    expect(MochiState.levelOf(10000000).$1, 100);
    expect(MochiState.rankFor(9), 'E');
    expect(MochiState.rankFor(10), 'D');
    expect(MochiState.rankFor(35), 'B');
    expect(MochiState.rankFor(70), 'S');
    expect(MochiState.rankFor(100), 'SS');
    expect(MochiState.levelAura(10), 35 * 9 + 100);
  });

  test('Server JSON becomes Mochi state', () {
    final s = MochiState.fromJson(_server);
    expect(s.name, 'Biscuit');
    expect(s.flavour, MochiFlavour.mango);
    expect(s.level, 10);
    expect(s.aura, 255);
    expect(s.quests.where((q) => q.done).length, 4);
    expect(s.rewards.first.quest, 'PHOTO');
    expect(s.nextRank!.name, 'C');
    expect(s.nextRank!.aura, 200);
  });

  testWidgets('Level up: XP crosses LV 9 → LV 10 and D rank, then Continue closes',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final state = MochiState.fromJson(_server);
    final c = MochiCelebration(
        rewards: state.rewards.reversed.toList(),
        xpBefore: 1000 - 115,
        xpAfter: 1000,
        state: state);
    expect(c.levelledUp, isTrue);
    expect(c.rankedUp, isTrue);
    expect(c.auraGained, 40 + 35 + 100); // quests + level-up + D rank-up

    await tester.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            body: Center(
                child: TextButton(
                    onPressed: () => MochiVictoryView.show(context, c,
                        stats: const VictoryStats(
                            name: 'Push day',
                            minutes: 52,
                            sets: 20,
                            volumeKg: 7980)),
                    child: const Text('open')))))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    // The level is in the title and over the bar.
    expect(find.text('Level 10'), findsNWidgets(2));
    expect(find.text('10 of 185 XP'), findsOneWidget);
    expect(find.text('+115'), findsOneWidget);
    // The rank's own 100 waits for the rank page.
    expect(find.text('+75'), findsOneWidget);
    await _capture(tester, 'level-up-end');

    await tester.tap(find.byKey(const ValueKey('mochi-victory-continue')));
    await tester.pumpAndSettle();
    expect(find.text('D rank'), findsOneWidget);
    expect(find.text('Level 10. You earned your first medal.'), findsOneWidget);
    expect(find.text('+100'), findsOneWidget);
    await _capture(tester, 'rank-up');

    await tester.tap(find.byKey(const ValueKey('mochi-rank-later')));
    await tester.pumpAndSettle();
    expect(find.byType(MochiVictoryView), findsNothing);
  });

  testWidgets('Mochi profile shows level, shop, look and every rank; rename and colour',
      (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    MochiRepository.shared.state.value = MochiState.fromJson(_server);
    MochiProfile.flavour.value = MochiFlavour.mango;
    await tester.pumpWidget(_app(const MochiProfileView()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('mochi-profile-name')), findsOneWidget);
    expect(find.text('Biscuit'), findsOneWidget);
    expect(find.text('255'), findsWidgets);
    expect(find.text('Ranks'), findsOneWidget);
    expect(find.textContaining('Level 10', findRichText: true), findsWidgets);
    expect(find.text('10 levels to C'), findsOneWidget);
    expect(find.text('175 XP to level 11'), findsOneWidget);
    expect(find.byKey(const ValueKey('mochi-profile-xp')), findsOneWidget);
    await _capture(tester, 'profile-top');

    final list = find.byKey(const ValueKey('mochi-profile-list'));
    await tester.drag(list, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text("Today's quests"), findsNothing);
    expect(find.text('How to earn'), findsNothing);
    expect(find.text('XP history'), findsNothing);
    for (final r in ['E', 'D', 'C', 'B', 'A', 'S', 'SS']) {
      expect(find.byKey(ValueKey('mochi-rank-$r')), findsOneWidget);
    }
    expect(find.text('D, you’re here'), findsOneWidget);
    await _capture(tester, 'profile-middle');
    await tester.drag(list, const Offset(0, -900));
    await tester.pumpAndSettle();
    await _capture(tester, 'profile-bottom');

    await tester.drag(list, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-profile-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('mochi-rename-field')), '  Big Biscuit ');
    await tester.tap(find.byKey(const ValueKey('mochi-rename-save')));
    await tester.pumpAndSettle();
    expect(MochiProfile.name.value, 'Big Biscuit');
    expect(find.text('Big Biscuit'), findsOneWidget);

    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('mochi-profile-flavour-ube')), 200,
        scrollable: find
            .descendant(of: list, matching: find.byType(Scrollable))
            .first);
    await tester.ensureVisible(
        find.byKey(const ValueKey('mochi-profile-flavour-ube')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-profile-flavour-ube')));
    await tester.pumpAndSettle();
    expect(MochiProfile.flavour.value, MochiFlavour.ube);
    expect(MochiRepository.shared.state.value!.flavour, MochiFlavour.ube);
    // Let the image cache's cleanup timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Mochi button is the same glass and height as the bar, and opens Mochi',
      (tester) async {
    tester.view.physicalSize = const Size(1179, 720);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    MochiRepository.shared.state.value = MochiState.fromJson(_server);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(Scaffold(
        backgroundColor: Colors.black,
        extendBody: true,
        body: const SizedBox.expand(),
        bottomNavigationBar: LiquidSilverBottomBar(
            selectedIndex: 0,
            onTabSelected: (_) {},
            labels: const ['Today', 'Train', 'Body', 'Progress'],
            trailing: const MochiBadge()))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mochi-badge-body')), findsOneWidget);
    final button =
        tester.getRect(find.byKey(const ValueKey('navigation-trailing')));
    final bar =
        tester.getRect(find.byKey(const ValueKey('navigation-capsule')));
    expect(button.height, bar.height);
    expect(button.top, bar.top);
    final page = tester.getRect(find.byKey(const ValueKey('navigation-bar')));
    expect(button.right, lessThanOrEqualTo(page.right - 16));
    expect(find.bySemanticsLabel('Mochi, level 10, D rank'), findsOneWidget);
    // No quest card, level chip or Aura pill on Today any more.
    expect(find.text("Today's quest"), findsNothing);
    expect(find.text('LV 10'), findsNothing);
    await _capture(tester, 'mochi-button');

    await tester.tap(find.byKey(const ValueKey('mochi-badge')));
    await tester.pumpAndSettle();
    expect(find.byType(MochiProfileView), findsOneWidget);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });
}
