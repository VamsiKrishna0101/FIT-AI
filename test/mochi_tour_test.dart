import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/features/tour/mochi_tour.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Tab extends StatefulWidget {
  const _Tab();

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> with MochiTourHost<_Tab> {
  @override
  MochiTourTab get tourTab => MochiTourTab.today;

  @override
  bool get tourReady => true;

  @override
  Widget build(BuildContext context) {
    checkTour();
    return tourScope(Scaffold(
        body: ListView(children: const [
      MochiTourTarget(
          id: MochiTourIds.todayWeek,
          child: SizedBox(height: 120, child: Text('week box'))),
      SizedBox(height: 900),
      MochiTourTarget(
          id: MochiTourIds.todaySession,
          child: SizedBox(height: 160, child: Text('session box'))),
      SizedBox(height: 600),
    ])));
  }
}

class _TrainTab extends StatefulWidget {
  const _TrainTab();

  @override
  State<_TrainTab> createState() => _TrainTabState();
}

class _TrainTabState extends State<_TrainTab> with MochiTourHost<_TrainTab> {
  @override
  MochiTourTab get tourTab => MochiTourTab.train;

  /// Like the real tabs: ready only while it is the visible tab.
  @override
  bool get tourReady => MochiTourHub.currentTab?.call() == 1;

  @override
  Widget build(BuildContext context) {
    checkTour();
    return tourScope(const Scaffold(
        body: Column(children: [
      MochiTourTarget(
          id: MochiTourIds.trainLibrary,
          child: SizedBox(height: 80, child: Text('library box'))),
    ])));
  }
}

/// A tiny stand-in for the tab screen: Today and Train, with a bottom bar.
class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  final _nav = MochiTourController(null);
  int _index = 0;

  @override
  void initState() {
    super.initState();
    MochiTourHub.shell = _nav;
    MochiTourHub.selectTab = (i) => setState(() => _index = i);
    MochiTourHub.currentTab = () => _index;
  }

  @override
  void dispose() {
    MochiTourHub.shell = null;
    MochiTourHub.selectTab = null;
    MochiTourHub.currentTab = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: IndexedStack(
          index: _index.clamp(0, 1), children: const [_Tab(), _TrainTab()]),
      bottomNavigationBar: MochiTourScope(
          controller: _nav,
          child: Row(children: [
            for (final tab in MochiTourTab.values)
              Expanded(
                  child: MochiTourTarget(
                      id: MochiTourIds.nav(tab),
                      child: SizedBox(height: 60, child: Text(tab.name)))),
          ])));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 24; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    MochiTourController.enabled = true;
    MochiTourController.running = false;
  });
  tearDown(() => MochiTourController.enabled = false);

  testWidgets('Mochi walks through the boxes on screen, then stays away',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Tab()));
    await _settle(tester);

    expect(find.text("Hi, I'm Mochi, your coach. Let me show you around"),
        findsOneWidget);
    expect(find.text('Skip tour'), findsOneWidget);

    await tester.tap(find.byType(CustomPaint).first, warnIfMissed: false);
    await _settle(tester);
    expect(find.text('This is your week. Every day you train fills in here'),
        findsOneWidget);
    expect(find.text('1 of 6'), findsOneWidget);

    // Boxes the tab does not show (recovery) are skipped; the session box
    // far down the list is scrolled into view.
    await tester.tapAt(const Offset(5, 5));
    await _settle(tester);
    expect(
        find.text("This is today's workout. Tap it when you're ready to lift"),
        findsOneWidget);
    expect(find.text('3 of 6'), findsOneWidget);

    for (var i = 0;
        i < 4 && find.text('Skip tour').evaluate().isNotEmpty;
        i++) {
      await tester.tapAt(const Offset(5, 5));
      await _settle(tester);
    }
    expect(find.text('Skip tour'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(
        prefs.getKeys().where((k) => k.startsWith('mochi_tour_seen_v1_today')),
        isNotEmpty);

    // Opening the tab again does not repeat the tour.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(home: _Tab()));
    await _settle(tester);
    expect(find.text('Skip tour'), findsNothing);
  });

  testWidgets('Skip ends the tour and Replay brings it back', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: _Tab()));
    await _settle(tester);
    await tester.tap(find.text('Skip tour'));
    await _settle(tester);
    expect(find.text('Skip tour'), findsNothing);

    await MochiTourStore.reset();
    await _settle(tester);
    expect(find.text("Hi, I'm Mochi, your coach. Let me show you around"),
        findsOneWidget);
    await tester.tap(find.text('Skip tour'));
    await _settle(tester);
  });

  testWidgets('On first login Mochi switches to the next tab himself',
      (tester) async {
    // Body and Progress were already seen, so the full tour covers Train.
    SharedPreferences.setMockInitialValues({
      'mochi_tour_seen_v1_body_guest': true,
      'mochi_tour_seen_v1_progress_guest': true,
    });
    await tester.pumpWidget(const MaterialApp(home: _Shell()));
    await _settle(tester);
    expect(find.text("Hi, I'm Mochi, your coach. Let me show you around"),
        findsOneWidget);

    var guard = 0;
    while (find
            .text("Now let's look at Train. I'll take you there")
            .evaluate()
            .isEmpty &&
        guard++ < 10) {
      await tester.tapAt(const Offset(5, 5));
      await _settle(tester);
    }
    expect(find.text("Now let's look at Train. I'll take you there"),
        findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await _settle(tester);
    expect(
        find.text(
            'Every exercise lives here, with how-to guides. Look up any move'),
        findsOneWidget);
    expect(find.text('library box'), findsOneWidget);

    guard = 0;
    while (find
            .text("That's the whole tour! Let's get to work")
            .evaluate()
            .isEmpty &&
        guard++ < 10) {
      await tester.tapAt(const Offset(5, 5));
      await _settle(tester);
    }
    expect(
        find.text("That's the whole tour! Let's get to work"), findsOneWidget);
    // Back on Today for the goodbye.
    expect(find.text('week box'), findsOneWidget);

    await tester.tapAt(const Offset(5, 5));
    await _settle(tester);
    expect(find.text('Skip tour'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('mochi_tour_seen_v1_train_guest'), isTrue);
  });
}
