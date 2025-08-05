// utils/preferences.dart
import 'package:shared_preferences/shared_preferences.dart';

class Preferences {
  static late SharedPreferences _prefs;
  static const _keyDarkMode = 'dark_mode';
  static const _keyBoardSize = 'board_size';
  static const _keySoundOn = 'sound_on';
  static const _keyScores = 'score_history';

  static int maxScore = 0;

  static int moveCount = 0;

  static int maxTile = 0;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static bool get isDarkMode => _prefs.getBool(_keyDarkMode) ?? true;
  static set isDarkMode(bool value) => _prefs.setBool(_keyDarkMode, value);

  static int get boardSize => _prefs.getInt(_keyBoardSize) ?? 4;
  static set boardSize(int value) => _prefs.setInt(_keyBoardSize, value);

  static bool get soundOn => _prefs.getBool(_keySoundOn) ?? true;
  static set soundOn(bool value) => _prefs.setBool(_keySoundOn, value);

  static List<String> get scoreHistory => _prefs.getStringList(_keyScores) ?? [];
  static void addScore(int score) {
    final now = DateTime.now();
    final entry = '${now.toIso8601String()}|$score';
    final history = scoreHistory;
    history.insert(0, entry);
    if (history.length > 50) history.removeLast();
    _prefs.setStringList(_keyScores, history);
  }
}