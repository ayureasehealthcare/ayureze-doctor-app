import 'dart:convert';
import 'dart:io';

import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/copilot/dictate_notes_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final placeholder = RegExp(r'\{\w+\}');
  List<String> names(String s) =>
      placeholder.allMatches(s).map((m) => m[0]!).toList()..sort();

  for (final lang in appLocales.map((l) => l.languageCode)) {
    test('$lang has every DeskStrings key with the same placeholders', () {
      final raw = File('lib/localization/language/$lang.json')
          .readAsStringSync()
          .replaceFirst('\uFEFF', '');
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final e in DeskStrings.en.entries) {
        final v = map[e.key];
        expect(v, isA<String>(), reason: '${e.key} missing in $lang');
        expect((v as String).trim(), isNotEmpty, reason: e.key);
        expect(names(v), names(e.value), reason: '${e.key} in $lang');
        if (lang == 'en') expect(v, e.value, reason: e.key);
      }
    });
  }

  test('counts pick the singular for 1 and the plural otherwise', () {
    String c(int n, String one, String other) =>
        DeskStrings.count(n, one, other);
    expect(
        c(1, DeskStrings.ahUpcomingOne, DeskStrings.ahUpcoming), '1 upcoming');
    expect(c(4, DeskStrings.ahPastOne, DeskStrings.ahPast), '4 past');
    expect(c(1, DeskStrings.ahTotalOne, DeskStrings.ahTotal),
        '1 total appointment');
    expect(c(0, DeskStrings.ahTotalOne, DeskStrings.ahTotal),
        '0 total appointments');
    expect(c(1, DeskStrings.rrFromOne, DeskStrings.rrFrom),
        'From 1 patient review');
    expect(c(12, DeskStrings.rrFromOne, DeskStrings.rrFrom),
        'From 12 patient reviews');
    expect(c(1, DeskStrings.moreOne, DeskStrings.more), '+1 more');
    expect(c(3, DeskStrings.moreOne, DeskStrings.more), '+3 more');
  });

  test('counts use the translation for the language', () {
    final ta = Map<String, dynamic>.from(jsonDecode(
        File('lib/localization/language/ta.json')
            .readAsStringSync()
            .replaceFirst('\uFEFF', '')) as Map);
    String t(String key) => '${ta[key]}';
    expect(DeskStrings.count(1, DeskStrings.ahPastOne, DeskStrings.ahPast, t),
        '1 முந்தையது');
    expect(DeskStrings.count(5, DeskStrings.ahPastOne, DeskStrings.ahPast, t),
        '5 முந்தையவை');
  });

  test('the doctor\'s name gets one "Dr." however it is stored', () {
    expect(DeskStrings.doctorDisplayName('Meena Rao'), 'Dr. Meena Rao');
    expect(DeskStrings.doctorDisplayName('Dr. Meena Rao'), 'Dr. Meena Rao');
    expect(DeskStrings.doctorDisplayName('dr meena'), 'Dr. meena');
    expect(DeskStrings.doctorDisplayName('Dr.Meena'), 'Dr. Meena');
    expect(DeskStrings.doctorDisplayName('Drew Smith'), 'Dr. Drew Smith');
    expect(DeskStrings.doctorDisplayName(null), 'Doctor');
    expect(DeskStrings.doctorDisplayName('N_A'), 'Doctor');
    expect(DeskStrings.doctorDisplayName('  '), 'Doctor');
  });

  test('dictation sends the speech code for English, Hindi and Tamil', () {
    expect(dictationLanguageCode('en'), 'en-IN');
    expect(dictationLanguageCode('hi'), 'hi-IN');
    expect(dictationLanguageCode('ta'), 'ta-IN');
    expect(dictationLanguageCode('xx'), 'en-IN');
  });
}
