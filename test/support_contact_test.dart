import 'dart:io';

import 'package:doctro/helpers/account_deletion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Contact Support is an email to the support address', () {
    final u = DoctorAccountDeletion.supportRequest(appVersion: '1.6.3+22');
    expect(u.scheme, 'mailto');
    expect(u.path, 'support@ayureze.in');
    expect(Uri.decodeComponent(u.query), contains('AyurEze Doctor app: support'));
    expect(Uri.decodeComponent(u.query), contains('App version: 1.6.3+22'));
  });

  test('Settings no longer promises a support system "coming soon"', () {
    final s = File('lib/screens/setting/Setting.dart').readAsStringSync();
    expect(s, contains('_contactSupport'));
    expect(File('lib/localization/language/en.json').readAsStringSync(),
        isNot(contains('coming soon')));
  });
}
