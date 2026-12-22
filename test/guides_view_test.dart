import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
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
import 'package:setcraft/features/train/models/guide_exercise_names.dart';
import 'package:setcraft/features/train/models/workout_guide.dart';
import 'package:setcraft/features/train/repositories/training_repository.dart';
import 'package:setcraft/features/train/views/guides_view.dart';
import 'package:setcraft/features/train/views/saved_routines_view.dart';
import 'package:setcraft/features/train/views/train_view.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'exercise_thumbnail_test.dart' show LocalPosterCache;
import 'train_hub_test.dart' show HubAdapter;
import 'training_session_test.dart' as training;

/// Real answers from the server, saved by the read-only guide check.
final _data =
    jsonDecode(File('test/fixtures/workout_guides.json').readAsStringSync())
        as Map<String, dynamic>;

/// Every poster is a local file. Point GUIDE_POSTERS at a folder of real ones,
/// named as in their addresses, to see the captured screens as members do.
Map<String, String> _posters(String blank) {
  final folder = Platform.environment['GUIDE_POSTERS'];
  return {
    for (final guide in (_data['details'] as Map).values)
      for (final day in guide['days'] as List)
        for (final item in day['items'] as List)
          if (item['workout']['thumbnailUrl'] case final String url)
            url: folder == null ? blank : '$folder/${url.split('/').last}'
  };
}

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
    // One white pixel.
    final blank = File('build/test-guide-poster.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII='));
    CachedNetworkImageProvider.defaultCacheManager =
        LocalPosterCache(_posters(blank.absolute.path));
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
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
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
    // Reading and decoding pictures takes real time.
    bool loading() => tester
        .widgetList<RawImage>(find.byType(RawImage))
        .any((picture) => picture.image == null);
    for (var i = 0; i < 40 && (i < 2 || loading()); i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
    }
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
    expect(find.text('Guided workouts'), findsOneWidget);
    // On an empty day the card comes before the exercises, without scrolling.
    final card = find.byKey(const ValueKey('train-guides'));
    expect(card.hitTestable(), findsOneWidget);
    expect(tester.getTopLeft(card).dy,
        lessThan(tester.getTopLeft(find.text('Exercises')).dy));
    // Nothing is sold before a guide is in use.
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsNothing);
    await tap(tester, 'guides-see-all');
    expect(find.text('3 days a week · 39–49 min'), findsOneWidget);
    expect(find.text('Chest, back, legs and shoulders'), findsOneWidget);
    expect(find.byKey(const ValueKey('guide-pro-hint')), findsOneWidget);
    await capture(tester, '2_list');
    await tap(tester, 'guide-intermediate');
    await capture(tester, '2b_list_intermediate');
    await tap(tester, 'guide-expert');
    expect(
        find.byKey(const ValueKey('guide-card-expert-gym-7')), findsOneWidget);
    await tap(tester, 'guide-beginner');
    await tap(tester, 'guide-card-beginner-gym-3');
    // The first day is open, under everyday names.
    expect(find.text('Machine chest press'), findsOneWidget);
    expect(find.text('Dumbbell curl'), findsOneWidget);
    await capture(tester, '3_week');
    await tap(tester, 'guide-section-2');
    expect(find.text('Leg press'), findsOneWidget);
    expect(find.text('Machine chest press'), findsNothing);

    // Moving a day: the button waits for the right number of days.
    await tap(tester, 'guide-submit');
    expect(find.text('Pick your 3 days'), findsOneWidget);
    await capture(tester, '3b_days');
    await tap(tester, 'guide-day-5');
    expect(find.text('Choose 3 days'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('guide-start')));
    await tester.pumpAndSettle();
    expect(adapter.added, isNull);
    await tap(tester, 'guide-day-6');
    expect(find.text('Saturday'), findsOneWidget);
    await tap(tester, 'guide-start');
    expect(adapter.added?['weekdays'], [1, 3, 6]);
    expect(find.byType(GuidesView), findsNothing);
    expect(find.text('Chest and biceps'), findsOneWidget);
    expect(find.text('Added. It repeats every week.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
        find.byKey(const ValueKey('train-weekly-plan')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('Beginner · Gym · 3 days a week'), findsOneWidget);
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
    // Mochi keeps moving on the Pro sheet, so it never settles.
    await tester.ensureVisible(find.byKey(const ValueKey('guide-try-pro')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('guide-try-pro')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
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
    await tap(tester, 'my-workouts-guide');
    expect(find.text('Add to my plan'), findsNothing);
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
    expect(find.text('Chest, back and legs'), findsOneWidget);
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
    expect(find.text('Chest, back and legs'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Train opens a guide straight from its card', (tester) async {
    await open(tester, const TrainView());
    await tap(tester, 'guide-shelf-beginner-gym-3');
    expect(find.byType(GuideDetailView), findsOneWidget);
    expect(find.text('Machine chest press'), findsOneWidget);
    // Choosing no days changes nothing.
    await tap(tester, 'guide-submit');
    await tester.tapAt(const Offset(200, 40));
    await tester.pumpAndSettle();
    expect(find.text('Pick your 3 days'), findsNothing);
    expect(adapter.added, isNull);
    await close(tester);
  });

  testWidgets('Without pictures Train keeps a plain way into the guides',
      (tester) async {
    adapter.offline = true;
    await open(tester, const TrainView());
    expect(find.text('Ready-made weeks for gym and home'), findsOneWidget);
    await tap(tester, 'train-guides');
    expect(find.byType(GuidesView), findsOneWidget);
    adapter.offline = false;
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guides-see-all')), findsOneWidget);
    await close(tester);
  });

  testWidgets('A five-day week scrolls its days and shows them all',
      (tester) async {
    await open(tester, const GuidesView());
    await tap(tester, 'guide-card-beginner-gym-5');
    for (var day = 0; day < 5; day++) {
      await tap(tester, 'guide-section-$day');
    }
    expect(find.text('Machine kickback'), findsOneWidget);
    await capture(tester, '11_five_days');
    await tap(tester, 'guide-submit');
    expect(find.text('You rest on the other days.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  test('Every guide has a cover and everyday names', () {
    for (final json in (_data['details'] as Map).values) {
      final guide = WorkoutGuide(Map<String, dynamic>.from(json as Map));
      expect(guide.cover, hasLength(3), reason: guide.id);
      for (final day in guide.days) {
        for (final item in day.items) {
          expect(guideExerciseNames, contains(item.exercise.canonicalName));
        }
      }
    }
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
    expect(find.text('Brust und Bizeps'), findsOneWidget);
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
    await tap(tester, 'guide-submit');
    await capture(tester, '10_days_de');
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
