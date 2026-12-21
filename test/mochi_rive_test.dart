@TestOn('browser')
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('bundled starter animates in Flutter', () async {
    await RiveFile.initialize();
    final board =
        RiveFile.import(await rootBundle.load('assets/mochi/track-club.riv'))
            .mainArtboard;
    final animation = SimpleAnimation(board.animations.first.name);
    expect(board.addController(animation), isTrue);
    board.advance(0.5);
    expect(animation.isActive, isTrue);
    animation.dispose();
  });
}
