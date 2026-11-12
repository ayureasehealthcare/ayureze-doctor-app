import 'package:doctro/services/patient_intake_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizePhone keeps the last 10 digits', () {
    expect(normalizePhone('+91 98765-43210'), '9876543210');
    expect(normalizePhone('9876543210'), '9876543210');
    expect(normalizePhone('12345'), isNull);
    expect(normalizePhone(null), isNull);
  });

  test('uses the Astra patient whose phone matches', () async {
    String? askedId;
    final result = await resolvePatientIntake(
      phone: '+91 98765 43210',
      searchByPhone: (_) async => [
        {'id': 'other', 'phone': '9999999999'},
        {'id': 'astra-7', 'phone': '919876543210'},
      ],
      latestIntake: (id) async {
        askedId = id;
        return {'symptoms': 'cough'};
      },
    );
    expect(askedId, 'astra-7');
    expect(result.intake, {'symptoms': 'cough'});
    expect(result.failed, isFalse);
  });

  test('shows nothing when no result has a matching phone', () async {
    var intakeCalls = 0;
    final result = await resolvePatientIntake(
      phone: '9876543210',
      searchByPhone: (_) async => [
        {'id': '42', 'phone': '9123456780'},
        {'id': '43'},
      ],
      latestIntake: (_) async {
        intakeCalls++;
        return {'symptoms': 'someone else'};
      },
    );
    expect(intakeCalls, 0);
    expect(result.intake, isNull);
    expect(result.failed, isFalse);
  });

  test('no usable phone: no lookup at all', () async {
    final result = await resolvePatientIntake(
      phone: '',
      searchByPhone: (_) async => fail('should not search'),
      latestIntake: (_) async => fail('should not load'),
    );
    expect(result.intake, isNull);
    expect(result.failed, isFalse);
  });

  test('a failed call is reported as failed, not as no data', () async {
    final result = await resolvePatientIntake(
      phone: '9876543210',
      searchByPhone: (_) async => throw Exception('offline'),
      latestIntake: (_) async => {},
    );
    expect(result.failed, isTrue);
    expect(result.intake, isNull);
  });
}
