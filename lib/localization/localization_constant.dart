import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:flutter/material.dart';
import 'language_localization.dart';

String? getTranslated(BuildContext context, String key) {
  return LanguageLocalization.of(context)!.getTranslateValue(key);
}

const String ENGLISH = "en";
const String TAMIL = "ta";
const String HINDI = "hi";
const String MALAYALAM = "ml";
const String TELUGU = "te";
const String KANNADA = "kn";
const String MARATHI = "mr";
const String BENGALI = "bn";
const String GUJARATI = "gu";
const String PUNJABI = "pa";
const String ODIA = "or";

/// The languages the app offers, English first: the fallback. Only
/// languages with every English key translated (test/locale_coverage_test
/// checks): English, Tamil and Hindi. The other Indic files miss 17 keys
/// and Arabic most of them; they come back once translated by someone
/// clinically fluent (docs/IMPLEMENTATION_TRACKER.md).
const List<Locale> appLocales = [
  Locale(ENGLISH, 'US'),
  Locale(TAMIL, 'IN'),
  Locale(HINDI, 'IN'),
];

/// The app's locale for the chosen (or the phone's) [wanted] one: matched
/// on the language alone, so a phone set to Hindi in any region gets Hindi.
/// Anything the app has no text for gets English.
Locale resolveAppLocale(Locale? wanted, Iterable<Locale> supported) {
  if (wanted != null) {
    for (final l in supported) {
      if (l.languageCode == wanted.languageCode) return l;
    }
  }
  return supported.first;
}

Future<Locale> setLocale(String languageCode) async {
  await SharedPreferenceHelper.setString(
      Preferences.current_language_code, languageCode);
  return _locale(languageCode);
}

Locale _locale(String languageCode) {
  if (languageCode == ENGLISH) return const Locale(ENGLISH, 'US');
  for (final l in appLocales) {
    if (l.languageCode == languageCode) return l;
  }
  return const Locale(ENGLISH, 'US');
}

Future<Locale> getLocale() async {
  String languageCode =
      SharedPreferenceHelper.getString(Preferences.current_language_code);
  return _locale(languageCode);
}

/// The translation for [key], or [fallback] when there is none (a key not
/// yet translated, or no localisation above [context], as in widget tests).
String tr(BuildContext context, String key, String fallback) {
  final loc =
      Localizations.of<LanguageLocalization>(context, LanguageLocalization);
  String? value;
  try {
    value = loc?.getTranslateValue(key);
  } catch (_) {
    value = null;
  }
  return (value == null || value.isEmpty) ? fallback : value;
}

/// "Male" / "पुरुष" for the stored gender value ("male", "female"): the
/// translation, capitalised when it is lower-case English.
String genderLabel(BuildContext context, String value) {
  final t = tr(context, 'gender_$value', value);
  return t.isNotEmpty && RegExp('^[a-z]').hasMatch(t)
      ? t[0].toUpperCase() + t.substring(1)
      : t;
}
