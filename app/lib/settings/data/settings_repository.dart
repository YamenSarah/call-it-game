import 'package:shared_preferences/shared_preferences.dart';

/// The on/off settings a player has, their storage key and their default.
enum Setting {
  /// Skip the office scenes and keep the intern still.
  reducedMotion('reduced_motion', fallback: false),

  /// Sound effects.
  sound('sound', fallback: true),

  /// The office music.
  music('music', fallback: true),

  /// The first-shift tour has been shown, so it doesn't open again.
  tourSeen('tour_seen', fallback: false),

  /// The welcome sheet has been shown, so it doesn't open again.
  welcomeSeen('welcome_seen', fallback: false);

  new(this.key, {required this.fallback});

  final String key;
  final bool fallback;
}

/// The player's own settings, kept on the device.
abstract interface class SettingsRepository {
  Future<bool> load(Setting setting);

  Future<void> save(Setting setting, {required bool value});
}

/// Settings in the browser's local storage (or the platform's equivalent).
class PrefsSettingsRepository implements SettingsRepository {
  @override
  Future<bool> load(Setting setting) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(setting.key) ?? setting.fallback;
  }

  @override
  Future<void> save(Setting setting, {required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(setting.key, value);
  }
}

/// Settings that last as long as the object: tests, and the fallback when
/// storage is blocked.
class MemorySettingsRepository implements SettingsRepository {
  new({bool reducedMotion = false}) {
    values[Setting.reducedMotion] = reducedMotion;
  }

  final Map<Setting, bool> values = {};

  @override
  Future<bool> load(Setting setting) async =>
      values[setting] ?? setting.fallback;

  @override
  Future<void> save(Setting setting, {required bool value}) async {
    values[setting] = value;
  }
}
