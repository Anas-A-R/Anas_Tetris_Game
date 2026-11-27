import 'package:audioplayers/audioplayers.dart';
import 'package:tetris_game/services/sound_service.dart';

/// Asset file (relative to `assets/`) for each sound. Sounds are CC0 from
/// Kenney's "Interface Sounds" pack; see assets/sounds/LICENSE.txt.
const Map<GameSound, String> soundAssets = {
  GameSound.move: 'sounds/move.wav',
  GameSound.rotate: 'sounds/rotate.wav',
  GameSound.drop: 'sounds/drop.wav',
  GameSound.hold: 'sounds/hold.wav',
  GameSound.lineClear: 'sounds/line_clear.wav',
  GameSound.levelUp: 'sounds/level_up.wav',
  GameSound.gameOver: 'sounds/game_over.wav',
};

/// One low-latency player per sound, so different sounds can overlap and a
/// repeated sound restarts instead of queueing.
class AudioplayersSoundPlayer implements SoundPlayer {
  final Map<GameSound, AudioPlayer> _players = <GameSound, AudioPlayer>{};

  /// Loads every sound up front so the first play has no delay.
  Future<void> preload() async {
    // Mix with other apps' audio: short effects must not pause the user's
    // music, and our own players must not interrupt each other.
    final AudioContext mixWithOthers =
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build();
    for (final GameSound sound in GameSound.values) {
      final AudioPlayer player = AudioPlayer();
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setAudioContext(mixWithOthers);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(soundAssets[sound]!));
      _players[sound] = player;
    }
  }

  @override
  Future<void> play(GameSound sound) async {
    final AudioPlayer? player = _players[sound];
    if (player == null) {
      throw StateError('Sound $sound was not preloaded.');
    }
    await player.stop();
    await player.resume();
  }

  @override
  Future<void> dispose() async {
    for (final AudioPlayer player in _players.values) {
      await player.dispose();
    }
    _players.clear();
  }
}
