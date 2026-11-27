import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/services/sound_service.dart';

import '../support/fake_sound_player.dart';

void main() {
  late FakeSoundPlayer player;
  late List<Object> errors;

  Future<SoundService> create([Map<String, Object> stored = const {}]) async {
    SharedPreferences.setMockInitialValues(stored);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return SoundService(prefs: prefs, player: player, onError: errors.add);
  }

  setUp(() {
    player = FakeSoundPlayer();
    errors = <Object>[];
  });

  test('plays sounds when not muted', () async {
    final SoundService sounds = await create();

    await sounds.play(GameSound.drop);

    expect(sounds.isMuted, isFalse);
    expect(player.played, <GameSound>[GameSound.drop]);
  });

  test('plays nothing while muted', () async {
    final SoundService sounds = await create();

    await sounds.setMuted(true);
    await sounds.play(GameSound.move);

    expect(player.played, isEmpty);
  });

  test('mute setting persists across instances', () async {
    final SoundService first = await create();
    await first.setMuted(true);

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final SoundService second = SoundService(
      prefs: prefs,
      player: player,
      onError: errors.add,
    );

    expect(second.isMuted, isTrue);
  });

  test('a wrong stored mute value is treated as not muted', () async {
    final SoundService sounds = await create(<String, Object>{
      SoundService.mutedKey: 'yes',
    });

    expect(sounds.isMuted, isFalse);
  });

  test('playback failures are reported, not thrown', () async {
    final SoundService sounds = await create();
    player.failWith = StateError('not preloaded');

    await sounds.play(GameSound.rotate);

    expect(errors, hasLength(1));
    expect(errors.single, isA<StateError>());
  });

  test('dispose releases the player', () async {
    final SoundService sounds = await create();

    await sounds.dispose();

    expect(player.disposed, isTrue);
  });
}
