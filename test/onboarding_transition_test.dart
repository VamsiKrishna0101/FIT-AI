import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/core/navigation/onboarding_page_route.dart';
import 'package:setcraft/features/onboarding/components/onboarding_scaffold.dart';
import 'package:setcraft/core/storage/onboarding_draft.dart';
import 'package:setcraft/features/onboarding/viewmodels/onboarding_controller.dart';
import 'package:setcraft/features/onboarding/views/about_you_experience_view.dart';

const captureKey = ValueKey('onboarding-transition-capture');

void main() {
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/Inter.ttf',
      'Nunito': 'assets/fonts/Nunito.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<int> brightness(WidgetTester tester, Offset point) async {
    var red = 0;
    await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(captureKey))
          .toImage();
      final data =
          (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
      red = data
          .getUint8((point.dy.round() * image.width + point.dx.round()) * 4);
      image.dispose();
    });
    return red;
  }

  Widget page(int index) => Scaffold(
        backgroundColor: Colors.black,
        body: Center(
            child: SizedBox(
                key: ValueKey('marker-$index'),
                width: 100,
                height: 100,
                child: const ColoredBox(color: Colors.white))),
      );

  testWidgets(
      'Forward and back onboarding routes have no dark gap between pages',
      (tester) async {
    phone(tester);
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(RepaintBoundary(
        key: captureKey,
        child: MaterialApp(navigatorKey: navigator, home: page(0))));
    await tester.pumpAndSettle();
    navigator.currentState!.push(OnboardingPageRoute<void>(page: page(1)));
    await tester.pumpAndSettle();
    final point = tester.getCenter(find.byKey(const ValueKey('marker-1')));
    navigator.currentState!.push(OnboardingPageRoute<void>(page: page(2)));
    await tester.pump();
    final frame = Duration(
        microseconds: OnboardingPageRoute.stepTransition.inMicroseconds ~/ 10);
    for (var i = 0; i < 10; i++) {
      await tester.pump(frame);
      expect(await brightness(tester, point), greaterThanOrEqualTo(180),
          reason: 'Forward frame $i must retain visible content');
    }
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    final reverseFrame = Duration(
        microseconds: OnboardingPageRoute.stepReturn.inMicroseconds ~/ 10);
    for (var i = 0; i < 10; i++) {
      await tester.pump(reverseFrame);
      expect(await brightness(tester, point), greaterThanOrEqualTo(180),
          reason: 'Back frame $i must retain visible content');
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sub-questions keep choices visible throughout the transition',
      (tester) async {
    phone(tester);
    final part = ValueNotifier(0);
    addTearDown(part.dispose);
    await tester.pumpWidget(RepaintBoundary(
        key: captureKey,
        child: MaterialApp(
            home: ValueListenableBuilder<int>(
          valueListenable: part,
          builder: (context, value, child) => OnboardingScaffold(
            step: 3,
            part: value,
            parts: 3,
            showCoach: false,
            showProgress: false,
            sectionLabel: '',
            title: 'Question $value',
            subtitle: '',
            actionTitle: 'Continue',
            onContinue: () => part.value++,
            children: [
              SizedBox(
                  key: ValueKey('marker-$value'),
                  height: 100,
                  child: const ColoredBox(color: Colors.white))
            ],
          ),
        ))));
    await tester.pumpAndSettle();
    final point = tester.getCenter(find.byKey(const ValueKey('marker-0')));
    part.value = 1;
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(await brightness(tester, point), greaterThanOrEqualTo(180),
          reason: 'Question frame $i must retain visible choices');
    }
    await tester.pumpAndSettle();
    expect(await brightness(tester, point), 255);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Gender selection eases the existing portrait without replacing it',
      (tester) async {
    phone(tester);
    final controller = OnboardingController(
      load: () async => OnboardingDraft(name: 'Maya', gender: 'MALE'),
      save: (_) async {},
    );
    await controller.initialize();
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark().copyWith(
            textTheme: ThemeData.dark().textTheme.apply(fontFamily: 'Inter')),
        home: RepaintBoundary(
            key: captureKey,
            child: AboutYouExperienceView(controller: controller))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    final female = find.byKey(const ValueKey('onboarding-gender-FEMALE'));
    for (final gender in ['MALE', 'FEMALE']) {
      final label = find.descendant(
          of: find.byKey(ValueKey('onboarding-gender-$gender')),
          matching: find.byType(RichText));
      expect(tester.widget<RichText>(label).text.style?.decoration,
          TextDecoration.none,
          reason: 'Gender labels must not inherit debug underlines');
    }
    final portrait = find.descendant(of: female, matching: find.byType(Image));
    final imageElement = tester.element(portrait);
    final opacity =
        find.descendant(of: female, matching: find.byType(AnimatedOpacity));
    expect(
        tester.renderObject<RenderAnimatedOpacity>(opacity).opacity.value, .38);
    await tester.ensureVisible(find.text('Female'));
    await tester.tap(find.text('Female'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.renderObject<RenderAnimatedOpacity>(opacity).opacity.value,
        inExclusiveRange(.38, 1));
    expect(tester.element(portrait), same(imageElement));
    expect(controller.draft.gender, 'FEMALE');
    await tester.pumpAndSettle();
    expect(
        tester.renderObject<RenderAnimatedOpacity>(opacity).opacity.value, 1);
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    final context = tester.element(find.byType(AboutYouExperienceView));
    await tester.runAsync(() async {
      for (final image in images) {
        await precacheImage(image.image, context);
      }
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(captureKey))
          .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output = File('build/previews/onboarding-gender-labels.png');
      await output.parent.create(recursive: true);
      await output.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    expect(tester.takeException(), isNull);
  });
}
