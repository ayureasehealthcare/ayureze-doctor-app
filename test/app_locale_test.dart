import 'dart:io';

import 'package:doctro/localization/language_model.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every app language resolves to itself, not to English', () {
    for (final code in [ENGLISH, HINDI, TAMIL, TELUGU, KANNADA, MALAYALAM, MARATHI, BENGALI, GUJARATI, PUNJABI, ODIA]) {
      expect(appLocales.map((l) => l.languageCode), contains(code));
      expect(
          resolveAppLocale(Locale(code, 'IN'), appLocales).languageCode, code);
    }
  });

  test('the saved choice (hi-IN) and a phone in another region both work', () {
    expect(resolveAppLocale(const Locale('hi', 'IN'), appLocales),
        const Locale('hi', 'IN'));
    expect(resolveAppLocale(const Locale('ta', 'LK'), appLocales),
        const Locale('ta', 'IN'));
  });

  test('a language without text, or none, falls back to English', () {
    expect(resolveAppLocale(const Locale('fr', 'FR'), appLocales),
        const Locale('en', 'US'));
    expect(resolveAppLocale(null, appLocales), const Locale('en', 'US'));
  });

  test('each app language has a text file and is in the language picker', () {
    final picker = Language.languageList().map((l) => l.languageCode).toList();
    expect(picker.toSet(), appLocales.map((l) => l.languageCode).toSet());
    for (final l in appLocales) {
      expect(File('lib/localization/language/${l.languageCode}.json').existsSync(),
          isTrue, reason: l.languageCode);
    }
  });
}
