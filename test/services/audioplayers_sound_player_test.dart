import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tetris_game/services/audioplayers_sound_player.dart';
import 'package:tetris_game/services/sound_service.dart';

void main() {
  test('every sound has an asset file that exists', () {
    expect(soundAssets.keys.toSet(), GameSound.values.toSet());
    for (final String path in soundAssets.values) {
      expect(File('assets/$path').existsSync(), isTrue, reason: path);
    }
  });

  test('sound assets are in the folder declared in pubspec.yaml', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/sounds/'));
    for (final String path in soundAssets.values) {
      expect(path, startsWith('sounds/'));
    }
  });

  test('playing before preload fails loudly instead of staying silent', () {
    final AudioplayersSoundPlayer player = AudioplayersSoundPlayer();

    expect(player.play(GameSound.drop), throwsStateError);
  });

  test('dispose before preload is safe', () async {
    final AudioplayersSoundPlayer player = AudioplayersSoundPlayer();

    await expectLater(player.dispose(), completes);
  });
}
