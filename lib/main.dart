import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tetris_game/home_page.dart';
import 'package:tetris_game/services/audioplayers_sound_player.dart';
import 'package:tetris_game/services/high_score_service.dart';
import 'package:tetris_game/services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  runApp(
    MyApp(
      highScores: HighScoreService(prefs),
      sounds: SoundService(
        prefs: prefs,
        player: await _loadSoundPlayer(),
        onError: _reportSoundError,
      ),
    ),
  );
}

/// Loads the sound files. If loading fails the game still runs; each later
/// play attempt is reported through [_reportSoundError].
Future<AudioplayersSoundPlayer> _loadSoundPlayer() async {
  final AudioplayersSoundPlayer player = AudioplayersSoundPlayer();
  try {
    await player.preload();
  } catch (error) {
    _reportSoundError(error);
  }
  return player;
}

void _reportSoundError(Object error) {
  FlutterError.reportError(
    FlutterErrorDetails(exception: error, library: 'sound effects'),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, required this.highScores, required this.sounds});

  final HighScoreService highScores;
  final SoundService sounds;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tetris By Anas',
      home: HomePage(highScores: highScores, sounds: sounds),
      debugShowCheckedModeBanner: false,
    );
  }
}
