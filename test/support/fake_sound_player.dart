import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/services/sound_service.dart';

/// Records played sounds instead of playing audio.
class FakeSoundPlayer implements SoundPlayer {
  final List<GameSound> played = <GameSound>[];
  Object? failWith;
  bool disposed = false;

  @override
  Future<void> play(GameSound sound) async {
    final Object? error = failWith;
    if (error != null) throw error;
    played.add(sound);
  }

  @override
  Future<void> dispose() async => disposed = true;
}

/// A [SoundService] backed by [player]; errors fail the test loudly.
SoundService fakeSoundService(SharedPreferences prefs, FakeSoundPlayer player) {
  return SoundService(
    prefs: prefs,
    player: player,
    onError:
        (Object error) => throw StateError('Unexpected sound error: $error'),
  );
}
