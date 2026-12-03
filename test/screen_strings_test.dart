import 'dart:convert';
import 'dart:io';

import 'package:doctro/constant/screen_strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final placeholder = RegExp(r'\{\w+\}');
  List<String> names(String s) =>
      placeholder.allMatches(s).map((m) => m[0]!).toList()..sort();

  for (final lang in ['en', 'hi', 'ta', 'te', 'kn', 'ml', 'mr', 'bn', 'gu', 'pa', 'or']) {
    test('$lang has every ScreenStrings key with the same placeholders', () {
      final raw = File('lib/localization/language/$lang.json')
          .readAsStringSync()
          .replaceFirst('﻿', '');
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final e in ScreenStrings.en.entries) {
        final v = map[e.key];
        expect(v, isA<String>(), reason: '${e.key} missing in $lang');
        expect((v as String).trim(), isNotEmpty, reason: e.key);
        expect(names(v), names(e.value), reason: '${e.key} in $lang');
        if (lang == 'en') expect(v, e.value, reason: e.key);
      }
    });
  }

  test('programme progress falls back to English', () {
    expect(ScreenStrings.programmeProgress('active', 5, 13), 'Week 5 of 13');
    expect(ScreenStrings.programmeProgress('maintain', 13, 13),
        'Finished · maintain mode');
    expect(ScreenStrings.programmeProgress('done', 13, 13), 'Finished');
  });
}
