import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'support/find_icon.dart';
import 'package:doctro/screens/astra/prescription_delivery.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/services/astra_api_service.dart';

/// A dictated row (Swastu's AI draft): what the doctor said, no route/Anupana.
Map<String, dynamic> dictated() => {
      'medicine_name': 'Triphala Churna',
      'dosage': '1 tsp',
      'frequency': 'once_daily',
      'timing': 'After Food',
      'duration_days': 30,
      'quantity': 1,
      'instructions': '',
    };

class FakeAstra {
  final List<Map<String, dynamic>> creates = [];
  final List<Map<String, dynamic>> executes = [];
  final List<String> keys = [];
  final List<Object> executeErrors = [];
  Map<String, dynamic> delivery = {
    'state': 'ran',
    'pdf': 'queued',
    'confirmed_at': '2026-11-29T10:00:00+00:00',
    'result': {'reminders_created': true, 'smart_order': true, 'errors': []},
    'whatsapp': {'state': 'sent'},
    'patient_app': {'received_at': null, 'viewed_at': null},
  };
  int loads = 0;

  Future<Map<String, dynamic>> create(Map<String, dynamic> body, String key) async {
    creates.add(body);
    keys.add(key);
    return {'success': true, 'prescription_id': 'PRES-${creates.length}'};
  }

  Future<Map<String, dynamic>> execute(Map<String, dynamic> body, String key) async {
    executes.add(body);
    keys.add(key);
    if (executeErrors.isNotEmpty) throw executeErrors.removeAt(0);
    return {'success': true, 'prescription_id': body['prescription_id'], 'delivery': delivery};
  }

  Future<Map<String, dynamic>> load(String id) async {
    loads++;
    return {'delivery': delivery};
  }
}

void main() {
  group('status lines', () {
    RxDelivery d(Map<String, dynamic> extra) => RxDelivery.fromJson({
          'state': 'ran',
          'pdf': 'queued',
          'whatsapp': {'state': 'sent'},
          ...extra,
        })!;

    List<String> texts(RxSendResult r, RxDelivery? x) =>
        rxStatusLines(prescriptionId: 'PRES-1', result: r, delivery: x).map((l) => l.text).toList();

    test('a queued PDF and a WhatsApp hand-off are never called delivered', () {
      final t = texts(RxSendResult.sent, d({}));
      expect(t, contains('PDF queued for making and e-mail (not proof the patient got it)'));
      expect(t, contains('Sent to WhatsApp, delivery not confirmed'));
      expect(t.any((l) => l.startsWith('Delivered')), isFalse);
      expect(t.last, "Not yet seen in the patient's app");
      expect(rxSendSummary(RxSendResult.sent, d({})),
          'Prescription sent to Astra. PDF queued; sent to WhatsApp, delivery not confirmed.');
    });

    test('receipts, failures and the patient app as reported', () {
      expect(texts(RxSendResult.sent, d({'whatsapp': {'state': 'delivered'}})), contains('Delivered on WhatsApp'));
      expect(texts(RxSendResult.sent, d({'whatsapp': {'state': 'read'}})), contains('Read on WhatsApp'));
      final failed = d({'whatsapp': {'state': 'failed', 'detail': 'Number not on WhatsApp'}});
      expect(texts(RxSendResult.sent, failed), contains('WhatsApp message failed: Number not on WhatsApp'));
      expect(failed.whatsappCanRetry, isTrue);
      expect(d({}).whatsappCanRetry, isFalse);
      expect(texts(RxSendResult.sent, d({'whatsapp': {'state': 'off'}})),
          contains('Patient has WhatsApp messages turned off'));
      expect(texts(RxSendResult.sent, d({'patient_app': {'received_at': '2026-11-29T10:00:00Z'}})).last,
          startsWith("Patient's app received it"));
      expect(texts(RxSendResult.sent, d({'patient_app': {'viewed_at': '2026-11-29T10:00:00Z'}})).last,
          startsWith('Patient opened it in the app'));
      expect(texts(RxSendResult.sent, d({'state': 'failed', 'detail': 'Server error'})),
          contains("Astra couldn't process it: Server error. Send it again."));
    });

    test('a timeout is checking, never sent', () {
      final t = texts(RxSendResult.checking, null);
      expect(t.last, 'Checking with Astra…');
      expect(t.any((l) => l.toLowerCase().contains('whatsapp')), isFalse);
      expect(rxSendSummary(RxSendResult.checking, null), contains('Checking'));
      expect(texts(RxSendResult.unknown, null).last, contains("isn't marked sent"));
      expect(rxSendSummary(RxSendResult.unknown, null), contains("couldn't confirm"));
    });

    test('only known shapes are read', () {
      expect(RxDelivery.fromJson(null), isNull);
      expect(RxDelivery.fromJson({'whatsapp': 'x'}), isNull);
      expect(RxDelivery.fromJson({'state': 'ran'})!.whatsapp, 'not_started');
    });
  });

  group('review lines', () {
    test('show every field the doctor confirms, and an unchanged AI diagnosis', () {
      final body = buildCreatePrescriptionBody(
        patientId: 'p',
        patientName: 'Asha Rao',
        doctorId: '27',
        diagnosis: 'Possible condition related to: knee pain',
        medicines: [
          {...dictated(), 'route': 'Oral', 'anupana': 'warm water'}
        ],
        lifestyleAdvice: prescriptionAdvice(instructions: 'Rest', pathya: 'Warm food', apathya: 'Curd'),
        followUpDate: '2026-12-20',
      );
      final lines = prescriptionReviewLines(body, aiDiagnosis: true);
      expect(lines, [
        'Patient: Asha Rao',
        'Diagnosis (AI suggestion, unchanged): Possible condition related to: knee pain',
        '1. Triphala Churna: 1 tsp, once daily, After Food, 30 days. Route: Oral. Anupana: warm water.',
        'Instructions: Rest',
        'Pathya (follow): Warm food',
        'Apathya (avoid): Curd',
        'Follow-up: 2026-12-20',
      ]);
    });

    test('route and Anupana are required, never prefilled', () {
      expect(prescriptionMissing(dictated()), ['route', 'Anupana']);
      expect(prescriptionMissing({...dictated(), 'route': 'Oral', 'anupana': 'None'}), isEmpty);
    });
  });

  group('screen', () {
    late FakeAstra astra;
    late MemoryRxSendLog log;
    Object? popped;

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  popped = await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PrescriptionScreen(
                                patientId: 'uid-asha',
                                patientName: 'Asha Rao',
                                patientPhone: '9876543210',
                                doctorId: '27',
                                appointmentId: '21',
                                astraFillData: const {
                                  'extracted_symptoms': ['knee pain']
                                },
                                initialMedicines: [dictated()],
                                sendLog: log,
                                createCall: astra.create,
                                executeCall: astra.execute,
                                loadDelivery: astra.load,
                                retryWhatsApp: astra.load,
                              )));
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> tapSend(WidgetTester tester) async {
      final send = find.text('Send prescription (PDF + WhatsApp)');
      await tester.scrollUntilVisible(send, 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(send);
      await tester.pumpAndSettle();
    }

    Future<void> clearSnack(WidgetTester tester) async {
      await tester.pumpAndSettle(const Duration(seconds: 5));
    }

    Future<void> fillEverything(WidgetTester tester) async {
      // the AI row: open it, choose route and Anupana, save
      await tester.tap(find.byTooltip('Edit dosage'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byKey(const Key('rx-route')), matching: findIcon(AppIcons.expandMore)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oral').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rx-anupana')), 'warm water');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('rx-instructions')), 'Rest the knee');
      await tester.enterText(find.byKey(const Key('rx-pathya')), 'Warm, light food');
      await tester.enterText(find.byKey(const Key('rx-apathya')), 'Curd at night');
      final noFollowUp = find.byKey(const Key('rx-no-follow-up'));
      await tester.scrollUntilVisible(noFollowUp, 200, scrollable: find.byType(Scrollable).first);
      await tester.tap(noFollowUp);
      await tester.pumpAndSettle();
      // sign
      final pad = find.byType(DoctorSignaturePad);
      await tester.scrollUntilVisible(pad, 200, scrollable: find.byType(Scrollable).first);
      await tester.runAsync(() async {
        await tester.drag(pad, const Offset(120, 30));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
    }

    setUp(() {
      astra = FakeAstra();
      log = MemoryRxSendLog();
      popped = null;
    });

    testWidgets('AI drafts are labelled and must be checked; nothing is sent without the final confirmation',
        (tester) async {
      await open(tester);
      expect(find.text("AI suggestion from the patient's intake: check and edit"), findsOneWidget);
      expect(find.byKey(const Key('rx-ai-row-0')), findsOneWidget);
      await tapSend(tester);
      expect(find.text('Check the AI-drafted medicine Triphala Churna (tap the pencil, then Save).'), findsOneWidget);
      await clearSnack(tester);

      await fillEverything(tester);
      expect(find.byKey(const Key('rx-ai-row-0')), findsNothing);

      await tapSend(tester);
      expect(find.text('Review and confirm'), findsOneWidget);
      expect(find.textContaining('Diagnosis (AI suggestion, unchanged)'), findsOneWidget);
      expect(find.text('Pathya (follow): Warm, light food'), findsOneWidget);
      final confirm = tester.widget<TextButton>(find.byKey(const Key('rx-review-confirm')));
      expect(confirm.onPressed, isNull, reason: 'disabled until the doctor ticks the review');
      await tester.tap(find.byKey(const Key('rx-review-cancel')));
      await tester.pumpAndSettle();
      expect(astra.creates, isEmpty);
      expect(astra.executes, isEmpty);

      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();

      expect(astra.creates, hasLength(1));
      expect(astra.executes, hasLength(1));
      final created = astra.creates.single;
      expect(created['follow_up_date'], isNull);
      expect(created['lifestyle_advice'],
          contains('Pathya (follow): Warm, light food\nApathya (avoid): Curd at night'));
      expect((created['medicines'] as List).single['instructions'], 'Route: Oral. Anupana: warm water.');
      expect(astra.executes.single['confirmation'],
          {'confirm': 'send', 'fingerprint': prescriptionFingerprint(created)});
      expect(astra.executes.single['medicines'], created['medicines'],
          reason: 'no app-only fields such as the AI mark go to Astra');
      // the honest status
      expect(find.text('Prescription status'), findsOneWidget);
      expect(find.text('Sent to WhatsApp, delivery not confirmed'), findsOneWidget);
      expect(find.text('Delivered on WhatsApp'), findsNothing);
      await tester.tap(find.byKey(const Key('rx-status-done')));
      await tester.pumpAndSettle();
      expect(popped, isA<PrescriptionSent>());
      expect((popped as PrescriptionSent).prescriptionId, 'PRES-1');
      expect((popped as PrescriptionSent).medicines.single.containsKey('_ai'), isFalse);
      expect((await log.forFingerprint(prescriptionFingerprint(created)))!.state, 'sent');
    });

    testWidgets('a retry reuses the confirmation; an edit after confirming needs a new one', (tester) async {
      await open(tester);
      await fillEverything(tester);
      astra.executeErrors.add(AstraApiException('Server error. Please try again later.', 500));
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Server error. Please try again later.'), findsOneWidget);
      expect(find.text('Prescription status'), findsNothing);
      await clearSnack(tester);

      await tapSend(tester); // same content: no second review, same prescription
      expect(find.text('Review and confirm'), findsNothing);
      expect(astra.creates, hasLength(1));
      expect(astra.executes, hasLength(2));
      expect(astra.keys[1], astra.keys[2], reason: 'one idempotency key per confirmed version');
      await tester.tap(find.byKey(const Key('rx-status-done')));
      await tester.pumpAndSettle();
    });

    testWidgets('edited after confirming: review again, and a new prescription for the new content',
        (tester) async {
      await open(tester);
      await fillEverything(tester);
      astra.executeErrors.add(AstraApiException('Server error. Please try again later.', 500));
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      await clearSnack(tester);

      final pathya = find.byKey(const Key('rx-pathya'));
      await tester.scrollUntilVisible(pathya, -200, scrollable: find.byType(Scrollable).first);
      await tester.enterText(pathya, 'Warm food, early dinner');
      await tapSend(tester);
      expect(find.text('Review and confirm'), findsOneWidget);
      expect(find.text('Pathya (follow): Warm food, early dinner'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(astra.creates, hasLength(2));
      expect(astra.executes.last['prescription_id'], 'PRES-2');
      await tester.tap(find.byKey(const Key('rx-status-done')));
      await tester.pumpAndSettle();
    });

    testWidgets('no answer in time: checking, not sent; reopening shows the open send', (tester) async {
      await open(tester);
      await fillEverything(tester);
      astra.executeErrors.add(AstraApiException('Request timeout. Please try again.', null));
      astra.delivery = {'state': 'running', 'whatsapp': {'state': 'not_started'}};
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Prescription confirmed. Checking whether Astra finished sending it.'), findsOneWidget);
      expect(find.text('Checking with Astra…'), findsOneWidget);
      expect(find.textContaining('Sent to WhatsApp'), findsNothing);
      expect(astra.loads, 1, reason: 'the sheet asks the gate what really happened');
      await tester.tap(find.byKey(const Key('rx-status-done')));
      await tester.pumpAndSettle();
      await clearSnack(tester);

      // the app restarts: the send is remembered and shown on the screen
      await tester.pumpWidget(const SizedBox());
      await open(tester);
      expect(find.byKey(const Key('rx-open-send-PRES-1')), findsOneWidget);
    });

    testWidgets("the gate's unknown asks before sending again", (tester) async {
      await open(tester);
      await fillEverything(tester);
      astra.executeErrors.add(AstraApiException("We couldn't confirm whether the last send finished.", 409));
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Was it sent?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('rx-unknown-resend')));
      await tester.pumpAndSettle();
      expect(astra.executes, hasLength(2));
      expect(astra.executes.last['confirmation']['confirm'], 'resend');
      expect(astra.creates, hasLength(1));
      await tester.tap(find.byKey(const Key('rx-status-done')));
      await tester.pumpAndSettle();
    });

    // TestMu run 9 (2 Jan 2027): the doctor only learnt at Send that their
    // account can't prescribe. After Astra's 403 the screen says so at the
    // top (and, remembered, the next time it opens), besides the snackbar.
    testWidgets('a 403 at Send is said at the top too', (tester) async {
      await open(tester);
      expect(find.byKey(const Key('rx-not-enabled-banner')), findsNothing);
      await fillEverything(tester);
      astra.executeErrors.add(AstraApiException('Doctor privileges required', 403));
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rx-not-enabled-banner'), skipOffstage: false),
          findsOneWidget);
      await clearSnack(tester);
    });

    // TestMu run 11: a 403 that isn't about the account (here the gate's
    // visit check) is said in the server's words and raises no banner.
    testWidgets('another 403 at Send: its own reason, no banner',
        (tester) async {
      await open(tester);
      await fillEverything(tester);
      const visit = 'You can prescribe only for patients with a visit with '
          'you in the last 180 days or coming up.';
      astra.executeErrors.add(AstraApiException(visit, 403));
      await tapSend(tester);
      await tester.tap(find.byKey(const Key('rx-review-tick')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('rx-review-confirm')));
      await tester.pumpAndSettle();
      expect(find.text(visit), findsOneWidget);
      expect(find.byKey(const Key('rx-not-enabled-banner'), skipOffstage: false),
          findsNothing);
      await clearSnack(tester);
    });
  });
}
