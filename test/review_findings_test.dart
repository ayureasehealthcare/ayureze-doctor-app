import 'dart:io';

import 'package:doctro/helpers/account_deletion.dart';
import 'package:doctro/widgets/appointment_status_confirm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<bool?> _ask(WidgetTester t, String status) async {
  bool? result;
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () async =>
              result = await confirmAppointmentStatus(context, status),
          child: const Text('open'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return result;
}

void main() {
  group('Doctor Delete Account is a confirmed request, not the patient endpoint',
      () {
    test('only the exact word DELETE confirms', () {
      expect(DoctorAccountDeletion.confirmed('DELETE'), isTrue);
      expect(DoctorAccountDeletion.confirmed('  DELETE '), isTrue);
      expect(DoctorAccountDeletion.confirmed('delete'), isFalse);
      expect(DoctorAccountDeletion.confirmed('DELET'), isFalse);
      expect(DoctorAccountDeletion.confirmed(''), isFalse);
    });

    test('the request email goes to support with the doctor details', () {
      final uri = DoctorAccountDeletion.requestEmail(
          name: 'Dr A', email: 'a@x.in', phone: null);
      expect(uri.scheme, 'mailto');
      expect(uri.path, 'support@ayureze.in');
      final q = uri.queryParameters;
      expect(q['subject'], 'Doctor account deletion request');
      expect(q['body'], contains('Name: Dr A'));
      expect(q['body'], contains('Registered email: a@x.in'));
      expect(q['body'], isNot(contains('phone')));
      expect(uri.toString(), isNot(contains('+')));
    });

    test('Settings never calls the patient delete-account endpoint', () {
      final src = File('lib/screens/setting/Setting.dart').readAsStringSync();
      expect(src, isNot(contains('Apis.delete_account')));
      expect(src, isNot(contains('AccountDeletion.run')));
      expect(src, contains('DoctorAccountDeletion.requestEmail'));
      expect(src, contains('DoctorAccountDeletion.confirmed'));
      final helper =
          File('lib/helpers/account_deletion.dart').readAsStringSync();
      // It files a doctor erasure request with the gate, never the patient endpoint.
      expect(helper, isNot(contains('Apis.delete_account')));
      expect(helper, isNot(contains("'delete-account'")));
      expect(helper, contains("'api/v1/account/erasure'"));
      expect(helper, contains("'kind': 'doctor'"));
      expect(src, contains('DoctorAccountDeletion.fileWithGate'));
    });
  });

  test('no screen reads or passes on an OTP from a login/register response',
      () {
    for (final f in [
      'lib/screens/auth/SignIn.dart',
      'lib/screens/auth/signup.dart',
      'lib/screens/auth/phoneverification.dart',
    ]) {
      final src = File(f).readAsStringSync();
      expect(src, isNot(contains(RegExp(r'\.otp\b'))), reason: f);
      expect(src, isNot(contains("['otp']")), reason: f);
    }
  });

  group('Approve / Cancel / Complete ask first', () {
    testWidgets('Approve: confirm goes ahead', (t) async {
      bool? result;
      await t.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await confirmAppointmentStatus(context, 'approve'),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.text('Approve this appointment?'), findsOneWidget);
      await t.tap(find.text('Approve'));
      await t.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets('Cancel: Go back does nothing', (t) async {
      await _ask(t, 'cancel');
      expect(find.text('Cancel this appointment?'), findsOneWidget);
      await t.tap(find.text('Go back'));
      await t.pumpAndSettle();
      expect(find.text('Cancel this appointment?'), findsNothing);
    });

    testWidgets('Complete asks too', (t) async {
      await _ask(t, 'complete');
      expect(find.text('Mark this appointment as completed?'), findsOneWidget);
      expect(find.text('Complete'), findsOneWidget);
    });

    test('the patient page asks before every status change', () {
      final src = File('lib/screens/home page/patient_information.dart')
          .readAsStringSync();
      expect(RegExp(r'onPressed: \(\) =>\s+statusChangeRequest\(')
          .hasMatch(src), isFalse);
      expect('confirmStatusChange('.allMatches(src).length, 4);
    });
  });

  test('a push that launched the app is opened only by the app router', () {
    final home = File('lib/screens/home page/login_home.dart')
        .readAsStringSync();
    expect(home, isNot(contains('getInitialMessage')));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('getInitialMessage'));
  });

  test('iOS declares why it needs the camera, microphone and photos', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final key in [
      'NSCameraUsageDescription',
      'NSMicrophoneUsageDescription',
      'NSPhotoLibraryUsageDescription',
    ]) {
      expect(plist, contains('<key>$key</key>'), reason: key);
    }
    final podfile = File('ios/Podfile').readAsStringSync();
    expect(podfile, contains('PERMISSION_CAMERA=1'));
    expect(podfile, contains('PERMISSION_MICROPHONE=1'));
  });
}
