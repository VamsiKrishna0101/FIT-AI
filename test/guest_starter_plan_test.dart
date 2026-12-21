import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/storage/onboarding_draft.dart';
import 'package:setcraft/features/auth/views/auth_view.dart';
import 'package:setcraft/features/onboarding/views/guest_starter_plan_view.dart';
import 'package:setcraft/features/onboarding/viewmodels/onboarding_controller.dart';

Map<String, dynamic> starter() {
  final exercise = {'exerciseId': 'press', 'name': 'Dumbbell floor press', 'sets': 2, 'repsMin': 8, 'repsMax': 8, 'restSeconds': 90};
  return {'token': 'encrypted-preview', 'preview': {
    'source': 'rules',
    'workouts': [for (var i = 0; i < 7; i++) {
      'date': '2026-12-${21 + i}', 'name': i.isEven ? 'Full body' : 'Rest day',
      'restDay': i.isOdd, 'estimatedMinutes': i.isEven ? 30 : 0,
      'exercises': i.isEven ? [exercise] : [],
    }],
    'firstWorkout': {'name': 'Full body', 'exercises': [exercise]},
  }};
}

void main() {
  setUpAll(() async {
    for (final font in {'Inter': 'assets/fonts/Inter.ttf', 'MaterialIcons': 'fonts/MaterialIcons-Regular.otf'}.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Future<OnboardingController> controller() async {
    final value = OnboardingController(load: () async => OnboardingDraft(name: 'Elena', workingToward: 'BUILD_MUSCLE'), save: (_) async {});
    await value.initialize();
    return value;
  }

  Widget app(Widget child, {double scale = 1}) => MaterialApp(
    theme: ThemeData.dark(),
    builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true, textScaler: TextScaler.linear(scale)), child: child!),
    home: RepaintBoundary(key: const ValueKey('guest-preview'), child: child),
  );

  testWidgets('Plan appears before signup and signup receives the exact preview token', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final draft = await controller();
    await tester.pumpWidget(app(GuestStarterPlanView(controller: draft, preview: (_) async => starter())));
    await tester.pumpAndSettle();
    expect(find.text('Your plan is ready'), findsOneWidget);
    expect(find.byType(AuthView), findsNothing);
    expect(find.text('Dumbbell floor press'), findsOneWidget);
    expect(find.text('Rest: 90 sec'), findsOneWidget);
    await tester.runAsync(() async {
      final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('guest-preview'))).toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/previews').createSync(recursive: true);
      File('build/previews/onboarding-starter-rules.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await tester.tap(find.text('Save my starter plan'));
    await tester.pumpAndSettle();
    expect(find.byType(AuthView), findsOneWidget);
    expect(tester.widget<AuthView>(find.byType(AuthView)).controller, same(draft));
    expect(draft.draft.starterPlanToken, 'encrypted-preview');
    await tester.pumpWidget(const SizedBox());
    draft.dispose();
  });

  testWidgets('Failed preview retries and the action fits a narrow phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final draft = await controller();
    var attempts = 0;
    await tester.pumpWidget(app(GuestStarterPlanView(controller: draft, preview: (_) async {
      if (attempts++ == 0) throw StateError('offline');
      return starter();
    }), scale: 1.6));
    await tester.pumpAndSettle();
    expect(find.text('Save my starter plan'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(find.text('Preparing your plan…'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Save my starter plan').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    draft.dispose();
  });

  test('Changing answers invalidates the previous preview', () async {
    final draft = await controller();
    draft.draft.starterPlanToken = 'old-preview';
    draft.draft.daysPerWeek = 'DAYS_4';
    draft.checkpoint();
    expect(draft.draft.starterPlanToken, isNull);
    await draft.flush();
    draft.dispose();
  });
}
