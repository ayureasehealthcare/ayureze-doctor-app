import 'dart:convert';
import 'dart:io';

import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/language_model.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _catalog(String code) {
  var raw = File('lib/localization/language/$code.json').readAsStringSync();
  if (raw.startsWith('\uFEFF')) raw = raw.substring(1);
  return json.decode(raw) as Map<String, dynamic>;
}

/// Terms that are the same in every language (lab and vital abbreviations).
const _shared = {'ayur_f_spo2', 'copilot_r_hba1c', 'copilot_r_tsh'};

void main() {
  final english = _catalog('en');

  test('every offered language has 100% of the English keys', () {
    for (final l in appLocales.where((l) => l.languageCode != 'en')) {
      final c = _catalog(l.languageCode);
      final missing = [
        for (final k in english.keys)
          if ('${c[k] ?? ''}'.trim().isEmpty) k
      ];
      expect(missing, isEmpty, reason: '${l.languageCode} misses keys');
      final untranslated = [
        for (final k in english.keys)
          if (!_shared.contains(k) && c[k] == english[k]) k
      ];
      expect(untranslated, isEmpty,
          reason: '${l.languageCode} has English text');
    }
  });

  test('the picker offers only the offered languages', () {
    expect(Language.languageList().map((l) => l.languageCode).toSet(),
        appLocales.map((l) => l.languageCode).toSet());
    expect(appLocales.map((l) => l.languageCode).toSet(), {'en', 'ta', 'hi'});
  });

  testWidgets('a key a language lacks falls back to English, never null',
      (t) async {
    // Telugu misses the adherence keys (not offered, but a saved choice
    // or a server list could still name it).
    final loc = LanguageLocalization(const Locale('te', 'IN'));
    await t.runAsync(() => loc.load());
    expect(loc.getTranslateValue('copilot_adh_title'),
        english['copilot_adh_title']);
    expect(loc.getTranslateValue('login_heading'),
        isNot(english['login_heading']));
  });
}
