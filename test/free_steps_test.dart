import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/localization/creator_code_copy.dart';
import 'package:setcraft/features/notifications/services/notification_service.dart';
import 'package:setcraft/features/profile/views/profile_view.dart';
import 'package:setcraft/features/subscription/creator_code_form.dart';
import 'package:setcraft/features/subscription/free_steps.dart';
import 'package:setcraft/features/subscription/pro_access.dart';
import 'package:setcraft/features/subscription/subscription_gate.dart';
import 'package:setcraft/features/subscription/subscription_service.dart';
import 'package:setcraft/features/subscription/subscription_view.dart';
import 'pro_access_test.dart' show DollarMembership, phones;

/// Knows ALEX20 (also in the App Store), OLD10 (switched off later) and nothing else.
class CodeMembership extends DollarMembership {
  CodeMembership({super.state, super.iPhone, CreatorCode? code}) {
    creatorCode = code ?? const CreatorCode();
  }
  final saved = <String>[];
  int redeemed = 0;
  bool offline = false;

  @override
  Future<void> saveCreatorCode(String code) async {
    final request = RequestOptions(path: '/');
    if (offline) {
      throw DioException.connectionError(
          requestOptions: request, reason: 'offline');
    }
    if (code != 'ALEX20') {
      throw DioException(
          requestOptions: request,
          response: Response(
              requestOptions: request,
              statusCode: 404,
              data: {'error': 'We can’t find that code. Check the spelling.'}));
    }
    saved.add(code);
    creatorCode = CreatorCode(code: code, usable: true, inAppStore: true);
    notifyListeners();
  }

  @override
  Future<void> removeCreatorCode() async {
    creatorCode = const CreatorCode();
    notifyListeners();
  }

  @override
  bool get canRedeemCode => ios;
  @override
  Future<void> redeemSavedCode() async => redeemed++;
  int appleSheets = 0;
  @override
  Future<void> redeemCode() async => appleSheets++;
}

const ready = CreatorCode(code: 'ALEX20', usable: true, inAppStore: true);

void main() {
  const capture = ValueKey('capture');
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Nunito': 'assets/fonts/Nunito.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
      'packages/cupertino_icons/CupertinoIcons':
          'packages/cupertino_icons/assets/CupertinoIcons.ttf'
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  setUp(() {
    FreeChoice.last = false;
    FreeSteps.step = 1;
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues(
        {'fitai_access_token': 'test-session', 'fitai_user_id': 'member'});
  });

  Widget app(Widget home,
          {String language = 'en',
          double scale = 1,
          EdgeInsets padding = EdgeInsets.zero}) =>
      MaterialApp(
          locale: Locale(language),
          supportedLocales: [
            const Locale('en'),
            for (final code in creatorCodeCopyLocales) Locale(code)
          ],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark(),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  padding: padding,
                  viewPadding: padding,
                  disableAnimations: true,
                  textScaler: TextScaler.linear(scale)),
              child: RepaintBoundary(key: capture, child: child!)),
          home: home);

  void phone(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> save(WidgetTester tester, String name) =>
      tester.runAsync(() async {
        for (final image in tester.widgetList<Image>(find.byType(Image))) {
          await precacheImage(
              image.image, tester.element(find.byType(MaterialApp)));
        }
        final boundary =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(capture));
        final image = await boundary.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });

  Widget gate(SubscriptionService service,
          {Future<void> Function()? reminders}) =>
      SubscriptionGate(
          service: service,
          enableReminders: reminders ?? () async {},
          child: const Text('DASHBOARD'));
  final field = find.byKey(const ValueKey('creator-code-field'));

  Future<void> toCode(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue free'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }

  test('Copy covers every language, keeps placeholders, promises no discount',
      () {
    final mark = RegExp(r'\{[^}]+\}');
    Set<String> marks(String text) =>
        mark.allMatches(text).map((m) => m[0]!).toSet();
    final promise = RegExp(
        r'%|\d|discount|rabatt|remise|réduction|rabat|korting|descuento|sconto|\boff\b',
        caseSensitive: false);
    for (final row in creatorCodeCopy.entries) {
      expect(row.value.length, creatorCodeCopyLocales.length, reason: row.key);
      for (final text in [row.key, ...row.value]) {
        expect(text.trim(), isNotEmpty);
        expect(marks(text), marks(row.key), reason: text);
        expect(promise.hasMatch(text), isFalse, reason: text);
      }
    }
  });

  test('Apple page link and server answers are read safely', () {
    expect('${SubscriptionService.savedCodeUrl('ALEX20')}',
        'https://apps.apple.com/redeem?ctx=offercodes&id=6831456886&code=ALEX20');
    expect(
        SubscriptionService.savedCodeUrl('A&B').query, contains('code=A%26B'));
    expect(CreatorCode.from(null), isNull);
    final code = CreatorCode.from(
        {'code': 'ALEX20', 'usable': true, 'canChange': true})!;
    expect((code.code, code.usable, code.inAppStore, code.canChange),
        ('ALEX20', true, false, true));
    expect(SubscriptionService.creatorCodeError(StateError('x')),
        'Could not save your code. Check your connection and try again.');
  });

  testWidgets('Continue free asks two things once, then opens the app',
      (tester) async {
    phone(tester, const Size(393, 852));
    final service = CodeMembership();
    var asked = 0;
    Widget screen() => app(gate(service, reminders: () async => asked++));
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue free'));
    await tester.pumpAndSettle();
    expect(find.text('Get a reminder on training days'), findsOneWidget);
    expect(asked, 0, reason: 'The phone asks only after Continue');
    // Apple rule 5.1.1: no way around the phone's own question here.
    expect(find.byType(TextButton), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.text('Have a creator code?'), findsOneWidget);

    // Closing the app here continues at the same question.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('Have a creator code?'), findsOneWidget);
    await tester.tap(find.text('I don’t have one'));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    expect(service.saved, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    expect(asked, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A wrong code explains itself; a right one is saved',
      (tester) async {
    phone(tester, const Size(393, 852));
    final service = CodeMembership();
    await tester.pumpWidget(app(gate(service)));
    await toCode(tester);
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(field, findsOneWidget, reason: 'Nothing typed yet');
    await tester.enterText(field, 'nope');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(find.text('We can’t find that code. Check the spelling.'),
        findsOneWidget);
    expect(find.text('I don’t have one'), findsOneWidget);
    service.offline = true;
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Could not save your code. Check your connection and try again.'),
        findsOneWidget);
    service.offline = false;
    await tester.enterText(field, ' alex 20');
    await tester.pumpAndSettle();
    expect(find.text('ALEX20'), findsOneWidget);
    expect(find.textContaining('Could not save'), findsNothing);
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(service.saved, ['ALEX20']);
    expect(find.text('Your code is saved'), findsOneWidget);
    await save(tester, 'code_saved');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (name, failure, shown) in [
    ('refused', StateError(NotificationService.permissionDenied), false),
    ('failed', StateError('Push delivery is not ready on the server.'), true)
  ]) {
    testWidgets('Reminders $name: the member still goes on', (tester) async {
      phone(tester, const Size(393, 852));
      await tester.pumpWidget(app(Scaffold(
          body: gate(CodeMembership(), reminders: () async => throw failure))));
      await toCode(tester);
      expect(find.text('Have a creator code?'), findsOneWidget);
      expect(find.textContaining('Could not turn on reminders'),
          shown ? findsOneWidget : findsNothing);
      expect(find.textContaining('Push delivery'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('A stuck network does not hold the member', (tester) async {
    phone(tester, const Size(393, 852));
    await tester.pumpWidget(
        app(gate(CodeMembership(), reminders: () => Completer<void>().future)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue free'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Have a creator code?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Members and saved or unknown codes skip the questions',
      (tester) async {
    phone(tester, const Size(393, 852));
    await tester.pumpWidget(app(gate(CodeMembership(state: 'active'))));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    for (final code in [ready, const CreatorCode(canChange: false), null]) {
      await tester.pumpWidget(const SizedBox());
      SharedPreferences.setMockInitialValues({});
      final service = CodeMembership()..creatorCode = code;
      await tester.pumpWidget(app(gate(service)));
      await toCode(tester);
      expect(find.text('DASHBOARD'), findsOneWidget);
    }
    // Buying Pro in the middle opens the app at once.
    await tester.pumpWidget(const SizedBox());
    SharedPreferences.setMockInitialValues({});
    final service = CodeMembership();
    await tester.pumpWidget(app(gate(service)));
    await toCode(tester);
    service.verified('active');
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Settings: add, change and remove the code', (tester) async {
    phone(tester, const Size(393, 852));
    final service = CodeMembership();
    await tester.pumpWidget(app(CreatorCodeView(service: service)));
    await tester.pumpAndSettle();
    expect(find.text('Remove code'), findsNothing);
    await tester.enterText(field, 'alex20');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(service.creatorCode!.code, 'ALEX20');
    expect(find.text('ALEX20 is ready when you go Pro.'), findsOneWidget);
    await save(tester, 'code_settings_page');
    await tester.enterText(field, 'WRONG');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    expect(service.creatorCode!.code, 'ALEX20', reason: 'The old code stays');
    await tester.tap(find.text('Remove code'));
    await tester.pumpAndSettle();
    expect(service.creatorCode!.code, isNull);
    expect(find.text('WRONG'), findsNothing);
    service.creatorCode = const CreatorCode(code: 'OLD10');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(CreatorCodeView(service: service)));
    await tester.pumpAndSettle();
    expect(find.textContaining('can’t be used right now'), findsOneWidget);
  });

  testWidgets('Settings row shows the code, and closes after subscribing',
      (tester) async {
    phone(tester, const Size(393, 1040));
    final row = find.byKey(const ValueKey('profile-creator-code'));
    final service = CodeMembership();
    await tester.pumpWidget(app(ProfileView(subscriptionService: service)));
    await tester.pumpAndSettle();
    expect(
        find.descendant(of: row, matching: find.text('Add')), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorCodeView), findsOneWidget);
    await tester.enterText(field, 'ALEX20');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save code'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: row, matching: find.text('ALEX20')),
        findsOneWidget);
    await tester.ensureVisible(row);
    await save(tester, 'code_settings');
    service.creatorCode =
        const CreatorCode(code: 'ALEX20', usable: true, canChange: false);
    service.verified('active');
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(CreatorCodeView), findsNothing);
    service.creatorCode = const CreatorCode(canChange: false);
    service.verified('active');
    await tester.pumpAndSettle();
    expect(row, findsNothing);
  });

  testWidgets('Paywall: a line only with a usable saved code, no promise',
      (tester) async {
    phone(tester, const Size(393, 852));
    final line = find.byKey(const ValueKey('membership-saved-code'));
    final use = find.byKey(const ValueKey('membership-use-code'));
    final other = find.byKey(const ValueKey('membership-redeem-code'));
    for (final (code, iPhone, state, shown, link) in [
      (const CreatorCode(), true, 'available', false, false),
      (const CreatorCode(code: 'OLD10'), true, 'available', false, false),
      (ready, true, 'available', true, true),
      (ready, false, 'available', true, false),
      (
        const CreatorCode(code: 'ALEX20', usable: true),
        true,
        'available',
        true,
        false
      ),
      (ready, true, 'active', false, false),
    ]) {
      final service = CodeMembership(state: state, iPhone: iPhone, code: code);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
          app(SubscriptionView(service: service, onContinueFree: () {})));
      await tester.pumpAndSettle();
      expect(line, shown && !link ? findsOneWidget : findsNothing);
      expect(use, link ? findsOneWidget : findsNothing);
      expect(
          other,
          iPhone && !link && state == 'available'
              ? findsOneWidget
              : findsNothing);
      final words = [
        for (final text in tester.widgetList<Text>(find.byType(Text)))
          text.data ?? ''
      ].join('\n');
      for (final button in [use, other]) {
        if (button.evaluate().isEmpty) continue;
        expect(button.hitTestable(), findsOneWidget);
        expect(tester.getSize(button), const Size(353, 46));
      }
      expect(words, isNot(contains('20%')));
      expect(words.toLowerCase(), isNot(contains('discount')));
      if (other.evaluate().isNotEmpty) {
        await tester.tap(other);
        await tester.pumpAndSettle();
        expect(service.appleSheets, 1);
        expect(service.purchases, 0);
      }
      if (link) {
        await tester.tap(use);
        await tester.pumpAndSettle();
        expect(service.redeemed, 1);
        expect(service.purchases, 0);
      }
    }
  });

  for (final MapEntry(key: device, value: (size, padding)) in phones.entries) {
    for (final language in ['en', ...creatorCodeCopyLocales]) {
      testWidgets('Screens fit $device in $language', (tester) async {
        phone(tester, size);
        final shot = language == 'en' || language == 'de';
        for (final (step, scale) in [(1, 1.0), (2, 1.0), (1, 1.5), (2, 1.5)]) {
          await tester.pumpWidget(const SizedBox());
          FreeSteps.step = step;
          await tester.pumpWidget(app(
              FreeStepsGate(
                  service: CodeMembership(), child: const Text('DASHBOARD')),
              language: language,
              scale: scale,
              padding: padding));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(OutlinedButton).evaluate().length < 2, isTrue);
          if (step == 2) {
            expect(
                find.byKey(const ValueKey('creator-code-skip')).hitTestable(),
                findsOneWidget);
          }
          if (shot && scale == 1)
            await save(tester, 'code_${device}_${language}_step$step');
        }
        Rect? plans;
        for (final (code, feature) in [
          (const CreatorCode(), null),
          (ready, null),
          (ready, ProFeature.plan)
        ]) {
          await tester.pumpWidget(const SizedBox());
          final service = CodeMembership(code: code);
          await tester.pumpWidget(app(
              feature == null
                  ? SubscriptionView(service: service, onContinueFree: () {})
                  : Material(
                      color: const Color(0xFF111113),
                      child:
                          SubscriptionView(service: service, feature: feature)),
              language: language,
              padding: padding));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (feature == null) {
            expect(
                find
                    .byKey(const ValueKey('membership-continue-free'))
                    .hitTestable(),
                findsOneWidget);
            final area =
                tester.getRect(find.byKey(const ValueKey('membership-scroll')));
            // The big code button is fully on screen without scrolling.
            final button = tester.getRect(find.byKey(ValueKey(code == ready
                ? 'membership-use-code'
                : 'membership-redeem-code')));
            expect(button.height, 46);
            expect(button.bottom, lessThanOrEqualTo(area.bottom),
                reason: '$device $language');
            if (code == ready) {
              expect(
                  find
                      .byKey(const ValueKey('membership-use-code'))
                      .hitTestable(),
                  findsOneWidget);
              expect(area.height, greaterThanOrEqualTo(plans!.height),
                  reason: 'A saved code must not cover the plans');
            }
            plans = area;
            if (shot)
              await save(tester,
                  'code_${device}_${language}_paywall${code == ready ? '' : '_nocode'}');
          }
        }
      });
    }
  }
}
