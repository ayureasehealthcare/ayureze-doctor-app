import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/model/register.dart';
import 'package:doctro/screens/auth/doctor_registration.dart';
import 'package:doctro/screens/auth/registration_success_screen.dart';

Register reply(Map<String, dynamic> json) => Register.fromJson(json);

void main() {
  group('registration success', () {
    test('success:false with "Successfully registered" and the new user is a success', () {
      // The live reply from doctor_register.
      final r = reply({
        'success': false,
        'data': {'name': 'TEST Doctor', 'email': 'd@example.com', 'id': 79, 'status': 1},
        'msg': 'Successfully registered',
      });
      expect(doctorRegistrationSucceeded(r), isTrue);
    });

    test('success:true is a success', () {
      expect(doctorRegistrationSucceeded(reply({'success': true, 'msg': 'ok'})), isTrue);
    });

    test('other success wordings count', () {
      for (final msg in ['Registered successfully', 'Account created successfully', 'Registration successful']) {
        expect(doctorRegistrationSucceeded(reply({'success': false, 'msg': msg})), isTrue, reason: msg);
      }
    });

    test('a created user id with no message counts', () {
      expect(doctorRegistrationSucceeded(reply({'success': false, 'data': {'id': 79}})), isTrue);
    });

    test('real errors stay errors', () {
      for (final msg in [
        'The email has already been taken.',
        'Registration failed',
        'The phone field is required.',
        'Something went wrong',
      ]) {
        expect(doctorRegistrationSucceeded(reply({'success': false, 'msg': msg})), isFalse, reason: msg);
      }
      expect(doctorRegistrationSucceeded(reply({'success': false})), isFalse);
    });

    test('an error message wins over a user id in data', () {
      final r = reply({
        'success': false,
        'data': {'id': 12},
        'msg': 'The email has already been taken.',
      });
      expect(doctorRegistrationSucceeded(r), isFalse);
    });
  });

  group('licence and clinic', () {
    test('the licence goes in license_number, never in hospital_id', () {
      final f = doctorLicenceAndClinicFields(licenceNumber: ' KA-12345 ');
      expect(f, {'license_number': 'KA-12345'});
      expect(f.containsKey('hospital_id'), isFalse);
    });

    test('a real clinic is sent as hospital_id', () {
      expect(doctorLicenceAndClinicFields(licenceNumber: 'KA-1', clinicId: '5'),
          {'license_number': 'KA-1', 'hospital_id': '5'});
      expect(doctorLicenceAndClinicFields(licenceNumber: 'KA-1', clinicId: '1, 5 ')['hospital_id'], '1,5');
    });

    test('a licence stored as hospital_id by older sign-ups is not a clinic', () {
      expect(clinicIdOrNull('TEST-LICENSE'), isNull);
      expect(clinicIdOrNull(''), isNull);
      expect(clinicIdOrNull(null), isNull);
      expect(clinicIdOrNull('0'), isNull);
      expect(clinicIdOrNull('5'), '5');
      expect(doctorLicenceAndClinicFields(licenceNumber: 'L', clinicId: 'TEST-LICENSE').containsKey('hospital_id'),
          isFalse);
    });
  });

  testWidgets('the success screen tells a doctor with no clinic to add one in Profile', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: RegistrationSuccessScreen(
        doctorName: 'Test',
        doctorId: 'DOC-1',
        email: 'd@example.com',
        subtitle: addClinicAfterSignupMessage,
      ),
    ));
    expect(find.text(addClinicAfterSignupMessage), findsOneWidget);
    expect(addClinicAfterSignupMessage, contains('Profile'));
    expect(addClinicAfterSignupMessage, contains('clinic'));
  });
}
