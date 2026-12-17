import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'localization_constant.dart';

class LanguageLocalization {
  final Locale locale;

  LanguageLocalization(this.locale);

  static LanguageLocalization? of(BuildContext context) {
    return Localizations.of<LanguageLocalization>(context, LanguageLocalization);
  }

  late Map<String, String> _localizationValue;

  Future load() async {
    // English underneath: a key this language lacks shows in English,
    // never as "null".
    final english = await _read('en');
    _localizationValue = locale.languageCode == 'en'
        ? english
        : {...english, ...await _read(locale.languageCode)};
  }

  static Future<Map<String, String>> _read(String code) async {
    final raw =
        await rootBundle.loadString('lib/localization/language/$code.json');
    final Map<String, dynamic> mapped =
        json.decode(raw.startsWith('\uFEFF') ? raw.substring(1) : raw);
    return {
      for (final e in mapped.entries)
        if (e.value is String && (e.value as String).trim().isNotEmpty)
          e.key: e.value as String,
    };
  }

  String? getTranslateValue(String key) {
    return _localizationValue[key];
  }

  static const LocalizationsDelegate<LanguageLocalization> delegate = _LanguageLocalizationDelegate();
}

class _LanguageLocalizationDelegate extends LocalizationsDelegate<LanguageLocalization> {
  const _LanguageLocalizationDelegate();

  @override
  bool isSupported(Locale locale) {
    return appLocales.any((l) => l.languageCode == locale.languageCode);
  }

  @override
  Future<LanguageLocalization> load(Locale locale) async {
    LanguageLocalization localization = new LanguageLocalization(locale);
    await localization.load();
    return localization;
  }

  @override
  bool shouldReload(_LanguageLocalizationDelegate old) => false;
}
