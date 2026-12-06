import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/navigation/profile_setup_gate.dart';
import 'package:setcraft/core/network/api_client.dart';
import 'package:setcraft/core/storage/onboarding_draft.dart';
import 'package:setcraft/core/storage/secure_session_store.dart';
import 'package:setcraft/features/auth/data/auth_repository.dart';
import 'package:setcraft/features/auth/views/auth_view.dart';

class _ProfileAdapter implements HttpClientAdapter {
  bool exists = false, failSave = false;
  int? getStatus;
  Map<String, dynamic>? saved;
  final methods = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    expect(options.path, '/api/onboarding');
    methods.add(options.method);
    final status = options.method == 'GET'
        ? (getStatus ?? (exists ? 200 : 404))
        : failSave
            ? 503
            : 201;
    if (options.method == 'POST' && !failSave) {
      saved = Map<String, dynamic>.from(options.data as Map);
      exists = true;
    }
    return ResponseBody.fromString(
        jsonEncode(status >= 400
            ? {'message': 'Profile request unavailable'}
            : {'success': true, 'data': {}}),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

/// Every request is a 401; the refresh call is rejected (401) or offline (0).
class _SessionAdapter implements HttpClientAdapter {
  int refreshStatus = 401;
  final paths = <String>[];
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    paths.add(options.path);
    final refresh = options.path == '/api/auth/refresh';
    if (refresh && refreshStatus == 0) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'offline');
    }
    return ResponseBody.fromString(
        jsonEncode({
          'error': refresh
              ? 'Invalid or expired session'
              : 'Invalid or expired token'
        }),
        refresh ? refreshStatus : 401,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

OnboardingDraft _draft({int age = 27}) => OnboardingDraft(
    name: 'Test member',
    age: age,
    gender: 'FEMALE',
    heightCm: 165,
    weightKg: 65,
    workingToward: 'BUILD_MUSCLE',
    experienceLevel: 'BEGINNER',
    daysPerWeek: 'DAYS_3',
    workoutDuration: 'MIN_30',
    trainingLocation: 'HOME',
    equipmentIds: ['dumbbells'],
    activityLevel: 'MODERATE',
    sleepDuration: 'HOURS_7_TO_8',
    eatingStyle: 'VEGETARIAN');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _ProfileAdapter adapter;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues(
        {'fitai_access_token': 'test-token', 'fitai_user_id': 'test-member'});
    SharedPreferences.setMockInitialValues({});
    await OnboardingDraft.clear();
    adapter = _ProfileAdapter();
    final original = ApiClient.shared.client.httpClientAdapter;
    ApiClient.shared.client.httpClientAdapter = adapter;
    addTearDown(() => ApiClient.shared.client.httpClientAdapter = original);
  });

  test('reset account saves confirmed setup, including actual age', () async {
    final draft = _draft();
    await draft.save();
    await AuthRepository().completeMissingProfile(draft);
    expect(adapter.methods, ['GET', 'POST']);
    expect(adapter.saved?['age'], 27);
    expect(adapter.saved?['gender'], 'FEMALE');
    expect((await OnboardingDraft.load()).age, isNull);
  });
  test('Training setup saves without fabricated body measurements', () async {
    final draft = _draft()
      ..heightCm = null
      ..weightKg = null
      ..targetWeightKg = null;
    await AuthRepository().completeMissingProfile(draft);
    expect(adapter.saved?['age'], 27);
    for (final field in ['height', 'weight', 'targetWeight']) {
      expect(adapter.saved!.containsKey(field), false);
    }
  });
  test('existing profile is never overwritten by a device draft', () async {
    adapter.exists = true;
    await AuthRepository().completeMissingProfile(_draft());
    expect(adapter.methods, ['GET']);
    expect(adapter.saved, isNull);
  });
  test('minor age is preserved instead of silently promoted to adult',
      () async {
    await AuthRepository().completeMissingProfile(_draft(age: 17));
    expect(adapter.saved?['age'], 17);
  });
  test('failed save retains the draft for retry', () async {
    adapter.failSave = true;
    final draft = _draft();
    await draft.save();
    await expectLater(AuthRepository().completeMissingProfile(draft),
        throwsA(isA<DioException>()));
    expect((await OnboardingDraft.load()).age, 27);
  });
  test('server failure does not masquerade as missing profile', () async {
    adapter.getStatus = 500;
    await expectLater(AuthRepository().completeMissingProfile(_draft()),
        throwsA(isA<DioException>()));
    expect(adapter.methods, ['GET']);
  });
  testWidgets('missing profile opens setup before personalized app',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: ProfileSetupGate(
            setup: Text('Complete setup'), child: Text('Personalized app'))));
    await tester.pumpAndSettle();
    expect(find.text('Complete setup'), findsOneWidget);
    expect(find.text('Personalized app'), findsNothing);
  });
  testWidgets('saved profile opens app without repeated onboarding',
      (tester) async {
    adapter.exists = true;
    await tester.pumpWidget(const MaterialApp(
        home: ProfileSetupGate(
            setup: Text('Complete setup'), child: Text('Personalized app'))));
    await tester.pumpAndSettle();
    expect(find.text('Personalized app'), findsOneWidget);
    expect(find.text('Complete setup'), findsNothing);
  });
  testWidgets('network failure offers retry without bypassing profile check',
      (tester) async {
    adapter.getStatus = 500;
    await tester.pumpWidget(const MaterialApp(
        home: ProfileSetupGate(
            setup: Text('Complete setup'), child: Text('Personalized app'))));
    await tester.pumpAndSettle();
    expect(find.text('Personalized app'), findsNothing);
    expect(find.text('Complete setup'), findsNothing);
    adapter.getStatus = null;
    adapter.exists = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Personalized app'), findsOneWidget);
  });
  Future<_SessionAdapter> expiredSession(int refreshStatus) async {
    FlutterSecureStorage.setMockInitialValues({
      'fitai_access_token': 'test-token',
      'fitai_refresh_token': 'test-refresh',
      'fitai_user_id': 'test-member'
    });
    final session = _SessionAdapter()..refreshStatus = refreshStatus;
    ApiClient.shared.client.httpClientAdapter = session;
    return session;
  }

  testWidgets('a rejected refresh token shows Log in, which opens login',
      (tester) async {
    final session = await expiredSession(401);
    var signedOut = 0;
    await tester.pumpWidget(MaterialApp(
        home: ProfileSetupGate(
            // The full sign-out also clears local databases (native plugins).
            signOut: () async {
              signedOut++;
              await SecureSessionStore.shared.clear();
            },
            setup: const Text('Complete setup'),
            child: const Text('Personalized app'))));
    await tester.pumpAndSettle();
    expect(session.paths, contains('/api/auth/refresh'));
    expect(find.text('Please log in again'), findsOneWidget);
    expect(find.textContaining('expired token'), findsNothing);
    expect(find.text('Personalized app'), findsNothing);
    await tester.tap(find.text('Log in'));
    // Sign-out touches device storage: let real I/O finish. The login screen
    // animates continuously, so pump frames rather than settle.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    // Lands on the login form (not sign-up) with the dead session cleared.
    expect(find.byType(AuthView), findsOneWidget);
    expect(tester.widget<AuthView>(find.byType(AuthView)).initialSignIn, true);
    expect(find.byKey(const ValueKey('profile-problem')), findsNothing);
    expect(signedOut, 1);
    expect(await SecureSessionStore.shared.accessToken, isNull);
    expect(await SecureSessionStore.shared.refreshToken, isNull);
  });
  testWidgets('an offline refresh is not treated as a signed-out session',
      (tester) async {
    await expiredSession(0);
    await tester.pumpWidget(const MaterialApp(
        home: ProfileSetupGate(
            setup: Text('Complete setup'), child: Text('Personalized app'))));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your profile'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Please log in again'), findsNothing);
    expect(find.textContaining('expired token'), findsNothing);
    // A way to the login form even while offline.
    expect(find.text('Log in'), findsOneWidget);
  });
}
