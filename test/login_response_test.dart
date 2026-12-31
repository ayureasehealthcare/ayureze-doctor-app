// The signed-in phone check (TestMu, 31 Dec): an approved doctor's
// e-mail sign-in showed "Couldn't reach AyurEze" every time. The Firebase
// sign-in answer (astra-payments doctor-signin) sends expires_in as a number,
// and LoginResponse kept it in a String, so parsing threw and the sign-in was
// reported as offline. Numbers and text are both accepted now.
import 'package:doctro/model/login.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The shape doctor-signin answers with (tools/astra-payments/app.py).
  final signin = {
    'success': true,
    'msg': 'Signed in',
    'data': {
      'id': 81,
      'name': 'TEST Doctor',
      'email': 'd@example.com',
      'phone': '0000000000',
      'phone_code': '+91',
      'verify': 1,
      'image': 'defaultUser.png',
      'device_token': null,
      'language': null,
      'created_at': '2026-12-31 01:24:00',
      'updated_at': '2026-12-31 01:24:00',
      'fullImage': 'https://x/defaultUser.png',
      'is_filled': 0,
      'subscription_status': null,
    },
    'token': 'firebase-id-token',
    'expires_in': 3600,
  };

  test('the Firebase sign-in answer parses (expires_in is a number)', () {
    final r = LoginResponse.fromJson(signin);
    expect(r.success, isTrue);
    expect(r.token, 'firebase-id-token');
    expect(r.expiresIn, '3600');
    expect(int.parse('${r.expiresIn}'), 3600);
    expect(r.data!.id, 81);
    expect(r.data!.isFilled, 0);
    expect(r.data!.phone, '0000000000');
  });

  test('numbers and text are accepted either way', () {
    final r = LoginResponse.fromJson({
      'success': true,
      'expires_in': '7200',
      'data': {
        'id': '12',
        'phone': 9876543210,
        'language': 2,
        'verify': '1',
        'is_filled': 1.0,
        'subscription_status': 'x',
      },
    });
    expect(r.expiresIn, '7200');
    expect(r.data!.id, 12);
    expect(r.data!.phone, '9876543210');
    expect(r.data!.language, '2');
    expect(r.data!.verify, 1);
    expect(r.data!.isFilled, 1);
    expect(r.data!.subscriptionStatus, isNull);
  });
}
