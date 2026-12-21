import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/localization/guide_copy.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/core/storage/secure_session_store.dart';
import 'package:setcraft/features/subscription/subscription_service.dart';
import 'package:setcraft/features/train/repositories/training_repository.dart';
import 'package:setcraft/features/train/views/guides_view.dart';
import 'package:setcraft/features/train/views/saved_routines_view.dart';
import 'package:setcraft/features/train/views/train_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'train_hub_test.dart' show HubAdapter;
import 'training_session_test.dart' as training;

/// Real answers from the server, saved by the read-only guide check.
final _data =
    jsonDecode(File('test/fixtures/workout_guides.json').readAsStringSync())
        as Map<String, dynamic>;

class GuideAdapter extends HubAdapter {
  Map<String, dynamic>? added;
  bool offline = false;
  final calls = <String>[];

  Map<String, dynamic> _day(String date) {
    final day = training.fixture(date)
      ..['session'] = null
      ..['guide'] = null;
    final guide = added;
    if (guide == null) {
      day
        ..['items'] = <dynamic>[]
        ..['planId'] = null;
    } else {
      final first = _data['details'][guide['id']]['days'][0] as Map;
      day
        ..['name'] = first['name']
        ..['guideDay'] = true
        ..['estimatedMinutes'] = first['minutes']
        ..['items'] = [
          for (final item in first['items'] as List)
            {
              ...(item as Map).cast<String, dynamic>(),
              'dayOfWeek': 'MONDAY',
              'status': 'NOT_STARTED',
              'setLogs': <dynamic>[]
            }
        ]
        ..['guide'] = guide;
    }
    return day;
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? stream,
      Future<void>? cancel) async {
    final uri = Uri.parse(options.path);
    ResponseBody json(Object? data) =>
        ResponseBody.fromString(jsonEncode({'data': data}), 200, headers: {
          Headers.contentTypeHeader: ['application/json']
        });
    if (uri.path.contains('/training/guide')) {
      if (offline) {
        throw DioException(
            requestOptions: options, type: DioExceptionType.connectionError);
      }
      calls.add('${options.method} ${uri.path.split('/training').last}');
      if (options.method == 'POST') {
        final id = uri.pathSegments.last;
        final guide = (_data['guides'] as List)
            .firstWhere((row) => row['id'] == id) as Map;
        added = {
          for (final key in ['id', 'level', 'place', 'dayCount'])
            key: guide[key],
          'weekdays': options.data['weekdays']
        };
      }
      if (options.method == 'DELETE') added = null;
      if (options.method != 'GET') {
        return json(_day(uri.queryParameters['date']!));
      }
      return json(uri.path.endsWith('/guides')
          ? _data['guides']
          : _data['details'][uri.pathSegments.last]);
    }
    if (options.method == 'GET' && uri.path.endsWith('/training')) {
      return json(_day(uri.queryParameters['date']!));
    }
    return super.fetch(options, stream, cancel);
  }
}

void main() {
  late GuideAdapter adapter;
  final service = SubscriptionService.shared;
  var owner = 0;
  setUpAll(() async {
    for (final entry in {
      'Inter': 'assets/fonts/Inter.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf',
    }.entries) {
      await (FontLoader(entry.key)..addFont(rootBundle.load(entry.value)))
          .load();
    }
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await SecureSessionStore.shared.saveTokens(
        accessToken: training.token('guide-test-${owner++}'),
        refreshToken: 'test');
    adapter = GuideAdapter()..noPlan = true;
    final client = ApiClient.shared.client,
        original = ApiClient.shared.client.httpClientAdapter;
    client.httpClientAdapter = adapter;
    service.access = SubscriptionAccess({'state': 'available'});
    addTearDown(() {
      client.httpClientAdapter = original;
      service.access = null;
    });
  });

  Future<void> open(WidgetTester tester, Widget page,
      {Size size = const Size(393, 852), String locale = 'en'}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark, fontFamily: 'Inter'),
        locale: Locale(locale),
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => RepaintBoundary(
            key: const ValueKey('guide-preview'), child: child!),
        home: page));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, String name) async {
    await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('guide-preview')))
          .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('build/guides_$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('A free member adds a guide, sees it in Train and removes it',
      (tester) async {
    await open(tester, const TrainView());
    await capture(tester, '1_train_empty');
    expect(find.text('Workout guides'), findsOneWidget);
    // On an empty day the card comes before the exercises, without scrolling.
    final card = find.byKey(const ValueKey('train-guides'));
    expect(card.hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(card).dy,
        lessThan(tester.getTopLeft(find.text('Exercises')).dy));
    // Nothing is sold before a guide is in use.
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsNothing);
    await tap(tester, 'train-guides');
    expect(find.text('3 days a week'), findsOneWidget);
    expect(find.text('5 days a week'), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsOneWidget);
    await capture(tester, '2_list');
    await tap(tester, 'guide-expert');
    expect(find.text('7 days a week'), findsOneWidget);
    await tap(tester, 'guide-beginner');
    await tap(tester, 'guide-card-beginner-gym-3');
    expect(find.text('Full body A'), findsWidgets);
    await capture(tester, '3_week');

    // Moving a day: the button waits for the right number of days.
    await tap(tester, 'guide-day-5');
    expect(find.text('Choose 3 days'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('guide-submit')));
    await tester.pumpAndSettle();
    expect(adapter.added, isNull);
    await tap(tester, 'guide-day-6');
    await tap(tester, 'guide-submit');
    expect(adapter.added?['weekdays'], [1, 3, 6]);
    expect(find.byType(GuidesView), findsNothing);
    expect(find.text('Full body A'), findsOneWidget);
    expect(find.text('Added. It repeats every week.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('train-weekly-plan')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('3 days a week · Repeats every week'), findsOneWidget);
    // Once a guide is in use, today's exercises come first.
    expect(
        tester.getBottomLeft(card).dy,
        lessThan(tester
            .getTopLeft(find.byKey(const ValueKey('train-weekly-plan')))
            .dy));
    expect(
        find.text('Exercises').evaluate().isEmpty ||
            tester.getTopLeft(find.text('Exercises')).dy <
                tester.getTopLeft(card).dy,
        isTrue);
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsOneWidget);
    await capture(tester, '4_train_added');
    await tap(tester, 'guide-try-pro');
    expect(find.text('Let Mochi plan your week'), findsOneWidget);
    await close(tester);
  });

  testWidgets('My workouts shows the guide and removes it', (tester) async {
    adapter.added = {
      'id': 'beginner-gym-3',
      'level': 'BEGINNER',
      'place': 'GYM',
      'dayCount': 3,
      'weekdays': [1, 3, 5]
    };
    final day = await tester.runAsync(
        () => TrainingRepository.shared.load('2026-12-21', refresh: true));
    await open(tester, SavedRoutinesView(initial: day!));
    expect(find.byKey(const ValueKey('my-workouts-guide')), findsOneWidget);
    await capture(tester, '5_my_workouts');
    await tester.tap(find.text('Beginner · Gym'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your training days'), findsNothing);
    await tap(tester, 'guide-submit');
    await capture(tester, '6_remove');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(adapter.added, isNotNull);
    await tap(tester, 'guide-submit');
    await tap(tester, 'guide-confirm');
    expect(adapter.calls, contains('DELETE /guide'));
    expect(find.byKey(const ValueKey('my-workouts-guide')), findsNothing);
    await close(tester);
  });

  testWidgets('Pro members never see the guides or a Pro hint', (tester) async {
    service.access = SubscriptionAccess({
      'state': 'active',
      'paidUntil': '2099-01-01T00:00:00Z',
      'serverTime': '2026-12-21T00:00:00Z'
    });
    await open(tester, const TrainView());
    expect(find.byKey(const ValueKey('train-guides')), findsNothing);
    await open(tester, const GuidesView());
    expect(find.text('3 days a week'), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsNothing);
    await close(tester);
  });

  testWidgets('Guides explain a lost connection and load on retry',
      (tester) async {
    adapter.offline = true;
    await open(tester, const GuidesView());
    expect(find.text('Retry'), findsOneWidget);
    adapter.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('3 days a week'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Guides fit a small phone in German', (tester) async {
    adapter.added = {
      'id': 'beginner-mixed-3',
      'level': 'BEGINNER',
      'place': 'MIXED',
      'dayCount': 3,
      'weekdays': [1, 3, 5]
    };
    const small = Size(375, 667);
    await open(tester, const TrainView(), size: small, locale: 'de');
    expect(find.text('Ganzkörper A'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('train-weekly-plan')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await capture(tester, '7_train_de');
    await close(tester);
    adapter.added = null;
    await open(tester, const GuidesView(), size: small, locale: 'de');
    await tap(tester, 'guide-mixed');
    await capture(tester, '8_list_de');
    await tap(tester, 'guide-card-beginner-mixed-3');
    await capture(tester, '9_week_de');
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  test('Every guide phrase has all eight translations', () {
    for (final entry in guideCopy.entries) {
      expect(entry.value.length, guideCopyLocales.length, reason: entry.key);
      final slots = RegExp(r'\{\w+\}').allMatches(entry.key).length;
      for (final value in entry.value) {
        expect(value.trim(), isNotEmpty);
        expect(RegExp(r'\{\w+\}').allMatches(value).length, slots,
            reason: value);
      }
    }
  });
}
