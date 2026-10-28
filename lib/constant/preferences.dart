import 'package:shared_preferences/shared_preferences.dart';
import 'package:doctro/constant/prefConstatnt.dart';

class SharedPreferenceHelper {
  static Future<SharedPreferences> get _instance async => _preferences ??= await SharedPreferences.getInstance();

  static SharedPreferences? _preferences;

  // call this method from iniState() function of mainApp().
  static Future<SharedPreferences?> init() async {
    _preferences = await _instance;
    return _preferences;
  }

  //sets
  static Future<bool> setBoolean(String key, bool value) async => await (_preferences ??= await _instance).setBool(key, value);

  static Future<bool> setDouble(String key, double value) async => await (_preferences ??= await _instance).setDouble(key, value);

  static Future<bool> setInt(String key, int value) async => await (_preferences ??= await _instance).setInt(key, value);

  static Future<bool> setString(String key, String value) async => await (_preferences ??= await _instance).setString(key, value);

  static Future<bool> setStringList(String key, List<String> value) async => await (_preferences ??= await _instance).setStringList(key, value);

  //gets

  static bool getBoolean(String key) => _preferences?.getBool(key) ?? false;

  static double getDouble(String key) => _preferences?.getDouble(key) ?? 0.0;

  static int getInt(String key) => _preferences?.getInt(key) ?? 0;

  static String getString(String key) => _preferences?.getString(key) ?? 'N_A';

  /// Signed in to Doctro: marked signed in *and* holding the session token
  /// Doctro returned. A Google sign-in that Doctro refused has no token.
  static bool hasDoctroSession() {
    final token = _preferences?.getString(Preferences.auth_token) ?? '';
    return getBoolean(Preferences.is_logged_in) &&
        token.isNotEmpty &&
        token != 'N_A';
  }

  /// Clears a half-finished sign-in (Google accepted, Doctro refused).
  static Future<void> clearDoctroSession() async {
    await _preferences?.setBool(Preferences.is_logged_in, false);
    await _preferences?.remove(Preferences.auth_token);
    await _preferences?.remove(Preferences.refresh_token);
  }

  static List<String> getStringList(String key) => _preferences?.getStringList(key) ?? [];

  //deletes..
  static Future<bool> remove(String key) async {
    if (_preferences == null) {
      _preferences = await _instance;
    }
    return await _preferences!.remove(key);
  }

  static void clearPref() {
    _preferences?.clear();
  }
}
