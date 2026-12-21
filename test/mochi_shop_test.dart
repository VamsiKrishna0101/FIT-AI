import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/features/mochi/mochi_repository.dart';
import 'package:setcraft/features/mochi/mochi_shop.dart';
import 'package:setcraft/features/mochi/mochi_outfit.dart';

Map<String, dynamic> state(int balance) => {
      'flavour': 'PEACH',
      'aura': balance,
      'wardrobe': {
        'version': 'v1',
        'owned': ['night-regent'],
        'outfit': 'track-club',
        'workoutAura': 'pearl-power'
      }
    };

Map<String, dynamic> piece(String name, String slug, int price,
        {bool outfit = true}) =>
    {
      'name': name,
      'slug': slug,
      'price': price,
      'slot': outfit ? 'outfit' : 'workoutAura',
      'exercise': 'Example',
      'fire': 'fb004a',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Concurrent readers get the bundled animation bytes', () async {
    const path = '/api/mochi/wardrobe/v1/dawn-seraph/idle/MATCHA';
    final first = MochiArt.load(path);
    expect(MochiArt.load(path), same(first));
    final data = await first.timeout(const Duration(seconds: 5));
    expect(data.getUint32(0), 0x52495645);
    final next = await MochiArt.load(path);
    expect(next.getUint32(0), 0x52495645);
  });

  test('Look round-trips and tracks flavour, slot and version', () {
    final look = MochiState.fromJson(state(200)).look!;
    expect(look.owned, contains('night-regent'));
    expect(look.path('peach'), '/api/mochi/wardrobe/v1/track-club/idle/PEACH');
    expect(look.path('ube', workout: true),
        '/api/mochi/wardrobe/v1/track-club/pearl-power/UBE');
    expect(MochiState.fromJson({}).look, isNull);
  });

  testWidgets(
      'Offline catalogue opens late items without losing scroll position',
      (tester) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = MochiRepository.shared;
    repo.state.value =
        MochiState.fromJson({...state(255), 'flavour': 'MATCHA'});
    addTearDown(() => repo.state.value = null);
    final requests = <String>[];
    final offline = InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options.path);
      handler.reject(DioException(requestOptions: options));
    });
    ApiClient.shared.client.interceptors.insert(0, offline);
    addTearDown(() => ApiClient.shared.client.interceptors.remove(offline));
    await tester.pumpWidget(const MaterialApp(home: MochiShop()));
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('mochi-shop-item-dawn-seraph'));
    await tester.scrollUntilVisible(tile, 270);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(tile).dy;
    await tester.tap(tile);
    await tester.pumpAndSettle();
    final preview = tester.widget<MochiOutfit>(find.byType(MochiOutfit));
    expect(preview.path, '/api/mochi/wardrobe/v1/dawn-seraph/idle/MATCHA');
    expect(find.text('Reconnect to shop'), findsOneWidget);
    expect(requests, isNot(contains(preview.path)));
    await tester.tap(find.byTooltip('Close preview'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(tile).dy, before);
    expect(tester.takeException(), isNull);
  });
  for (final (premium, balance, label) in [
    (false, 300, 'Unlock with Pro'),
    (true, 170, 'Earn 10 more Aura'),
    (true, 300, 'Unlock for 180 Aura'),
  ]) {
    testWidgets('Try-on with $label', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = MochiRepository.shared;
      repo.state.value = MochiState.fromJson(state(balance));
      final requests = <String>[];
      final mock = InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options.method);
        if (options.path.endsWith('/wardrobe')) {
          return handler.resolve(
              Response<Map<String, dynamic>>(requestOptions: options, data: {
            'version': 'v1',
            'premium': premium,
            'items': [
              piece('Track Club', 'track-club', 0),
              piece('Sun Ronin', 'sun-ronin', 180),
              piece('Night Regent', 'night-regent', 300),
              piece('Pearl Power', 'pearl-power', 0, outfit: false),
              piece('Solar Impact', 'solar-impact', 180, outfit: false),
            ]
          }));
        }
        handler.reject(DioException(requestOptions: options));
      });
      ApiClient.shared.client.interceptors.insert(0, mock);
      addTearDown(() => ApiClient.shared.client.interceptors.remove(mock));
      await tester.pumpWidget(const MaterialApp(home: MochiShop()));
      await tester.pumpAndSettle();
      expect(find.text('Shop'), findsOneWidget);
      await tester.tap(find.text('Sun Ronin'));
      await tester.pumpAndSettle();
      expect(find.text('Try on outfit'), findsOneWidget);
      expect(find.byKey(const ValueKey('mochi-preview-name')), findsOneWidget);
      expect(tester.widget<MochiOutfit>(find.byType(MochiOutfit)).path,
          '/api/mochi/wardrobe/v1/sun-ronin/idle/PEACH');
      expect(find.text(label), findsOneWidget);
      if (premium && balance >= 180) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(find.text('Unlock Sun Ronin?'), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Close preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Night Regent'));
      await tester.pumpAndSettle();
      expect(find.text('Wear Night Regent'), findsOneWidget);
      await tester.tap(find.byTooltip('Close preview'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Workout auras'));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const ValueKey('mochi-shop-item-solar-impact')));
      await tester.pumpAndSettle();
      expect(find.text('Preview workout aura'), findsOneWidget);
      expect(tester.widget<MochiOutfit>(find.byType(MochiOutfit)).path,
          '/api/mochi/wardrobe/v1/track-club/solar-impact/PEACH');
      expect(find.text(label), findsOneWidget);
      expect(requests, isNot(contains('POST')));
      expect(repo.state.value!.aura, balance);
    });
  }
}
