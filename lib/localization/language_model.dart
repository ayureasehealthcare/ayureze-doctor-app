import 'package:shared_preferences/shared_preferences.dart';

class Language {
  final int id;
  final String name;
  final String flag;
  final String languageCode;

  Language(this.id, this.name, this.flag, this.languageCode);

  static List<Language> languageList() {
    return <Language>[
      Language(1, 'English', '🇺🇸', 'en'),
      Language(2, 'Tamil', '🇮🇳', 'ta'),
      Language(3, 'Hindi', '🇮🇳', 'hi'),
      Language(4, 'Malayalam', '🇮🇳', 'ml'),
      Language(5, 'Telugu', '🇮🇳', 'te'),
      Language(6, 'Kannada', '🇮🇳', 'kn'),
      Language(7, 'Marathi', '🇮🇳', 'mr'),
      Language(8, 'Bengali', '🇮🇳', 'bn'),
      Language(9, 'Gujarati', '🇮🇳', 'gu'),
      Language(10, 'Punjabi', '🇮🇳', 'pa'),
      Language(11, 'Odia', '🇮🇳', 'or'),
    ];
  }

  /// Phase R1 (launch restriction): the language codes the gate offers
  /// (`doctor_app_languages` in the console, sent as `app_languages` with
  /// the public `auth/config`), or null when it never said: then every
  /// language is offered. The last answer is kept on the phone.
  static List<String>? serverCodes;
  static const prefKey = 'server_app_languages';

  /// `"en,ta"` -> `['en', 'ta']`, English always kept; null when unusable.
  static List<String>? parseCodes(Object? raw) {
    if (raw is! String) return null;
    final codes = [
      for (final c in raw.split(','))
        if (RegExp(r'^[a-z]{2}$').hasMatch(c.trim().toLowerCase()))
          c.trim().toLowerCase()
    ];
    if (codes.isEmpty) return null;
    return {'en', ...codes}.toList();
  }

  /// The kept list, once per start.
  static Future<void> loadServerCodes() async {
    if (serverCodes != null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      serverCodes = parseCodes(prefs.getString(prefKey));
    } catch (_) {}
  }

  /// Takes the gate's `app_languages` (bad values keep the last list).
  static Future<void> applyServerCodes(Object? raw) async {
    final codes = parseCodes(raw);
    if (codes == null) return;
    serverCodes = codes;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefKey, codes.join(','));
    } catch (_) {}
  }

  /// The languages Settings > Language offers: the server's list, always
  /// with [keep] (the doctor's current language), in the build's order.
  static List<Language> offered({String? keep, List<String>? codes}) {
    final allowed = codes ?? serverCodes;
    if (allowed == null) return languageList();
    return [
      for (final l in languageList())
        if (allowed.contains(l.languageCode) || l.languageCode == keep) l
    ];
  }
}
