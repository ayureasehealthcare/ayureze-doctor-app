import 'dart:convert';
import 'dart:io';

import 'package:doctro/utils/email_check.dart';
import 'package:flutter_test/flutter_test.dart';

/// Keys the code looks up as `AppString.x` or `getTranslated(context, 'x')`.
Set<String> usedKeys(List<String> undefined) {
  final consts = <String, String>{
    for (final m in RegExp(r'static const String (\w+)\s*=\s*"([^"]+)"')
        .allMatches(File('lib/constant/app_string.dart').readAsStringSync()))
      m[1]!: m[2]!
  };
  final keys = <String>{};
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart')) continue;
    final src = f.readAsStringSync();
    for (final m in RegExp(r'AppString\.(\w+)').allMatches(src)) {
      final key = consts[m[1]];
      key == null ? undefined.add('${m[1]} in ${f.path}') : keys.add(key);
    }
    for (final m
        in RegExp(r'''getTranslated\(\s*context\s*,\s*['"]([^'"]+)['"]''')
            .allMatches(src)) {
      keys.add(m[1]!);
    }
  }
  return keys;
}

void main() {
  final undefined = <String>[];
  final keys = usedKeys(undefined);

  test('every AppString the code uses is defined', () {
    expect(undefined, isEmpty);
  });

  // A missing key made the sign-in screen show "null" under each field.
  for (final lang in ['en', 'hi', 'ta', 'te', 'kn', 'ml', 'mr', 'bn', 'gu', 'pa', 'or']) {
    test('$lang has every text key the code uses', () {
      final raw = File('lib/localization/language/$lang.json')
          .readAsStringSync()
          .replaceFirst('﻿', '');
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final missing = keys.where((k) => map[k] is! String).toList()..sort();
      expect(missing, isEmpty, reason: 'missing in $lang');
    });
  }

  test('email check takes hyphenated domains and spaces around', () {
    for (final ok in [
      'ravi@my-clinic.in',
      'dr.ravi+x@mail.ayureze.org',
      ' ravi@gmail.com ',
    ]) {
      expect(isValidEmail(ok), isTrue, reason: ok);
    }
    for (final bad in [
      'bad-email',
      'ravi@gmail',
      'ravi@gmail.c0m!!',
      'ravi@-clinic.in',
      '@clinic.in',
    ]) {
      expect(isValidEmail(bad), isFalse, reason: bad);
    }
  });
}
