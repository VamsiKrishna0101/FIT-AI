import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:setcraft/core/localization/pro_copy.dart';
import 'package:setcraft/features/onboarding/data/starter_plan_repository.dart';
import 'package:setcraft/features/onboarding/views/starter_plan_view.dart';
import 'package:setcraft/features/subscription/pro_access.dart';
import 'package:setcraft/features/subscription/subscription_gate.dart';
import 'package:setcraft/features/subscription/subscription_service.dart';
import 'package:setcraft/features/subscription/subscription_view.dart';
import 'package:setcraft/features/today/components/today_dashboard.dart';
import 'package:setcraft/models/home_models.dart';
import 'subscription_test.dart' show PreviewMembership;

class DollarMembership extends PreviewMembership {
  DollarMembership({super.state, super.iPhone = true}) {
    for (final (interval, price, amount) in [
      ('annual', r'$69.99', 69.99),
      ('monthly', r'$9.99', 9.99)
    ]) {
      offers[interval] = MembershipOffer(
          product: ProductDetails(
              id: '$interval-product',
              title: interval,
              description: 'Test store fixture',
              price: price,
              rawPrice: amount,
              currencyCode: 'USD'),
          price: price,
          amount: amount,
          trialDays: 14);
    }
  }
  @override
  Future<void> purchase(String interval) async {
    await super.purchase(interval);
    verified('trial');
  }
}

/// iPhone 15 and iPhone SE, with their real safe areas.
const phones = {
  'iphone15': (Size(393, 852), EdgeInsets.only(top: 59, bottom: 34)),
  'iphoneSE': (Size(375, 667), EdgeInsets.only(top: 20)),
};

void main() {
  const capture = ValueKey('capture');
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf'
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  setUp(() {
    FreeChoice.last = false;
    SharedPreferences.setMockInitialValues(
        {'setcraft_free_steps_v1_member': 3});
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
            for (final code in proCopyLocales) Locale(code)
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

  Future<void> save(WidgetTester tester, String name) =>
      tester.runAsync(() async {
        final image = await tester
            .renderObject<RenderRepaintBoundary>(find.byKey(capture))
            .toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });

  void phone(WidgetTester tester, [Size size = const Size(393, 852)]) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget opener(SubscriptionService service, ProFeature feature,
          [ValueChanged<bool>? done]) =>
      Builder(
          builder: (context) => Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                  child: TextButton(
                      onPressed: () async {
                        final allowed =
                            await ensurePro(context, feature, service: service);
                        done?.call(allowed);
                      },
                      child: const Text('OPEN')))));

  test('Pro copy covers every language and keeps its placeholders', () {
    final mark = RegExp(r'\{[^}]+\}');
    Set<String> marks(String text) =>
        mark.allMatches(text).map((m) => m[0]!).toSet();
    for (final row in proCopy.entries) {
      expect(row.value.length, proCopyLocales.length, reason: row.key);
      for (final text in row.value) {
        expect(text.trim(), isNotEmpty, reason: row.key);
        expect(marks(text), marks(row.key), reason: row.key);
      }
    }
    for (final feature in ProFeature.values) {
      expect(proCopy, contains(feature.title));
      expect(proCopy, contains(feature.body));
    }
    for (final (name, _) in membershipRows) {
      expect(proCopy, contains(name));
    }
    // The sheet's sentence names every Pro row of the table.
    expect(proCopy, contains(proIncludes));
    for (final (name, free) in membershipRows) {
      if (!free) {
        expect(proIncludes.toLowerCase(), contains(name.toLowerCase()));
      }
    }
  });

  testWidgets('Continue free opens the app and is remembered per account',
      (tester) async {
    final service = DollarMembership();
    Widget gate() =>
        app(SubscriptionGate(service: service, child: const Text('DASHBOARD')));
    await tester.pumpWidget(gate());
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsNothing);
    await tester.tap(find.text('Continue free'));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    expect(service.purchases, 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(gate());
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);

    // Another account on this phone makes its own choice.
    await tester.pumpWidget(const SizedBox());
    FlutterSecureStorage.setMockInitialValues(
        {'fitai_access_token': 'other-session', 'fitai_user_id': 'other'});
    await tester.pumpWidget(gate());
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Closing the first paywall also continues free', (tester) async {
    await tester.pumpWidget(app(SubscriptionGate(
        service: DollarMembership(), child: const Text('DASHBOARD'))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('membership-close')));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('A free member can still get in while the store is offline',
      (tester) async {
    phone(tester);
    final service = PreviewMembership(prices: false)..fail = true;
    await tester.pumpWidget(app(
        SubscriptionGate(service: service, child: const Text('DASHBOARD'))));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Continue free'));
    await tester.pumpAndSettle();
    expect(find.text('DASHBOARD'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  for (final free in [false, true]) {
    testWidgets(
        'The starter plan ${free ? 'does not return after' : 'is offered before'} Continue free',
        (tester) async {
      if (free) await FreeChoice.save();
      await tester.pumpWidget(app(StarterOnboardingGate(
          preparation: const StarterEntryPreparation({'eligible': true}),
          child: const Text('AFTER STARTER'))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('AFTER STARTER'), free ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 30));
    });
  }

  testWidgets('Pro members and unknown access never see the sheet',
      (tester) async {
    for (final service in [
      DollarMembership(state: 'trial'),
      DollarMembership()..access = null
    ]) {
      bool? allowed;
      await tester.pumpWidget(
          app(opener(service, ProFeature.plan, (value) => allowed = value)));
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
      expect(allowed, true);
      expect(find.byKey(const ValueKey('pro-sheet')), findsNothing);
    }
  });

  testWidgets('The sheet closes without unlocking, or continues after purchase',
      (tester) async {
    final service = DollarMembership();
    final answers = <bool>[];
    await tester.pumpWidget(app(opener(service, ProFeature.food, answers.add)));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Track your food and water'), findsOneWidget);
    expect(find.text(r'$69.99'), findsOneWidget);
    expect(find.text('Restore'), findsOneWidget);
    expect(find.text('Terms of Use (EULA)'), findsOneWidget);
    expect(find.text('Privacy Policy'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('membership-close')));
    await tester.pumpAndSettle();
    expect(answers, [false]);

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('membership-primary-action')));
    await tester.pumpAndSettle();
    expect(service.selected, 'annual');
    expect(find.byKey(const ValueKey('pro-sheet')), findsNothing);
    expect(answers, [false, true]);
  });

  testWidgets('Every sheet fits a small phone in every language',
      (tester) async {
    phone(tester, const Size(320, 640));
    for (final language in ['en', ...proCopyLocales]) {
      for (final feature in ProFeature.values) {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(opener(DollarMembership(), feature),
            language: language, scale: 1.3));
        await tester.pumpAndSettle();
        expect(find.text('OPEN'), findsOneWidget, reason: '$language $feature');
        await tester.tap(find.text('OPEN'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$language $feature');
        // App Review 3.1.2(c): the name and everything Pro includes.
        expect(find.text('Setcraft Pro'), findsOneWidget);
        expect(find.byKey(const ValueKey('pro-sheet-includes')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('membership-close')));
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('A free Today card builds a workout instead of a locked plan',
      (tester) async {
    var trained = 0, generated = 0;
    await tester.pumpWidget(app(Scaffold(
        body: TodayDashboard(
            free: true,
            hasPlan: false,
            data: const HomeData(
                user: HomeUser(name: 'Vikram', streakDays: 0),
                nutrition: HomeNutrition(
                    calories: MacroTarget(consumed: 0, target: 2200),
                    protein: MacroTarget(consumed: 0, target: 160),
                    carbs: MacroTarget(consumed: 0, target: 250),
                    fat: MacroTarget(consumed: 0, target: 65),
                    water: MacroTarget(consumed: 0, target: 2800)),
                weeklyStreak: []),
            loading: false,
            loadFailed: false,
            onRefresh: () async {},
            onProfile: () {},
            onSession: () {},
            onGeneratePlan: () => generated++,
            onTrain: () => trained++,
            onNutrition: () {}))));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Generate plan'), findsNothing);
    await tester.ensureVisible(find.text('Add exercise'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Add exercise'));
    await tester.pump();
    expect((trained, generated), (1, 0));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  for (final MapEntry(key: name, value: (size, padding)) in phones.entries) {
    testWidgets('capture the paywall and sheet on $name', (tester) async {
      phone(tester, size);
      Future<void> page(SubscriptionService service, String file,
          {String language = 'en'}) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(app(
            SubscriptionGate(
                key: UniqueKey(), service: service, child: const Text('HOME')),
            language: language,
            padding: padding));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await save(tester, '$file-$name');
      }

      await page(DollarMembership(), 'pro-paywall');
      expect(find.text(r'$69.99').hitTestable(), findsOneWidget);
      expect(find.text(r'$9.99').hitTestable(), findsOneWidget);
      expect(find.text('Continue free').hitTestable(), findsOneWidget);
      if (name == 'iphone15') {
        // The approved design: everything on one screen, nothing to scroll.
        final scroll = tester.state<ScrollableState>(find.descendant(
            of: find.byKey(const ValueKey('membership-scroll')),
            matching: find.byType(Scrollable)));
        expect(scroll.position.maxScrollExtent, 0);
      }
      await page(DollarMembership(), 'pro-paywall-de', language: 'de');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(
          SubscriptionView(service: DollarMembership(state: 'trial')),
          padding: padding));
      await tester.pumpAndSettle();
      await save(tester, 'pro-member-$name');

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
          app(opener(DollarMembership(), ProFeature.plan), padding: padding));
      await tester.tap(find.text('OPEN'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // The trial button is on screen without scrolling the sheet.
      expect(
          find
              .byKey(const ValueKey('membership-primary-action'))
              .hitTestable(),
          findsOneWidget);
      await save(tester, 'pro-sheet-$name');
      // Close it, or the next phone cannot open its own sheet.
      await tester.tap(find.byKey(const ValueKey('membership-close')));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
    });
  }
}
