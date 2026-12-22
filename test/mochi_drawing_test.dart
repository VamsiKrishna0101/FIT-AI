import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:setcraft/features/mochi/mochi_drawing.dart';
import 'package:setcraft/features/mochi/mochi_flavour.dart';
import 'package:setcraft/features/onboarding/components/coach_mascot.dart';

const outfits = [
  'bear', 'shark', 'bunny', 'duck', 'strawberry', 'santa', //
  'pump', 'champ', 'ninja', 'astro', 'wizard', 'sushi',
];
const others = [
  'star', 'angel', 'sakura', 'dragon', 'thunder', 'phoenix', //
  'rank-E', 'rank-D', 'rank-C', 'rank-B', 'rank-A', 'rank-S', 'rank-SS',
];
const _boundary = ValueKey('preview');

Future<void> _capture(WidgetTester tester, String name, Size size,
    List<Widget> children) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: RepaintBoundary(
              key: _boundary,
              child: ColoredBox(
                  color: const Color(0xFF26222E),
                  child: Wrap(children: children))))));
  await tester.pump();
  await tester.runAsync(() async {
    final image = await tester
        .renderObject<RenderRepaintBoundary>(find.byKey(_boundary))
        .toImage(pixelRatio: 2);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/mochi-cute-preview/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
  expect(tester.takeException(), isNull);
}

void main() {
  test('Every look draws in every flavour', () {
    for (final outfit in [MochiDrawing.bare, ...outfits, ...others]) {
      expect(MochiDrawing.has(outfit), isTrue, reason: outfit);
      for (final flavour in MochiFlavour.values) {
        final recorder = ui.PictureRecorder();
        MochiDrawing.of(outfit, flavour).paint(Canvas(recorder));
        recorder.endRecording().dispose();
      }
    }
  });

  test('An unknown outfit shows the plain Mochi', () {
    expect(MochiDrawing.has('from-the-future'), isFalse);
    expect(MochiDrawing.of('from-the-future', MochiFlavour.ube),
        same(MochiDrawing.of(MochiDrawing.bare, MochiFlavour.ube)));
  });

  testWidgets('Preview: outfits', (tester) async {
    await _capture(tester, 'outfits', const Size(960, 420), [
      for (final (i, o) in outfits.indexed)
        MochiStill(
            outfit: o, flavour: MochiFlavour.values[i < 6 ? 0 : i % 4], width: 160),
      for (final o in outfits.take(6))
        MochiStill(outfit: o, flavour: MochiFlavour.matcha, width: 160),
    ]);
  });

  testWidgets('Preview: transformations and ranks', (tester) async {
    await _capture(tester, 'others', const Size(1130, 840), [
      for (final o in others)
        MochiStill(outfit: o, flavour: MochiFlavour.peach, width: 160),
      for (final o in others.skip(1).take(6))
        CoachMascot(size: 140, outfit: o, mood: CoachMood.cheer),
      for (final o in others.skip(8))
        MochiStill(outfit: o, flavour: MochiFlavour.ube, width: 160),
    ]);
  });

  testWidgets('Preview: coach moods', (tester) async {
    await _capture(tester, 'coach', const Size(960, 480), [
      for (final f in MochiFlavour.values) CoachMascot(size: 160, flavour: f),
      const CoachMascot(size: 160, outfit: 'bunny'),
      const CoachMascot(size: 160, outfit: 'wizard', mood: CoachMood.cheer),
      for (final m in CoachMood.values) CoachMascot(size: 160, mood: m),
      const CoachMascot(size: 160, talking: true),
      const CoachMascot(size: 160, bright: true, talking: true),
      const CoachMascot(size: 160, outfit: 'shark', mood: CoachMood.cheer),
      const CoachMascot(size: 160, outfit: 'santa', mood: CoachMood.cheer),
      const CoachMascot(size: 160, outfit: 'bear', mood: CoachMood.thinking),
      const CoachMascot(size: 64),
      const CoachMascot(size: 44),
    ]);
  });
}
