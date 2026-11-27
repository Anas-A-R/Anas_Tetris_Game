import 'package:shared_preferences/shared_preferences.dart';

/// Game events that have a sound effect.
enum GameSound { move, rotate, drop, hold, lineClear, levelUp, gameOver }

/// Plays the audio file for a [GameSound]. Implemented with audioplayers in
/// the app and with a fake in tests.
abstract interface class SoundPlayer {
  Future<void> play(GameSound sound);
  Future<void> dispose();
}

/// Plays game sounds unless muted, and remembers the mute setting.
class SoundService {
  SoundService({
    required SharedPreferences prefs,
    required SoundPlayer player,
    required void Function(Object error) onError,
  }) : _prefs = prefs,
       _player = player,
       _onError = onError;

  static const String mutedKey = 'sound_muted';

  final SharedPreferences _prefs;
  final SoundPlayer _player;
  final void Function(Object error) _onError;

  bool get isMuted {
    final Object? stored = _prefs.get(mutedKey);
    return stored is bool && stored;
  }

  Future<void> setMuted(bool muted) async {
    final bool saved = await _prefs.setBool(mutedKey, muted);
    if (!saved) throw StateError('Could not save the sound setting.');
  }

  /// Plays [sound]. A playback failure is reported to `onError` instead of
  /// crashing the game, because a missing sound must not stop play.
  Future<void> play(GameSound sound) async {
    if (isMuted) return;
    try {
      await _player.play(sound);
    } catch (error) {
      // Not silent: every failure (plugin exception or StateError) is reported.
      _onError(error);
    }
  }

  Future<void> dispose() => _player.dispose();
}
