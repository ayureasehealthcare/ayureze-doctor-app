import 'dart:io';

import 'package:dio/dio.dart';
import 'package:doctro/helpers/account_deletion.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/widgets/appointment_status_confirm.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Response<dynamic> _ok(dynamic data, [int status = 200]) => Response(
    requestOptions: RequestOptions(path: Apis.delete_account),
    statusCode: status,
    data: data);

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
  group('Delete Account calls the server', () {
    final original = AccountDeletion.send;
    tearDown(() => AccountDeletion.send = original);

    test('success with the server message', () async {
      String? path;
      AccountDeletion.send = (dio) async {
        path = Apis.delete_account;
        return _ok({'success': true, 'message': 'Account deleted'});
      };
      final r = await AccountDeletion.run(Dio());
      expect(path, 'delete-account');
      expect(r.deleted, isTrue);
      expect(r.message, 'Account deleted');
    });

    test('success:1 and msg also count', () {
      final r = AccountDeletion.parse({'success': 1, 'msg': 'Done'});
      expect(r.deleted, isTrue);
      expect(r.message, 'Done');
    });

    test('success:false is not deleted', () {
      final r = AccountDeletion.parse({'success': false, 'msg': 'Not allowed'});
      expect(r.deleted, isFalse);
      expect(r.message, 'Not allowed');
      expect(AccountDeletion.parse('<html>').deleted, isFalse);
    });

    test('an HTTP error is not deleted and keeps the server message',
        () async {
      AccountDeletion.send = (dio) async => throw DioException(
          requestOptions: RequestOptions(path: Apis.delete_account),
          type: DioExceptionType.badResponse,
          response: _ok({'message': 'Server error'}, 500));
      final r = await AccountDeletion.run(Dio());
      expect(r.deleted, isFalse);
      expect(r.message, 'Server error');
    });

    test('offline is not deleted, with no message', () async {
      AccountDeletion.send = (dio) async => throw DioException(
          requestOptions: RequestOptions(path: Apis.delete_account),
          type: DioExceptionType.connectionError);
      final r = await AccountDeletion.run(Dio());
      expect(r.deleted, isFalse);
      expect(r.message, isNull);
    });

    test('Settings no longer just shows "Request submitted to admin"', () {
      final src = File('lib/screens/setting/Setting.dart').readAsStringSync();
      expect(src, isNot(contains('stDeleteSent')));
      expect(src, contains('AccountDeletion.run'));
    });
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
