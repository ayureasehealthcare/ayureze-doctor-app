import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/helpers/doctor_identity.dart';
import 'package:doctro/model/doctor_profile.dart';
import 'package:doctro/model/register.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// doctor_profile as the server answered in the live test (shortened).
final profile = DoctorProfile.fromJson({
  'success': true,
  'data': {
    'id': 27,
    'user_id': 79,
    'name': 'TEST Doctor',
    'hospital_id': 'TEST-LICENSE'
  },
});

Future<void> freshPrefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  await SharedPreferenceHelper.init();
  await SharedPreferenceHelper.remove(Preferences.doctorId);
  await SharedPreferenceHelper.remove(Preferences.userId);
  for (final e in values.entries) {
    await SharedPreferenceHelper.setString(e.key, '${e.value}');
  }
}

void main() {
  test('the doctor id is the profile id, not its user id', () {
    expect(doctorIdFromProfile(profile), '27');
    expect(
        doctorIdFromProfile(DoctorProfile.fromJson({
          'success': true,
          'data': {'id': 0}
        })),
        isNull);
    expect(doctorIdFromProfile(null), isNull);
  });

  test('after sign-up the user id (79) is not saved as the doctor id',
      () async {
    await freshPrefs();
    // The sign-up reply: the new *user*.
    final reply = Register.fromJson({
      'success': false,
      'data': {'id': 79, 'name': 'TEST Doctor', 'email': 'd@example.com'},
      'msg': 'Successfully registered',
    });
    await saveAccountUserId(reply.data!.id);
    expect(SharedPreferenceHelper.getString(Preferences.userId), '79');
    expect(SharedPreferenceHelper.doctorIdOrNull(), isNull);

    expect(await refreshDoctorIdFromProfile(() async => profile), '27');
    expect(SharedPreferenceHelper.doctorIdOrNull(), '27');
  });

  test('a user id saved as the doctor id by an older version is dropped',
      () async {
    await freshPrefs({Preferences.doctorId: '79'});
    await saveAccountUserId(79);
    expect(SharedPreferenceHelper.doctorIdOrNull(), isNull);
  });

  test('a real doctor id is kept when the profile cannot be read', () async {
    await freshPrefs({Preferences.doctorId: '27'});
    await saveAccountUserId(79);
    expect(
        await refreshDoctorIdFromProfile(
            () async => throw Exception('offline')),
        isNull);
    expect(SharedPreferenceHelper.doctorIdOrNull(), '27');
  });
}
