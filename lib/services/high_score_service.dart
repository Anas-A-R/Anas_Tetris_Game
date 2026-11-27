import 'package:shared_preferences/shared_preferences.dart';

/// Persists the player's best score locally.
class HighScoreService {
  HighScoreService(this._prefs);

  static const String storageKey = 'high_score';
  static const int _noScore = 0;

  final SharedPreferences _prefs;

  static Future<HighScoreService> create() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return HighScoreService(prefs);
  }

  /// Best saved score, or 0 if nothing valid is stored.
  int get best {
    final Object? stored = _prefs.get(storageKey);
    if (stored is int && stored >= _noScore) return stored;
    return _noScore;
  }

  /// Saves [score] if it beats the current best. Returns true on a new best.
  Future<bool> submit(int score) async {
    if (score < _noScore) {
      throw ArgumentError.value(score, 'score', 'must not be negative');
    }
    if (score <= best) return false;
    final bool saved = await _prefs.setInt(storageKey, score);
    if (!saved) {
      throw StateError('Failed to persist high score $score');
    }
    return true;
  }
}
