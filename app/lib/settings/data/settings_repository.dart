import 'package:shared_preferences/shared_preferences.dart';

/// The player's own settings, kept on the device.
abstract interface class SettingsRepository {
  Future<bool> loadReducedMotion();

  Future<void> saveReducedMotion({required bool value});
}

/// Settings in the browser's local storage (or the platform's equivalent).
class PrefsSettingsRepository implements SettingsRepository {
  static const String _reducedMotionKey = 'reduced_motion';

  @override
  Future<bool> loadReducedMotion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_reducedMotionKey) ?? false;
  }

  @override
  Future<void> saveReducedMotion({required bool value}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_reducedMotionKey, value);
  }
}

/// Settings that last as long as the object: tests, and the fallback when
/// storage is blocked.
class MemorySettingsRepository implements SettingsRepository {
  new({this.reducedMotion = false});

  bool reducedMotion;

  @override
  Future<bool> loadReducedMotion() async => reducedMotion;

  @override
  Future<void> saveReducedMotion({required bool value}) async {
    reducedMotion = value;
  }
}
