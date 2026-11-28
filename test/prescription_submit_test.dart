import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/services/astra_api_service.dart';

/// A medicine row as PrescriptionScreen keeps it.
Map<String, dynamic> screenMedicine() => {
      'medicine_name': 'Aadarisahacharadi Kashayam',
      'shopify_variant_id': 50789027905849,
      'price': 180,
      'dosage': '15 ml',
      'frequency': 'twice_daily',
      'timing': 'After Food',
      'duration_days': 5,
      'quantity': 1,
      'instructions': '',
    };

Map<String, dynamic> createBody({String diagnosis = 'Knee stiffness'}) =>
    buildCreatePrescriptionBody(
      patientId: '81',
      patientName: 'Test Patient',
      patientPhone: '',
      doctorId: '27',
      appointmentId: '52',
      diagnosis: diagnosis,
      medicines: [screenMedicine()],
      lifestyleAdvice: 'Rest and hydration',
    );

void main() {
  group('create body', () {
    test('matches Astra prescriptions/create: patient, doctor, appointment, medicines', () {
      final body = createBody();
      expect(body['patient_id'], '81');
      expect(body['patient_name'], 'Test Patient');
      expect(body['doctor_id'], '27');
      expect(body['consultation_id'], '52', reason: 'the appointment goes in consultation_id');
      expect(body['diagnosis'], 'Knee stiffness');
      expect(body['lifestyle_advice'], 'Rest and hydration');
      expect(body['auto_process'], false,
          reason: 'the workflow call does the PDF, reminders and order');
      expect(body.containsKey('patient_phone'), isFalse, reason: 'empty phone is left out');
      expect(body.containsKey('prescription_id'), isFalse);
      expect(body['medicines'], [
        {
          'name': 'Aadarisahacharadi Kashayam',
          'shopify_variant_id': '50789027905849',
          'dosage': '15 ml',
          'frequency': 'twice_daily',
          'timing': 'After Food',
          'duration_days': 5,
        }
      ]);
    });

    test('no appointment, no consultation_id', () {
      final body = buildCreatePrescriptionBody(
        patientId: 'p',
        patientName: 'n',
        doctorId: 'd',
        diagnosis: 'x',
        medicines: const [],
      );
      expect(body.containsKey('consultation_id'), isFalse);
    });
  });

  group('created id', () {
    test('read from the answer, top level or under data', () {
      expect(createdPrescriptionId({'success': true, 'prescription_id': 'PRES-1A2B3C4D'}), 'PRES-1A2B3C4D');
      expect(createdPrescriptionId({'data': {'prescription_id': 'PRES-9'}}), 'PRES-9');
      expect(createdPrescriptionId({'success': true}), isNull);
      expect(createdPrescriptionId(null), isNull);
    });

    test('draft and empty ids are not Astra ids', () {
      expect(isAstraPrescriptionId('draft_1795832990000'), isFalse);
      expect(isAstraPrescriptionId(''), isFalse);
      expect(isAstraPrescriptionId(null), isFalse);
      expect(isAstraPrescriptionId('PRES-1A2B3C4D'), isTrue);
    });
  });

  group('submit', () {
    late List<String> calls;
    late List<Map<String, dynamic>> executed;
    late int creates;

    PrescriptionSubmitter submitter({String? existing, bool failExecuteOnce = false}) {
      var failed = false;
      return PrescriptionSubmitter(
        existingPrescriptionId: existing,
        create: (body) async {
          calls.add('create');
          creates++;
          return {'success': true, 'prescription_id': 'PRES-$creates'};
        },
        execute: (body) async {
          calls.add('execute');
          executed.add(body);
          if (failExecuteOnce && !failed) {
            failed = true;
            throw AstraApiException('Server error. Please try again later.', 500);
          }
          return {'success': true, 'prescription_id': body['prescription_id']};
        },
      );
    }

    setUp(() {
      calls = [];
      executed = [];
      creates = 0;
    });

    test('creates first, then runs the workflow on the id Astra returned', () async {
      final s = submitter();
      await s.submit(createBody: createBody(), workflowBody: {'patient_id': '81', 'doctor_id': '27'});
      expect(calls, ['create', 'execute']);
      expect(executed.single['prescription_id'], 'PRES-1');
      expect(executed.single['patient_id'], '81');
      expect(s.prescriptionId, 'PRES-1');
    });

    test('never sends the appointment id or a draft id as the prescription id', () async {
      final s = submitter(existing: 'draft_123');
      await s.submit(createBody: createBody(), workflowBody: {'prescription_id': '52'});
      expect(calls, ['create', 'execute']);
      expect(executed.single['prescription_id'], 'PRES-1');
    });

    test('a retry after a failed workflow call does not create again', () async {
      final s = submitter(failExecuteOnce: true);
      await expectLater(
          s.submit(createBody: createBody(), workflowBody: {}), throwsA(isA<AstraApiException>()));
      await s.submit(createBody: createBody(), workflowBody: {});
      expect(calls, ['create', 'execute', 'execute']);
      expect(creates, 1);
      expect(executed.map((b) => b['prescription_id']), ['PRES-1', 'PRES-1']);
    });

    test('a changed prescription after a failure is created anew', () async {
      final s = submitter(failExecuteOnce: true);
      await expectLater(s.submit(createBody: createBody(), workflowBody: {}), throwsA(anything));
      await s.submit(createBody: createBody(diagnosis: 'Changed'), workflowBody: {});
      expect(creates, 2);
      expect(executed.last['prescription_id'], 'PRES-2');
    });

    test('an existing Astra prescription is not created again', () async {
      final s = submitter(existing: 'PRES-OLD');
      await s.submit(createBody: createBody(), workflowBody: {});
      expect(calls, ['execute']);
      expect(executed.single['prescription_id'], 'PRES-OLD');
    });

    test('403 on create: no workflow call, clear message', () async {
      final s = PrescriptionSubmitter(
        create: (_) async => throw AstraApiException('Doctor privileges required', 403),
        execute: (_) async {
          calls.add('execute');
          return {};
        },
      );
      Object? error;
      try {
        await s.submit(createBody: createBody(), workflowBody: {});
      } catch (e) {
        error = e;
      }
      expect(calls, isEmpty);
      expect(prescriptionSubmitErrorMessage(error!), prescribingNotEnabledMessage);
      expect(prescribingNotEnabledMessage, contains('Ask the AyurEze admin'));
    });

    test('no id in the create answer is an error, not a workflow call', () async {
      final s = PrescriptionSubmitter(
        create: (_) async => {'success': true},
        execute: (_) async {
          calls.add('execute');
          return {};
        },
      );
      await expectLater(s.submit(createBody: createBody(), workflowBody: {}), throwsA(isA<AstraApiException>()));
      expect(calls, isEmpty);
    });
  });

  group('error message', () {
    test('403 / Doctor privileges required', () {
      expect(prescriptionSubmitErrorMessage(AstraApiException('Forbidden', 403)), prescribingNotEnabledMessage);
      expect(prescriptionSubmitErrorMessage(AstraApiException('Doctor privileges required', null)),
          prescribingNotEnabledMessage);
    });

    test('other failures keep their message', () {
      expect(prescriptionSubmitErrorMessage(AstraApiException('Prescription not found', 404)),
          'Prescription not found');
      expect(prescriptionSubmitErrorMessage(Exception('Doctor ID missing. Please re-login once.')),
          'Doctor session missing. Please login again.');
      expect(prescriptionSubmitErrorMessage(AstraApiException('Connection timeout. Please check your internet.', null)),
          'Astra server unreachable. Check internet/VPN and retry.');
      expect(prescriptionSubmitErrorMessage(AstraApiException('', 500)), 'Submission failed. Please try again.');
    });
  });
}
