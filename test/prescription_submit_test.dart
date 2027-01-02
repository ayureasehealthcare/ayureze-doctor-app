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
      expect(body['appointment_id'], '52', reason: 'the Doctro visit, kept by the gate');
      expect(body.containsKey('consultation_id'), isFalse,
          reason: "Astra's consultation_id links its own table; a Doctro id there fails (23503)");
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

    test('no appointment, no appointment_id or consultation_id', () {
      final body = buildCreatePrescriptionBody(
        patientId: 'p',
        patientName: 'n',
        doctorId: 'd',
        diagnosis: 'x',
        medicines: const [],
      );
      expect(body.containsKey('consultation_id'), isFalse);
      expect(body.containsKey('appointment_id'), isFalse);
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
    late List<String> keys;
    late int creates;

    PrescriptionSubmitter submitter(
        {String? existing, bool failExecuteOnce = false, RxSendLog? log, Object? executeError}) {
      var failed = false;
      return PrescriptionSubmitter(
        existingPrescriptionId: existing,
        log: log,
        create: (body, key) async {
          calls.add('create');
          keys.add(key);
          creates++;
          return {'success': true, 'prescription_id': 'PRES-$creates'};
        },
        execute: (body, key) async {
          calls.add('execute');
          keys.add(key);
          executed.add(body);
          if (executeError != null) throw executeError;
          if (failExecuteOnce && !failed) {
            failed = true;
            throw AstraApiException('Server error. Please try again later.', 500);
          }
          return {
            'success': true,
            'prescription_id': body['prescription_id'],
            'delivery': {'state': 'ran', 'pdf': 'queued', 'whatsapp': {'state': 'sent'}},
          };
        },
      );
    }

    Future<RxSendOutcome> send(PrescriptionSubmitter s,
            {Map<String, dynamic>? body, Map<String, dynamic>? workflow, String? confirmed, bool resend = false}) {
      final b = body ?? createBody();
      return s.submit(
          createBody: b,
          workflowBody: workflow ?? {},
          confirmedFingerprint: confirmed ?? prescriptionFingerprint(b),
          resend: resend);
    }

    setUp(() {
      calls = [];
      executed = [];
      keys = [];
      creates = 0;
    });

    test('creates first, then runs the workflow on the id Astra returned, with the confirmation', () async {
      final s = submitter();
      final out = await send(s, workflow: {'patient_id': '81', 'doctor_id': '27'});
      expect(calls, ['create', 'execute']);
      expect(executed.single['prescription_id'], 'PRES-1');
      expect(executed.single['patient_id'], '81');
      expect(executed.single['confirmation'],
          {'confirm': 'send', 'fingerprint': prescriptionFingerprint(createBody())});
      expect(s.prescriptionId, 'PRES-1');
      expect(out.result, RxSendResult.sent);
      expect(out.delivery!['state'], 'ran');
      final fp = prescriptionFingerprint(createBody());
      expect(keys, [createIdempotencyKey(fp), executeIdempotencyKey('PRES-1', fp)]);
      expect(RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(keys[0]), isTrue);
      expect(RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(keys[1]), isTrue);
    });

    test('nothing is sent without a confirmation of exactly this content', () async {
      final s = submitter();
      await expectLater(send(s, confirmed: null.toString()), throwsA(isA<PrescriptionNotConfirmed>()));
      final reviewed = prescriptionFingerprint(createBody());
      // edited after confirming: the old confirmation doesn't cover it
      await expectLater(send(s, body: createBody(diagnosis: 'Edited'), confirmed: reviewed),
          throwsA(isA<PrescriptionNotConfirmed>()));
      expect(calls, isEmpty);
    });

    test('the fingerprint covers every reviewed field and ignores key order', () {
      final a = createBody();
      final b = Map<String, dynamic>.fromEntries(a.entries.toList().reversed);
      expect(prescriptionFingerprint(a), prescriptionFingerprint(b));
      for (final change in <Map<String, dynamic>>[
        {'diagnosis': 'Other'},
        {'lifestyle_advice': 'Pathya (follow): warm water'},
        {'follow_up_date': '2026-12-20'},
        {'patient_id': '82'},
      ]) {
        expect(prescriptionFingerprint({...a, ...change}), isNot(prescriptionFingerprint(a)), reason: '$change');
      }
      final dose = Map<String, dynamic>.from(a)
        ..['medicines'] = [
          {...(a['medicines'] as List).first as Map<String, dynamic>, 'dosage': '10 ml'}
        ];
      expect(prescriptionFingerprint(dose), isNot(prescriptionFingerprint(a)));
    });

    test('never sends the appointment id or a draft id as the prescription id', () async {
      final s = submitter(existing: 'draft_123');
      await send(s, workflow: {'prescription_id': '52'});
      expect(calls, ['create', 'execute']);
      expect(executed.single['prescription_id'], 'PRES-1');
    });

    test('a retry after a failed workflow call does not create again and uses the same keys', () async {
      final s = submitter(failExecuteOnce: true);
      await expectLater(send(s), throwsA(isA<AstraApiException>()));
      await send(s);
      expect(calls, ['create', 'execute', 'execute']);
      expect(creates, 1);
      expect(executed.map((b) => b['prescription_id']), ['PRES-1', 'PRES-1']);
      expect(keys[1], keys[2], reason: 'the gate answers a repeat once');
    });

    test('a changed prescription after a failure is created anew', () async {
      final s = submitter(failExecuteOnce: true);
      await expectLater(send(s), throwsA(anything));
      await send(s, body: createBody(diagnosis: 'Changed'));
      expect(creates, 2);
      expect(executed.last['prescription_id'], 'PRES-2');
    });

    test('an existing Astra prescription is not created again', () async {
      final s = submitter(existing: 'PRES-OLD');
      await send(s);
      expect(calls, ['execute']);
      expect(executed.single['prescription_id'], 'PRES-OLD');
    });

    test('a double tap sends once', () async {
      final s = submitter();
      final first = send(s);
      await expectLater(send(s), throwsA(isA<AstraApiException>()));
      await first;
      expect(calls, ['create', 'execute']);
    });

    test('after an app restart the same content reuses the prescription Astra issued', () async {
      final log = MemoryRxSendLog();
      await send(submitter(log: log, executeError: AstraApiException('Request timeout. Please try again.', null)));
      expect(creates, 1);
      final saved = await log.forFingerprint(prescriptionFingerprint(createBody()));
      expect(saved!.prescriptionId, 'PRES-1');
      expect(saved.state, 'checking');
      expect(saved.open, isTrue);
      expect((await log.forPatient('81')).single.prescriptionId, 'PRES-1');
      // a new screen (a new submitter) after the restart
      await send(submitter(log: log));
      expect(creates, 1, reason: 'no second prescription');
      expect(executed.map((b) => b['prescription_id']), ['PRES-1', 'PRES-1']);
      expect((await log.forFingerprint(prescriptionFingerprint(createBody())))!.state, 'sent');
    });

    test('a timeout is checking, never sent; the gate\'s unknown asks before sending again', () async {
      var out = await send(submitter(executeError: AstraApiException('Request timeout. Please try again.', null)));
      expect(out.result, RxSendResult.checking);
      out = await send(submitter(
          executeError: AstraApiException("We couldn't confirm whether the last send finished.", 409)));
      expect(out.result, RxSendResult.unknown);
      out = await send(submitter(executeError: AstraApiException('This prescription is being sent. Checking.', 409)));
      expect(out.result, RxSendResult.checking);
      await send(submitter(), resend: true);
      expect(executed.last['confirmation']['confirm'], 'resend');
    });

    test('403 on create: no workflow call, clear message', () async {
      final s = PrescriptionSubmitter(
        create: (_, __) async => throw AstraApiException('Doctor privileges required', 403),
        execute: (_, __) async {
          calls.add('execute');
          return {};
        },
      );
      Object? error;
      try {
        await send(s);
      } catch (e) {
        error = e;
      }
      expect(calls, isEmpty);
      expect(prescriptionSubmitErrorMessage(error!), prescribingNotEnabledMessage);
      expect(prescribingNotEnabledMessage, contains('Ask the AyurEze admin'));
    });

    test('no id in the create answer is an error, not a workflow call', () async {
      final s = PrescriptionSubmitter(
        create: (_, __) async => {'success': true},
        execute: (_, __) async {
          calls.add('execute');
          return {};
        },
      );
      await expectLater(send(s), throwsA(isA<AstraApiException>()));
      expect(calls, isEmpty);
    });
  });

  group('required fields', () {
    test('route, Anupana and the medicine go to Astra in the instructions', () {
      final m = createPrescriptionMedicine({
        'medicine_name': 'Triphala Churna',
        'dosage': '1 tsp',
        'frequency': 'once_daily',
        'timing': 'After Food',
        'duration_days': 30,
        'route': 'Oral',
        'anupana': 'warm water',
        'instructions': 'At bedtime',
      });
      expect(m['instructions'], 'Route: Oral. Anupana: warm water. At bedtime');
    });

    test('the prescription needs instructions, Pathya, Apathya, diagnosis and a follow-up', () {
      expect(
          prescriptionFormMissing(
              diagnosis: '', instructions: ' ', pathya: '', apathya: '', followUpDate: '', noFollowUp: false),
          ['diagnosis', 'instructions', 'Pathya (what to follow)', 'Apathya (what to avoid)', 'follow-up date']);
      expect(
          prescriptionFormMissing(
              diagnosis: 'x', instructions: 'x', pathya: 'x', apathya: 'x', followUpDate: '', noFollowUp: true),
          isEmpty, reason: '"no follow-up needed" is the doctor\'s explicit choice');
      final advice = prescriptionAdvice(instructions: 'Rest', pathya: 'Warm food', apathya: 'Curd at night');
      expect(advice, 'Instructions: Rest\nPathya (follow): Warm food\nApathya (avoid): Curd at night');
      final body = buildCreatePrescriptionBody(
          patientId: 'p', patientName: 'n', doctorId: 'd', diagnosis: 'x', medicines: const [],
          followUpDate: '2026-12-20');
      expect(body['follow_up_date'], '2026-12-20');
    });
  });

  group('error message', () {
    test('Doctor privileges required', () {
      expect(prescriptionSubmitErrorMessage(AstraApiException('Doctor privileges required', 403)),
          prescribingNotEnabledMessage);
      expect(prescriptionSubmitErrorMessage(AstraApiException('Doctor privileges required', null)),
          prescribingNotEnabledMessage);
    });

    // TestMu run 11: every 403 read "isn't enabled for prescribing", so the
    // doctor and admin couldn't tell which server check refused the send.
    test("the gate's doctor check: the same advice with the gate's words", () {
      expect(prescriptionSubmitErrorMessage(AstraApiException('Only doctors can do this.', 403)),
          '$prescribingNotEnabledMessage\nOnly doctors can do this.');
      expect(
          prescriptionSubmitErrorMessage(AstraApiException(
              'Prescribing was turned off for your account in the admin console.', 403)),
          startsWith(prescribingNotEnabledMessage));
    });

    test('any other 403 is said as the server sent it', () {
      const visit = 'You can prescribe only for patients with a visit with you in the last 180 days '
          'or coming up.';
      expect(prescriptionSubmitErrorMessage(AstraApiException(visit, 403)), visit);
      expect(prescriptionSubmitErrorMessage(AstraApiException('Another doctor confirmed this prescription.', 403)),
          'Another doctor confirmed this prescription.');
      expect(prescriptionSubmitErrorMessage(AstraApiException('The server refused this request (403).', 403)),
          'The server refused this request (403).');
      expect(prescriptionSubmitErrorMessage(AstraApiException('Forbidden', 403)), 'Forbidden');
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

    const notSaved =
        "Astra couldn't save this prescription. Nothing was sent to the patient. Try again, or tell the AyurEze team.";
    // Astra's answer in TestMu run 13 (the create with a Doctro id in consultation_id).
    const fk = "{'message': 'insert or update on table \"prescription_records\" violates foreign key constraint "
        "\"prescription_records_consultation_id_fkey\"', 'code': '23503', 'hint': None, "
        "'details': 'Key (consultation_id)=(63) is not present in table \"consultations\".'}";

    test('a raw database error is never shown to the doctor', () {
      for (final raw in [
        fk,
        '{"message": "x", "code": "PGRST204", "details": null}',
        'duplicate key value violates unique constraint "prescription_records_pkey"',
        'null value in column "diagnosis" violates not-null constraint',
        'Traceback (most recent call last): File "app.py"',
        "{'code': '42P01', 'message': 'relation does not exist'}",
      ]) {
        expect(prescriptionSubmitErrorMessage(AstraApiException(raw, 500)), notSaved, reason: raw);
        expect(prescriptionSubmitErrorMessage(Exception(raw)), notSaved, reason: raw);
        expect(isRawServerError(raw), isTrue, reason: raw);
      }
      expect(prescriptionSubmitErrorMessage(AstraApiException(astraRawErrorMessage, 500)), notSaved,
          reason: "the API service's stand-in for a raw error");
      // The gate's own plain 502 for the same failure passes through as it is.
      expect(prescriptionSubmitErrorMessage(AstraApiException(notSaved, 502)), notSaved);
    });

    test("people's sentences are not mistaken for database errors", () {
      for (final text in [
        'Prescription not found',
        'Doctor privileges required',
        'You can prescribe only for patients with a visit with you in the last 180 days or coming up.',
        'Review the prescription and confirm it before it is sent.',
        'Code 12345 is not a valid coupon',
      ]) {
        expect(isRawServerError(text), isFalse, reason: text);
      }
    });
  });
}
