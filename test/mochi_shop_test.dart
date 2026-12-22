import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/features/mochi/mochi_drawing.dart';
import 'package:setcraft/features/mochi/mochi_outfit.dart';
import 'package:setcraft/features/mochi/mochi_repository.dart';
import 'package:setcraft/features/mochi/mochi_shop.dart';
import 'package:setcraft/features/onboarding/components/coach_mascot.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> state(int balance) => {
      'flavour': 'PEACH',
      // The old balance still counts Aura spent on retired outfits.
      'aura': 5,
      'wardrobe': {
        'version': 'v1',
        'owned': ['night-regent'],
        'outfit': 'night-regent',
        'workoutAura': 'pearl-power'
      },
      'closet': {
        'version': 'v2',
        'owned': ['bear'],
        'outfit': 'pump',
        'aura': balance,
      }
    };

Map<String, dynamic> piece(String name, String slug, int price,
        {bool form = false}) =>
    {
      'name': name,
      'slug': slug,
      'price': price,
      'note': 'Example',
      'colour': 'fb004a',
      if (form) 'form': true,
    };

String? outfitOn(WidgetTester tester) => tester
    .widget<CoachMascot>(find.descendant(
        of: find.byType(MochiFullBody), matching: find.byType(CoachMascot)))
    .outfit;

Finder tile(String id) => find.byKey(ValueKey('mochi-shop-item-$id'));
final action = find.byKey(const ValueKey('mochi-shop-action'));
Finder actionText(String text) =>
    find.descendant(of: action, matching: find.text(text));

/// Answers like the server: buying adds the outfit, wearing puts it on.
class FakeServer extends Interceptor {
  final bool premium;
  final Map<String, dynamic> mochi;
  final posts = <Object?>[];
  bool online = true;
  String? refuse;
  FakeServer({required this.premium, required int balance})
      : mochi = state(balance);

  Map<String, dynamic> get closet => mochi['closet'] as Map<String, dynamic>;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    void ok(Map<String, dynamic> data) => handler.resolve(
        Response<Map<String, dynamic>>(requestOptions: options, data: data));
    if (!online) return handler.reject(DioException(requestOptions: options));
    if (options.path.endsWith('/closet')) {
      return ok({
        'version': 'v2',
        'premium': premium,
        'items': [
          piece('Pump cover', 'pump', 0),
          piece('Shark hoodie', 'shark', 180),
          piece('Bear hoodie', 'bear', 180),
          piece('From a newer app', 'hologram', 180),
          piece('Star', 'star', 180, form: true),
          piece('Cloud angel', 'angel', 200, form: true),
        ]
      });
    }
    if (options.method == 'POST') {
      posts.add(options.data);
      if (refuse != null) {
        return handler.reject(DioException(
            requestOptions: options,
            response: Response(
                requestOptions: options,
                statusCode: 409,
                data: {'error': refuse})));
      }
      final body = options.data as Map;
      if (body['action'] == 'buy') {
        closet['owned'] = [...closet['owned'] as List, body['item']];
        closet['aura'] = (closet['aura'] as int) - (body['price'] as int);
      } else if (body['action'] == 'remove') {
        closet.remove('form');
      } else if (const ['star', 'angel'].contains(body['item'])) {
        closet['form'] = body['item'];
      } else {
        closet['outfit'] = body['item'];
      }
      return ok(mochi);
    }
    handler.reject(DioException(requestOptions: options));
  }
}

Future<FakeServer> openShop(WidgetTester tester,
    {bool premium = true,
    int balance = 300,
    bool online = true,
    Size size = const Size(390, 844),
    String? item,
    double text = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = MochiRepository.shared;
  repo.state.value = MochiState.fromJson(state(balance));
  addTearDown(() => repo.state.value = null);
  final server = FakeServer(premium: premium, balance: balance)
    ..online = online;
  ApiClient.shared.client.interceptors.insert(0, server);
  addTearDown(() => ApiClient.shared.client.interceptors.remove(server));
  await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(text)),
          child: child!),
      home: MochiShop(item: item)));
  await tester.pumpAndSettle();
  return server;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  TestWidgetsFlutterBinding.ensureInitialized();

  test('Look and Aura come from the closet, not the retired wardrobe', () {
    final s = MochiState.fromJson(state(200));
    expect(s.look!.outfit, 'pump');
    expect(s.look!.owned, {'bear'});
    expect(s.aura, 200);
    // A server without the closet: the free outfit and the old balance.
    final old = MochiState.fromJson(state(200)..remove('closet'));
    expect(old.look, isNull);
    expect(old.aura, 5);
  });

  testWidgets('Offline, every outfit can still be tried on', (tester) async {
    final server =
        await openShop(tester, online: false, size: const Size(360, 720));
    expect(outfitOn(tester), 'shark');
    await tester.scrollUntilVisible(tile('sushi'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(tile('sushi')).dy;
    await tester.tap(tile('sushi'));
    await tester.pumpAndSettle();
    expect(outfitOn(tester), 'sushi');
    // The shelf stays where it was.
    expect(tester.getTopLeft(tile('sushi')).dy, before);
    await tester.tap(actionText('Reconnect'));
    await tester.pumpAndSettle();
    expect(find.textContaining('The shop is offline'), findsOneWidget);
    server.online = true;
    await tester.tap(actionText('Reconnect'));
    await tester.pumpAndSettle();
    expect(actionText('Reconnect'), findsNothing);
    expect(server.posts, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Opens on the outfit that was asked for', (tester) async {
    await openShop(tester, item: 'pump');
    expect(outfitOn(tester), 'pump');
    expect(actionText('Wearing'), findsOneWidget);
  });

  testWidgets('Outfits this app cannot draw stay out of the shop',
      (tester) async {
    await openShop(tester);
    expect(tile('bear'), findsOneWidget);
    expect(tile('hologram'), findsNothing);
  });

  testWidgets('Without Pro, a priced outfit asks for Pro', (tester) async {
    final server = await openShop(tester, premium: false);
    expect(actionText('Get with Pro'), findsOneWidget);
    expect(server.posts, isEmpty);
  });

  testWidgets('Too little Aura shows how much is missing', (tester) async {
    final server = await openShop(tester, balance: 170);
    expect(actionText('10 more'), findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mochi-shop-confirm')), findsNothing);
    expect(server.posts, isEmpty);
  });

  testWidgets('Buys, celebrates, and wears it when asked', (tester) async {
    final server = await openShop(tester);
    expect(actionText('180'), findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(
        find.text('It costs 180 Aura. You’ll have 120 left.'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(server.posts, isEmpty);

    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-shop-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Shark hoodie is yours'), findsOneWidget);
    expect(find.text('120 Aura left'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mochi-new-outfit-wear')));
    await tester.pumpAndSettle();
    expect(server.posts, [
      {'action': 'buy', 'item': 'shark', 'price': 180},
      {'action': 'equip', 'item': 'shark'},
    ]);
    expect(actionText('Wearing'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('A transformation is bought, used and turned off again',
      (tester) async {
    final server = await openShop(tester);
    await tester
        .tap(find.byKey(const ValueKey('mochi-shop-tab-Transformations')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mochi-shop-name')), findsOneWidget);
    expect(tile('bear'), findsNothing);
    await tester.tap(tile('star'));
    await tester.pumpAndSettle();
    await tester.tap(actionText('180'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-shop-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Star is yours'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mochi-new-outfit-wear')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: tile('star'), matching: find.text('On')),
        findsOneWidget);
    // The outfit stays on for the rest of the day.
    expect(MochiRepository.shared.state.value!.look!.outfit, 'pump');
    expect(MochiRepository.shared.state.value!.look!.form, 'star');

    await tester.tap(actionText('Turn off'));
    await tester.pumpAndSettle();
    expect(actionText('Use'), findsOneWidget);
    expect(server.posts, [
      {'action': 'buy', 'item': 'star', 'price': 180},
      {'action': 'equip', 'item': 'star'},
      {'action': 'remove', 'item': 'star'},
    ]);
    // Back on the outfits, the first tab is as it was.
    await tester.tap(find.byKey(const ValueKey('mochi-shop-tab-Outfits')));
    await tester.pumpAndSettle();
    expect(outfitOn(tester), 'shark');
  });

  test('Nothing in the shop runs out, and the server has the same list', () {
    final app = File('assets/mochi/shop_catalog.json').readAsStringSync();
    expect(app, isNot(contains('month')));
    expect(app.toLowerCase(), isNot(contains('until')));
    final server = File('../backend/modules/mochi/closet_items.json');
    if (server.existsSync()) expect(app, server.readAsStringSync());
    for (final j in jsonDecode(app) as List) {
      final item = MochiShopItem(j as Map);
      expect(MochiDrawing.has(item.art(MochiLook.starter)), isTrue,
          reason: item.id);
      expect(MochiDrawing.colour(item.id), item.colour);
    }
  });

  testWidgets('Keep shopping leaves the new outfit owned', (tester) async {
    final server = await openShop(tester);
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-shop-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep shopping'));
    await tester.pumpAndSettle();
    expect(server.posts, hasLength(1));
    expect(actionText('Wear'), findsOneWidget);
  });

  testWidgets('A refused purchase says why and spends nothing', (tester) async {
    final server = await openShop(tester)
      ..refuse = 'Not enough Aura.';
    await tester.tap(action);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mochi-shop-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Not enough Aura.'), findsOneWidget);
    expect(find.text('Shark hoodie is yours'), findsNothing);
    expect(server.closet['aura'], 300);
    expect(actionText('180'), findsOneWidget);
  });

  for (final (size, text) in [
    (const Size(320, 568), 1.0),
    (const Size(360, 640), 1.6),
    (const Size(820, 1180), 1.0),
  ]) {
    testWidgets('Fits ${size.width}x${size.height} at text size $text',
        (tester) async {
      await openShop(tester, size: size, text: text);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      await tester
          .ensureVisible(find.byKey(const ValueKey('mochi-shop-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('mochi-shop-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Shark hoodie is yours'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
