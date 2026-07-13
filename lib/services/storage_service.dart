import 'package:shared_preferences/shared_preferences.dart';

/// Persistent state for scores, streaks and daily quests.
class StorageService {
  StorageService._(this._prefs);

  final SharedPreferences _prefs;

  static StorageService? _instance;
  static StorageService get instance {
    final i = _instance;
    if (i == null) {
      throw StateError('StorageService not initialised');
    }
    return i;
  }

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    _instance = StorageService._(prefs);
    return _instance!;
  }

  static const _kBestScore = 'best_score';
  static const _kBestStreak = 'best_streak';
  static const _kCurrentStreak = 'current_streak';
  static const _kMaxLevel = 'max_level';
  static const _kSolvedTotal = 'solved_total';
  static const _kPlayTime = 'play_time_seconds';
  static const _kSoundOn = 'sound_on';
  static const _kHapticsOn = 'haptics_on';

  int get bestScore => _prefs.getInt(_kBestScore) ?? 0;
  Future<void> setBestScore(int v) => _prefs.setInt(_kBestScore, v);

  int get bestStreak => _prefs.getInt(_kBestStreak) ?? 0;
  Future<void> setBestStreak(int v) => _prefs.setInt(_kBestStreak, v);

  int get currentStreak => _prefs.getInt(_kCurrentStreak) ?? 0;
  Future<void> setCurrentStreak(int v) => _prefs.setInt(_kCurrentStreak, v);

  int get maxLevel => _prefs.getInt(_kMaxLevel) ?? 1;
  Future<void> setMaxLevel(int v) => _prefs.setInt(_kMaxLevel, v);

  int get solvedTotal => _prefs.getInt(_kSolvedTotal) ?? 0;
  Future<void> setSolvedTotal(int v) => _prefs.setInt(_kSolvedTotal, v);

  int get playTimeSeconds => _prefs.getInt(_kPlayTime) ?? 0;
  Future<void> setPlayTimeSeconds(int v) => _prefs.setInt(_kPlayTime, v);

  bool get soundOn => _prefs.getBool(_kSoundOn) ?? true;
  Future<void> setSoundOn(bool v) => _prefs.setBool(_kSoundOn, v);

  bool get hapticsOn => _prefs.getBool(_kHapticsOn) ?? true;
  Future<void> setHapticsOn(bool v) => _prefs.setBool(_kHapticsOn, v);

  Future<void> resetProgress() async {
    await _prefs.remove(_kBestScore);
    await _prefs.remove(_kBestStreak);
    await _prefs.remove(_kCurrentStreak);
    await _prefs.remove(_kMaxLevel);
    await _prefs.remove(_kSolvedTotal);
    await _prefs.remove(_kPlayTime);
  }
}
