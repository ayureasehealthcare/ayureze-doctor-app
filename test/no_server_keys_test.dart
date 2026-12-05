import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// No server credential may ship inside the app. The chat code posted to
// Google's legacy FCM send route (shut down) with a server key written into
// the app until 2026-12-01; chat pushes now go through astra-notify with the
// user's Firebase ID token. This keeps keys and the legacy send out of lib/.
void main() {
  test('no Firebase server key or legacy FCM send in lib/', () {
    final key = RegExp(r'AAAA[A-Za-z0-9_-]{7}:APA91b[A-Za-z0-9_-]{20,}');
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      if (key.hasMatch(text)) found.add('${f.path}: server key');
      if (text.contains('fcm.googleapis.com/fcm/send')) {
        found.add('${f.path}: legacy FCM send');
      }
      if (RegExp(r'''['"]key=''').hasMatch(text)) {
        found.add('${f.path}: "key=" authorization');
      }
      if (text.contains('enter_your_firebase_server_key')) {
        found.add('${f.path}: server key placeholder');
      }
    }
    expect(found, isEmpty);
  });

  test('no Stripe/PayPal secret key from setting is kept on the phone', () {
    final found = <String>[];
    final store = RegExp(
        r'setString\(\s*Preferences\.(stripeSecretKey|paypal_secret_key)');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      if (store.hasMatch(text)) found.add('${f.path}: stores a secret key');
      if (!f.path.endsWith('setting.dart') &&
          RegExp(r'data!?\.(stripeSecretKey|paypalSecretKey)\b').hasMatch(text)) {
        found.add('${f.path}: reads a secret key');
      }
    }
    expect(found, isEmpty);
  });
}
