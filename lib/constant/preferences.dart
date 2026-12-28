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

  /// The Settings "Push notifications" switch. On until the doctor turns
  /// it off (an unset value is on: notifications always showed before).
  static bool notificationsEnabled() =>
      _preferences?.getBool(Preferences.is_notification_enabled) ?? true;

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

  /// A doctor id the server actually issued. Empty, "N_A" (unset), "0"
  /// (the old chat placeholder) and "null" are treated as missing.
  static bool isUsableDoctorId(String? id) {
    final value = id?.trim() ?? '';
    return value.isNotEmpty && value != 'N_A' && value != '0' && value != 'null';
  }

  /// The signed-in doctor's server id, or null when there isn't a real one.
  static String? doctorIdOrNull() {
    final id = getString(Preferences.doctorId);
    return isUsableDoctorId(id) ? id.trim() : null;
  }

  static List<String> getStringList(String key) => _preferences?.getStringList(key) ?? [];

  //deletes..
  /// Removes the Stripe/PayPal secret keys older builds kept from `setting`
  /// (the server must never hand them out; ayureze-core sends none).
  static Future<void> forgetPaymentSecrets() async {
    await remove(Preferences.stripeSecretKey);
    await remove(Preferences.paypal_secret_key);
  }

  static Future<bool> remove(String key) async {
    if (_preferences == null) {
      _preferences = await _instance;
    }
    return await _preferences!.remove(key);
  }

  static Future<void> clearPref() async {
    await (_preferences ??= await _instance).clear();
  }
}
