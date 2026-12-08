import 'package:setcraft/features/body_scan/views/widgets/body_measurement_dashboard.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/cache/cache_scope.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/core/storage/secure_session_store.dart';
import 'package:setcraft/features/auth/data/auth_repository.dart';
import 'package:setcraft/features/body_scan/views/body_view.dart';
import 'package:setcraft/features/body_scan/views/body_entry_view.dart';
import 'package:setcraft/features/body_scan/views/widgets/body_physique_home.dart';
import 'package:setcraft/core/storage/onboarding_draft.dart';

String _token(String owner) =>
    '${base64Url.encode(utf8.encode('{"alg":"HS256"}'))}.'
    '${base64Url.encode(utf8.encode(jsonEncode({
          'userId': owner
        })))}.synthetic-signature';

class _Adapter implements HttpClientAdapter {
  final paths = <String>[];
  Map<String, dynamic>? registration;
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    paths.add(options.path);
    final Object response;
    if (options.path.endsWith('/login') || options.path.endsWith('/register')) {
      if (options.path.endsWith('/register')) {
        registration = Map<String, dynamic>.from(options.data as Map);
      }
      response = {
        'user': {'id': 'signed-in-owner', 'email': 'synthetic@example.test'},
        'tokens': {
          'accessToken': 'opaque-test-token',
          'refreshToken': 'synthetic-refresh'
        }
      };
    } else if (options.path == '/api/body') {
      response = {
        'profile': {
          'gender': 'MALE',
          'height': 175,
          'weight': 75,
          'focusMuscles': []
        },
        'records': [
          {
            'id': 'saved-body',
            'recordedDate': '2026-10-07',
            'updatedAt': '2026-10-07T10:00:00.000Z',
            'status': 'SAVED',
            'method': 'photo_review',
            'metrics': {
              'weightKg': {'value': 75, 'source': 'profile'}
            },
            'photos': [
              {
                'id': 'private-photo',
                'view': 'front',
                'url': '/api/body/photos/private-photo'
              }
            ],
            'summary': 'Synthetic saved focus.',
            'quality': {'focusStatus': 'ready'},
            'observations': [
              {
                'region': 'chest',
                'kind': 'suggested_focus',
                'basis': 'profile_goal',
                'observation': 'Synthetic goal-based guidance.'
              }
            ]
          }
        ]
      };
    } else if (options.path == '/api/heatmap/training') {
      response = jsonDecode(
          File('test/fixtures/training_map.json').readAsStringSync());
    } else {
      throw StateError('Unexpected test request ${options.path}');
    }
    return ResponseBody.fromString(jsonEncode(response), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async => initializeDateFormatting());
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  test('login persists the authenticated response user ID, not only tokens',
      () async {
    final adapter = _Adapter(),
        original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
    final auth = await AuthRepository().signIn(
        email: 'synthetic@example.test', password: 'synthetic-password');
    expect(auth.user.id, 'signed-in-owner');
    expect(await SecureSessionStore.shared.userId, 'signed-in-owner');
    expect(await CacheScope.userId(), 'signed-in-owner');
  });
  test(
      'registration sends onboarding without a companion and clears draft after success',
      () async {
    final adapter = _Adapter(),
        original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
    final draft = OnboardingDraft(
        workingToward: 'BUILD_MUSCLE',
        name: 'Synthetic member',
        age: 27,
        gender: 'MALE',
        heightCm: 178,
        weightKg: 80,
        experienceLevel: 'BEGINNER',
        daysPerWeek: 'DAYS_3',
        workoutDuration: 'MIN_30',
        trainingLocation: 'HOME',
        equipmentIds: ['dumbbells'],
        activityLevel: 'MODERATE',
        sleepDuration: 'HOURS_7_TO_8',
        eatingStyle: 'VEGETARIAN');
    await draft.save();
    await AuthRepository().registerVerifiedEmail(
        email: 'synthetic@example.test',
        password: 'synthetic-password',
        draft: draft);
    expect(adapter.registration?.containsKey('companion'), isFalse);
    expect((adapter.registration?['onboarding'] as Map)['weight'], 80);
    expect((adapter.registration?['onboarding'] as Map)['equipmentIds'],
        ['dumbbells']);
    expect((await OnboardingDraft.load()).weightKg, isNull);
    expect(await CacheScope.userId(), 'signed-in-owner');
  });
  test(
      'sign-up from the login page creates the account without answers and keeps the draft',
      () async {
    final adapter = _Adapter(),
        original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
    // A setup started earlier on this device, not finished.
    final partial = OnboardingDraft(name: 'Partial member', age: 31);
    await partial.save();
    final auth = await AuthRepository().registerVerifiedEmail(
        email: 'synthetic@example.test',
        password: 'synthetic-password',
        draft: await OnboardingDraft.load(),
        requireProfile: false);
    expect(auth.user.id, 'signed-in-owner');
    expect(adapter.registration?['email'], 'synthetic@example.test');
    expect(adapter.registration?.containsKey('onboarding'), isFalse);
    // Onboarding can continue from the answers already given.
    expect((await OnboardingDraft.load()).name, 'Partial member');
    expect(await SecureSessionStore.shared.userId, 'signed-in-owner');
  });
  test('sign-up at the end of onboarding still asks for missing answers',
      () async {
    final adapter = _Adapter(),
        original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
    await expectLater(
        AuthRepository().registerVerifiedEmail(
            email: 'synthetic@example.test',
            password: 'synthetic-password',
            draft: OnboardingDraft(name: 'Partial member')),
        throwsA(isA<AuthFlowException>()));
    expect(adapter.registration, isNull);
  });
  test(
      'existing token-only sessions recover cache identity without logging in again',
      () async {
    FlutterSecureStorage.setMockInitialValues(
        {'fitai_access_token': _token('existing-owner')});
    expect(await CacheScope.userId(), 'existing-owner');
    expect(await const FlutterSecureStorage().read(key: 'fitai_user_id'),
        'existing-owner');
  });
  test('a new account does not inherit the previous account cache identity',
      () async {
    FlutterSecureStorage.setMockInitialValues({
      'fitai_access_token': _token('new-owner'),
      'fitai_user_id': 'previous-owner'
    });
    expect(await CacheScope.userId(), 'new-owner');
    await SecureSessionStore.shared.clear();
    expect(await CacheScope.userId(), 'anonymous');
  });
  testWidgets(
      'Token-only session loads Body readings and requests a real scale reading',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    FlutterSecureStorage.setMockInitialValues(
        {'fitai_access_token': _token('existing-owner')});
    final adapter = _Adapter(),
        original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
    await tester.pumpWidget(
        MaterialApp(theme: ThemeData.dark(), home: BodyView(onTrain: () {})));
    await tester.pumpAndSettle();
    expect(adapter.paths, contains('/api/body'));
    expect(find.text('Sign in to see your measurements.'), findsNothing);
    final dashboard = tester.widget<BodyMeasurementDashboard>(
        find.byType(BodyMeasurementDashboard));
    expect(dashboard.overview.records.map((record) => record.id),
        contains('saved-body'));
    expect(dashboard.overview.profile?['weight'], 75);
    dashboard.onUpdate();
    await tester.pumpAndSettle();
    expect(find.byType(BodyEntryView), findsOneWidget);
    final weightInput = find.byKey(const ValueKey('body-input-weightKg'));
    expect(tester.widget<TextField>(weightInput).controller!.text, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
