import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/components/liquid_silver_bottom_bar.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/features/mochi/mochi_badge.dart';
import 'package:setcraft/features/mochi/mochi_flavour.dart';
import 'package:setcraft/features/mochi/mochi_new_outfit_view.dart';
import 'package:setcraft/features/mochi/mochi_profile_view.dart';
import 'package:setcraft/features/mochi/mochi_repository.dart';
import 'package:setcraft/features/mochi/mochi_shop.dart';
import 'package:setcraft/features/mochi/mochi_transform.dart';
import 'package:setcraft/features/mochi/mochi_victory_view.dart';
import 'package:setcraft/features/mochi/mochi_visuals.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _boundary = ValueKey('preview');

Map<String, dynamic> _state() => {
      'name': 'Biscuit',
      'flavour': 'PEACH',
      'level': 10,
      'xp': 60,
      'xpToNext': 185,
      'rank': 'D',
      'nextRank': {'name': 'C', 'level': 20, 'aura': 200},
      'aura': 255,
      'closet': <String, dynamic>{
        'version': 'v2',
        'owned': ['bear', 'duck'],
        'outfit': 'duck',
        'form': 'star',
        'aura': 265,
      }
    };

final _catalog =
    jsonDecode(File('assets/mochi/shop_catalog.json').readAsStringSync())
        as List;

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

Future<void> _settleImages(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final tmp = Directory.systemTemp.createTempSync('mochi-preview').path;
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
  late InterceptorsWrapper mock;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MochiRepository.enabled = false;
    MochiRepository.shared.state.value = MochiState.fromJson(_state());
    mock = InterceptorsWrapper(onRequest: (options, handler) {
      if (options.path.endsWith('/closet')) {
        return handler.resolve(
            Response<Map<String, dynamic>>(requestOptions: options, data: {
          'version': 'v2',
          'premium': true,
          'items': _catalog,
        }));
      }
      handler.reject(DioException(requestOptions: options));
    });
    ApiClient.shared.client.interceptors.insert(0, mock);
  });
  tearDown(() {
    ApiClient.shared.client.interceptors.remove(mock);
    MochiRepository.shared.state.value = null;
  });

  Future<void> phone(WidgetTester tester, double height) async {
    tester.view.physicalSize = Size(1170, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('Preview: Mochi beside the tab bar', (tester) async {
    for (final (outfit, width) in [
      ('duck', 393.0),
      ('pump', 393.0),
      ('bunny', 393.0),
      ('wizard', 320.0),
      ('shark', 393.0),
      ('santa', 393.0),
      ('ninja', 393.0),
      ('astro', 393.0),
      ('rank', 360.0)
    ]) {
      tester.view.physicalSize = Size(width * 3, 420);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final json = _state();
      (json['closet'] as Map)['outfit'] = outfit;
      MochiRepository.shared.state.value = MochiState.fromJson(json);
      await tester.pumpWidget(_app(Scaffold(
          backgroundColor: Colors.black,
          extendBody: true,
          body: const SizedBox.expand(),
          bottomNavigationBar: LiquidSilverBottomBar(
              selectedIndex: 0,
              onTabSelected: (_) {},
              labels: const ['Today', 'Train', 'Body', 'Progress'],
              trailing: const MochiBadge()))));
      await _settleImages(tester);
      await _capture(tester, 'bar-$outfit');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: Mochi screen', (tester) async {
    for (final (name, w, h, scale) in [
      ('full', 393.0, 1440.0, 1.0),
      ('phone', 393.0, 852.0, 1.0),
      ('small', 320.0, 568.0, 1.0),
      ('large-text', 360.0, 1700.0, 1.6)
    ]) {
      tester.view.physicalSize = Size(w * 3, h * 3);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(_app(const MochiProfileView()));
      await _settleImages(tester);
      await _capture(tester, 'mochi-$name');
      expect(tester.takeException(), isNull, reason: name);
      await tester.pumpWidget(const SizedBox());
    }
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: Shop', (tester) async {
    await phone(tester, 844);
    await tester.pumpWidget(_app(const MochiShop()));
    await _settleImages(tester);
    await _capture(tester, 'shop-shark');
    for (final id in ['bunny', 'duck', 'santa', 'champ', 'wizard']) {
      final tile = find.byKey(ValueKey('mochi-shop-item-$id'));
      await tester.scrollUntilVisible(tile, 120,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await _settleImages(tester);
      await _capture(tester, 'shop-$id');
    }
    await tester.pumpWidget(_app(MochiNewOutfitView(
        item: MochiShopItem(_catalog[1] as Map),
        flavour: MochiFlavour.peach,
        aura: 85)));
    await tester.pumpAndSettle();
    await _capture(tester, 'shop-new-outfit');
    // Let the image cache's cleanup timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: Transformations', (tester) async {
    await phone(tester, 852);
    await tester.pumpWidget(_app(const MochiShop(forms: true)));
    await _settleImages(tester);
    for (final id in ['star', 'angel', 'sakura', 'dragon', 'thunder', 'phoenix']) {
      final tile = find.byKey(ValueKey('mochi-shop-item-$id'));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await _settleImages(tester);
      await _capture(tester, 'form-$id');
    }
    await tester.pumpWidget(_app(MochiNewOutfitView(
        item: MochiShopItem(
            _catalog.cast<Map>().firstWhere((i) => i['slug'] == 'phoenix')),
        flavour: MochiFlavour.peach,
        aura: 85)));
    await tester.pumpAndSettle();
    await _capture(tester, 'form-new');
    tester.view.physicalSize = const Size(3000, 1200);
    await tester.pumpWidget(_app(ColoredBox(
        color: const Color(0xFF1B1536),
        child: Wrap(children: [
          for (final t in [.1, .24, .32, .45, .58, .7, .76, .82, .9, 1.0])
            CustomPaint(
                size: const Size.square(200),
                painter: MochiTransformPainter(
                    from: 'duck',
                    to: 'star',
                    flavour: MochiFlavour.peach,
                    t: t)),
        ]))));
    await _capture(tester, 'form-change');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: workout finished and rank up', (tester) async {
    final semantics = tester.ensureSemantics();
    MochiVictoryView.forceMotion = true;
    addTearDown(() => MochiVictoryView.forceMotion = false);
    final json = _state();
    Future<void> play(String name, Size size, String? form, int xpBefore,
        int xpAfter, List<int> at) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 141, bottom: 102);
      addTearDown(tester.view.reset);
      (json['closet'] as Map)['form'] = form;
      final state = MochiState.fromJson(json);
      await tester.pumpWidget(_app(MochiVictoryView(
          key: ValueKey(name),
          stats: const VictoryStats(
              name: 'Push day', minutes: 52, sets: 20, volumeKg: 6400),
          celebration: MochiCelebration(rewards: [
            for (final (quest, xp) in [
              ('WORKOUT', 40),
              ('EXERCISES', 30),
              ('PR', 25)
            ])
              MochiReward(
                  id: quest,
                  date: '2026-12-22',
                  quest: quest,
                  label: quest,
                  xp: xp,
                  aura: quest == 'EXERCISES' ? 0 : 15,
                  createdAt: DateTime(2026, 12, 22)),
          ], xpBefore: xpBefore, xpAfter: xpAfter, state: state))));
      var last = 0;
      for (final ms in at) {
        await tester.pump(Duration(milliseconds: ms - last));
        last = ms;
        await _capture(tester, 'win-$name-$ms');
        expect(tester.takeException(), isNull, reason: '$name $ms');
      }
    }

    await play('star', const Size(393, 852), 'star', 1015, 1110,
        [600, 1200, 1650, 2300, 3500, 4200, 6000]);
    await play('plain', const Size(393, 852), null, 1015, 1110, [6000]);
    await play('small', const Size(320, 568), 'dragon', 1015, 1110, [6000]);
    await play('level', const Size(375, 667), 'angel', 1090, 1185, [3400, 8000]);
    // 3,515 XP is level 20: C rank.
    await play('rank', const Size(393, 852), null, 3450, 3545, [8000]);
    await tester.tap(find.byKey(const ValueKey('mochi-victory-continue')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await _capture(tester, 'win-rank-up');
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(960, 1704);
    await tester.pump(const Duration(seconds: 1));
    await _capture(tester, 'win-rank-up-small');
    expect(tester.takeException(), isNull);
    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: rank shields, small to victory size', (tester) async {
    await phone(tester, 330);
    await tester.pumpWidget(_app(Scaffold(
        backgroundColor: Colors.black,
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            for (final size in [24.0, 44.0])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final r in ['E', 'D', 'C', 'B', 'A', 'S', 'SS'])
                        RankBadge(rank: r, size: size),
                    ]),
              ),
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              RankBadge(rank: 'D', size: 150),
              SizedBox(width: 20),
              RankBadge(rank: 'SS', size: 150),
            ]),
          ]),
        ))));
    await tester.pumpAndSettle();
    await _capture(tester, 'v2-rank-shields');
  });
}
