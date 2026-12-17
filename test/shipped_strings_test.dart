import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every text file the app ships or builds strings from: the language
/// catalogs, Dart sources (string tables live there) and the Android/iOS
/// resources.
Iterable<File> _shipped() sync* {
  for (final root in ['lib', 'assets', 'android/app/src', 'ios/Runner']) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;
    for (final e in dir.listSync(recursive: true)) {
      if (e is! File) continue;
      final p = e.path;
      if (RegExp(r'\.(json|dart|xml|arb|plist|strings|txt)$').hasMatch(p)) {
        yield e;
      }
    }
  }
}

void main() {
  test('no leftover template brand in any shipped string', () {
    final bad = RegExp(r'medicator|ميديكاتور', caseSensitive: false);
    final hits = [
      for (final f in _shipped())
        if (bad.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(hits, isEmpty, reason: 'Use AyurEze, not the template name');
  });

  test('no fixed treatment wording the doctor did not write', () {
    // Per-medicine instructions come from the prescription data only; a
    // missed dose is a status, never an instruction. Any new fixed wording
    // like these needs clinician review first.
    final bad = RegExp(
        r"don'?t take (the )?medicine|take medicines? after (a )?meal|"
        r'not responsible for (the )?(medicine )?side effects?',
        caseSensitive: false);
    final hits = [
      for (final f in _shipped())
        for (final m in bad.allMatches(f.readAsStringSync()))
          '${f.path}: ${m[0]}',
    ];
    expect(hits, isEmpty);
  });
}
