import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/features/mochi/mochi_badge.dart';
import 'package:setcraft/features/mochi/mochi_profile_view.dart';
import 'package:setcraft/features/mochi/mochi_repository.dart';
import 'package:setcraft/features/mochi/mochi_shop.dart';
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
      'wardrobe': {
        'version': 'v1',
        'owned': ['tide-captain'],
        'outfit': 'tide-captain',
        'workoutAura': 'divine-awakening'
      }
    };

const _catalog = [
  ('Track Club', 'track-club', 0, true),
  ('Sun Ronin', 'sun-ronin', 180, true),
  ('Storm Shinobi', 'storm-shinobi', 200, true),
  ('Ring Champ', 'ring-champ', 180, true),
  ('Tide Captain', 'tide-captain', 250, true),
  ('Polar Scout', 'polar-scout', 200, true),
  ('Flame Cub', 'flame-cub', 300, true),
  ('Night Regent', 'night-regent', 300, true),
  ('Dawn Seraph', 'dawn-seraph', 500, true),
  ('Pearl Power', 'pearl-power', 0, false),
  ('Divine Awakening', 'divine-awakening', 500, false),
];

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

/// Decodes the bundled outfit pictures so they show in the capture.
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
      if (options.path.endsWith('/wardrobe')) {
        return handler.resolve(
            Response<Map<String, dynamic>>(requestOptions: options, data: {
          'version': 'v1',
          'premium': true,
          'items': [
            for (final (name, slug, price, outfit) in _catalog)
              {
                'name': name,
                'slug': slug,
                'price': price,
                'slot': outfit ? 'outfit' : 'workoutAura',
                'exercise': outfit ? 'Outfit' : 'Clean and press',
                'fire': 'ffb070',
              }
          ]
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

  testWidgets('Preview: Today badge', (tester) async {
    await phone(tester, 200);
    await tester.pumpWidget(_app(const Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
            child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(children: [
                  Expanded(
                      child: Text('Good evening, Vamsi',
                          style: TextStyle(color: Colors.white))),
                  MochiBadge(),
                ]))))));
    await _settleImages(tester);
    await _capture(tester, 'v2-today-badge');
    // Let the image cache's cleanup timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: Mochi screen', (tester) async {
    await phone(tester, 1500);
    await tester.pumpWidget(_app(const MochiProfileView()));
    await _settleImages(tester);
    expect(find.text('Sun Ronin'), findsOneWidget);
    expect(find.text('Tide Captain'), findsOneWidget);
    await _capture(tester, 'v2-mochi-screen');
    // Let the image cache's cleanup timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Preview: Shop', (tester) async {
    await phone(tester, 844);
    await tester.pumpWidget(_app(const MochiShop()));
    await _settleImages(tester);
    await _capture(tester, 'shop-catalogue');
    await tester.tap(find.byKey(const ValueKey('mochi-shop-item-sun-ronin')));
    await _settleImages(tester);
    expect(find.text('Unlock for 180 Aura'), findsOneWidget);
    await _capture(tester, 'shop-try-on');
    // Let the image cache's cleanup timer run out.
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
