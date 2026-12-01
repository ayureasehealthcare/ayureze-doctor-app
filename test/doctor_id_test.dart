import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('isUsableDoctorId', () {
    test('rejects placeholders', () {
      for (final id in [null, '', '  ', 'N_A', '0', ' 0 ', 'null']) {
        expect(SharedPreferenceHelper.isUsableDoctorId(id), isFalse,
            reason: 'id "$id"');
      }
    });

    test('accepts real server ids', () {
      expect(SharedPreferenceHelper.isUsableDoctorId('42'), isTrue);
      expect(SharedPreferenceHelper.isUsableDoctorId('10'), isTrue);
    });
  });

  group('doctorIdOrNull', () {
    test('is null when the stored id is the old "0" placeholder', () async {
      SharedPreferences.setMockInitialValues({Preferences.doctorId: '0'});
      await SharedPreferenceHelper.init();
      expect(SharedPreferenceHelper.doctorIdOrNull(), isNull);
    });

    test('returns the stored server id', () async {
      SharedPreferences.setMockInitialValues({Preferences.doctorId: '17'});
      await SharedPreferenceHelper.init();
      // init() keeps the cached instance, so write the value through it.
      await SharedPreferenceHelper.setString(Preferences.doctorId, '17');
      expect(SharedPreferenceHelper.doctorIdOrNull(), '17');
    });

    test('clearPref removes the id', () async {
      SharedPreferences.setMockInitialValues({});
      await SharedPreferenceHelper.init();
      await SharedPreferenceHelper.setString(Preferences.doctorId, '17');
      await SharedPreferenceHelper.clearPref();
      expect(SharedPreferenceHelper.doctorIdOrNull(), isNull);
    });
  });
}
