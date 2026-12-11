import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/copilot/dictate_notes_screen.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/copilot_brief.dart';
import 'package:doctro/widgets/followup_queue.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers each request from [reply] and keeps what was asked.
class FakeGate implements HttpClientAdapter {
  final List<RequestOptions> asked = [];
  final List<Object?> bodies = [];
  final (int, Object) Function(RequestOptions) reply;

  FakeGate(this.reply);

  @override
  Future<ResponseBody> fetch(
      RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    bodies.add(options.data);
    final (status, body) = reply(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

CopilotService serviceWith(FakeGate gate) {
  final dio = Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate;
  return CopilotService(dio: dio, token: () async => 'doctor-token');
}

const noteJson = {
  'structured': true,
  'soap': {'subjective': 'Knee pain for two weeks.', 'objective': '', 'assessment': 'Sandhigata Vata.', 'plan': ''},
  'medicines': [
    {
      'spoken': 'Ashwagandha',
      'formulary_name': 'AyurEze Ashwagandha Capsules 60',
      'confidence': 0.97,
      'dose': '1 capsule',
      'timing': 'twice daily',
      'frequency': 'twice_daily',
      'food': 'after',
      'duration_days': 30,
      'flags': [],
    },
    {
      'spoken': 'Sitopaladi churna',
      'formulary_name': null,
      'confidence': 0.3,
      'dose': '3 g',
      'frequency': 'twice_daily',
      'food': '',
      'duration_days': null,
      'flags': ['not_in_formulary'],
    },
    {
      'spoken': 'Triphala',
      'formulary_name': 'AyurEze Triphala Churna 100g',
      'confidence': 0.9,
      'dose': '',
      'frequency': '',
      'food': '',
      'duration_days': null,
      'flags': ['dose_not_heard'],
    },
  ],
  'dropped': 1,
  'transcript': 'Ashwagandha 1 capsule twice daily after food for 30 days...',
  'note': 'Draft from your dictation.',
};

final formulary = [
  {
    'title': 'AyurEze Ashwagandha Capsules 60',
    'variants': [
      {'id': 111, 'price': '450'}
    ]
  },
  {'medicine_name': 'AyurEze Triphala Churna 100g', 'shopify_variant_id': 222, 'price': '120'},
  {
    'title': 'Brahmi Syrup 200ml',
    'variants': [
      {'id': 333}
    ]
  },
];

void main() {
  test('the patient for the gate: the visit phone, else the user id', () {
    expect(copilotPatientRef(phone: '+91 98765-43210', userId: 5), '9876543210');
    expect(copilotPatientRef(phone: '12', userId: 5), '5');
    expect(copilotPatientRef(phone: null, userId: null), isNull);
  });

  test('brief, note and follow-ups are read whatever is missing', () {
    final brief = CopilotBrief.fromJson({
      'bullets': ['Swastu alert: urgent help', '', 'Blood sugar 230 mg/dL', 5],
      'source': 'model',
      'since': '2026-10-20',
      'flagged': ['Blood sugar'],
    });
    expect(brief.bullets, ['Swastu alert: urgent help', 'Blood sugar 230 mg/dL']);
    expect(brief.source, 'model');
    expect(CopilotBrief.fromJson(null).isEmpty, isTrue);

    final note = NoteDraft.fromJson(noteJson);
    expect(note.diagnosis, 'Sandhigata Vata.');
    expect(note.medicines.length, 3);
    expect(note.medicines[0].include, isTrue);
    expect(note.medicines[1].include, isFalse); // not in the formulary: never ticked
    expect(note.medicines[1].warnings, contains('Not in formulary'));
    expect(note.medicines[2].warnings, contains('Dose not heard: please fill in'));

    final rows = FollowupPatient.listFrom({
      'patients': [
        {
          'patient': '9876543210',
          'appointment_id': 21,
          'name': 'Asha Rao',
          'phone': '9876543210',
          'reasons': [
            {'kind': 'emergency', 'label': 'Opened urgent help'},
            {'kind': 'missed_doses', 'label': 'Missed doses'},
          ],
        },
        {'nonsense': true},
      ]
    });
    expect(rows.single.reasons, ['Opened urgent help', 'Missed doses']);
    expect(rows.single.urgent, isTrue);
  });

  test('only formulary items go to the prescription, with nothing made up', () {
    final note = NoteDraft.fromJson(noteJson);
    note.medicines[1].include = true; // even if ticked, an unknown name is never carried
    final items = prescriptionItemsFromDraft(note.medicines, formulary);
    expect(items.map((m) => m['medicine_name']), ['AyurEze Ashwagandha Capsules 60', 'AyurEze Triphala Churna 100g']);
    final ash = items[0];
    expect(ash['shopify_variant_id'], 111);
    expect(ash['dosage'], '1 capsule');
    expect(ash['frequency'], 'twice_daily');
    expect(ash['timing'], 'After Food');
    expect(ash['duration_days'], 30);
    expect(prescriptionMissing(ash), ['route', 'Anupana']); // never in a draft: the doctor chooses them
    final tri = items[1];
    expect(tri['shopify_variant_id'], 222);
    expect(tri['dosage'], '');
    expect(tri['duration_days'], isNull);
    expect(prescriptionMissing(tri), ['dose', 'how often', 'duration', 'before/after food', 'route', 'Anupana']);
  });

  test('the service asks the gate as the doctor and shows its refusals', () async {
    final gate = FakeGate((o) {
      if (o.path.endsWith('/brief')) {
        return (
          200,
          {
            'bullets': ['Blood sugar 230 mg/dL'],
            'source': 'rules'
          }
        );
      }
      if (o.path.endsWith('/note')) return (200, noteJson);
      return (403, {'detail': 'Only doctors can use the co-pilot.'});
    });
    final service = serviceWith(gate);
    final brief = await service.brief('9876543210', refresh: true);
    expect(brief.bullets.single, 'Blood sugar 230 mg/dL');
    expect(gate.asked.last.path, 'api/v1/doctor/patients/9876543210/brief');
    expect(gate.asked.last.queryParameters, {'refresh': '1'});
    expect(gate.asked.last.headers['Authorization'], 'Bearer doctor-token');
    await service.draftNote('9876543210', 'Ashwagandha twice daily', ['A', 'B'], language: 'hi');
    expect(gate.bodies.last, {
      'transcript': 'Ashwagandha twice daily',
      'formulary': ['A', 'B'],
      'language': 'hi'
    });
    await expectLater(service.followups(),
        throwsA(isA<CopilotException>().having((e) => e.message, 'message', 'Only doctors can use the co-pilot.')));
  });

  testWidgets('the brief card shows the bullets, alerts first', (tester) async {
    String? asked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          PreVisitBriefCard(
            patient: '9876543210',
            load: (p, {bool refresh = false}) async {
              asked = p;
              return const CopilotBrief(
                  ['Swastu alert: the patient opened urgent help (9 Nov)', 'Doses: 18 of 24 taken'],
                  source: 'model', since: '2026-10-20');
            },
          ),
          const PreVisitBriefCard(patient: null),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(asked, '9876543210');
    expect(find.text('Since last visit (20 Oct)'), findsOneWidget);
    expect(find.text('Swastu alert: the patient opened urgent help (9 Nov)'), findsOneWidget);
    expect(find.textContaining('no diagnosis'), findsOneWidget);
  });

  testWidgets('the follow-up queue lists patients with reasons and opens them', (tester) async {
    FollowupPatient? opened;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          FollowupQueueCard(
            load: () async => const [
              FollowupPatient(
                  patient: '9876543210',
                  appointmentId: 21,
                  name: 'Asha Rao',
                  phone: '9876543210',
                  reasons: ['Opened urgent help', 'Missed doses'],
                  reasonKinds: ['emergency', 'missed_doses']),
            ],
            onOpen: (p) => opened = p,
            onContact: (_) {},
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Patients who may need you'), findsOneWidget);
    expect(find.text('Opened urgent help'), findsOneWidget);
    expect(find.text('Message/Call'), findsOneWidget);
    await tester.tap(find.text('Open'));
    expect(opened?.appointmentId, 21);
  });

  testWidgets('dictate, review and open the prescription pre-filled; nothing is sent', (tester) async {
    final dir = Directory.systemTemp.createTempSync('notes');
    final gate = FakeGate((o) {
      if (o.path.endsWith('transcribe-chat')) return (200, {'raw_transcript': 'Ashwagandha 1 capsule twice daily'});
      if (o.path.endsWith('/note')) return (200, noteJson);
      return (404, {'detail': 'no'});
    });
    List<Map<String, dynamic>>? opened;
    String? diagnosis;
    await tester.pumpWidget(MaterialApp(
      home: DictateNotesScreen(
        patient: '9876543210',
        patientId: '1',
        patientName: 'Asha Rao',
        service: serviceWith(gate),
        recorder: () => FakeRecorder(dir),
        formulary: () async => formulary,
        openPrescription: (context, items, d) {
          opened = items;
          diagnosis = d;
        },
      ),
    ));
    await tester.tap(find.byKey(const Key('dictate')));
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('dictate')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Ashwagandha 1 capsule twice daily'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('draft')));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Draft: check every field'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('1 name was not in your dictation'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.scrollUntilVisible(find.text('Not in formulary'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Not in formulary'), findsOneWidget);
    // the formulary names went to the gate with the transcript
    expect((gate.bodies.last as Map)['formulary'],
        ['AyurEze Ashwagandha Capsules 60', 'AyurEze Triphala Churna 100g', 'Brahmi Syrup 200ml']);
    await tester.scrollUntilVisible(find.byKey(const Key('open-prescription')), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byKey(const Key('open-prescription')));
    expect(opened!.map((m) => m['medicine_name']), ['AyurEze Ashwagandha Capsules 60', 'AyurEze Triphala Churna 100g']);
    expect(diagnosis, 'Sandhigata Vata.');
    expect(gate.asked.where((o) => o.path.contains('prescription')), isEmpty);
    dir.deleteSync(recursive: true);
  });

  testWidgets('the prescription opens with the dictated items and asks for what was not said', (tester) async {
    final note = NoteDraft.fromJson(noteJson);
    final items = prescriptionItemsFromDraft(note.medicines, formulary);
    await tester.pumpWidget(MaterialApp(
      home: PrescriptionScreen(
        patientId: '1',
        patientName: 'Asha Rao',
        astraFillData: const {
          'extracted_symptoms': ['knee pain']
        },
        initialMedicines: items,
        initialDiagnosis: 'Sandhigata Vata.',
      ),
    ));
    await tester.pump();
    expect(find.text('Sandhigata Vata.'), findsOneWidget); // the intake never overwrites it
    expect(find.text('AyurEze Ashwagandha Capsules 60'), findsOneWidget);
    expect(find.text('Needed: dose, how often, duration, before/after food, route, Anupana'), findsOneWidget);
    expect(find.byKey(const Key('rx-ai-row-0')), findsOneWidget); // dictated rows are labelled AI drafts
  });

  group('medicine check', () {
    const medicinesJson = {
      'other': ['Warfarin', 'Crocin', ''],
      'flags': [
        {
          'a': 'Warfarin',
          'b': 'Haridra Khand',
          'kind': 'interaction',
          'severity': 'high',
          'reason': 'Turmeric in medicine or supplement amounts may add to the blood-thinning effect.',
          'day': '12 Nov',
          'reviewed': false,
        },
        {'a': 'Crocin', 'b': 'Dolo 650', 'kind': 'duplicate', 'severity': 'moderate', 'reason': 'Both contain paracetamol.'},
        {'a': 5},
      ],
      'pending': 2,
    };

    test('the brief carries the other medicines and flagged pairs', () {
      final brief = CopilotBrief.fromJson({
        'bullets': ['Blood sugar 230 mg/dL'],
        'medicines': medicinesJson,
      });
      final meds = brief.medicines;
      expect(meds.other, ['Warfarin', 'Crocin']);
      expect(meds.flags.length, 2);
      expect(meds.flags.first.high, isTrue);
      expect(meds.flags.last.kind, 'duplicate');
      expect(meds.pending, 2);
      expect(CopilotBrief.fromJson({'bullets': []}).medicines.isEmpty, isTrue);
    });

    test('mark reviewed goes to the gate as the doctor', () async {
      final gate = FakeGate((o) => (
            200,
            {
              'reviewed': 1,
              'medicines': {...medicinesJson, 'pending': 0}
            }
          ));
      final meds = await serviceWith(gate).markMedicinesReviewed('9876543210');
      expect(gate.asked.single.method, 'POST');
      expect(gate.asked.single.path, 'api/v1/doctor/patients/9876543210/medicines/reviewed');
      expect(gate.asked.single.headers['Authorization'], 'Bearer doctor-token');
      expect(meds.pending, 0);
    });

    testWidgets('the brief shows the medicines and the doctor marks them reviewed', (tester) async {
      String? marked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            PreVisitBriefCard(
              patient: '9876543210',
              load: (p, {bool refresh = false}) async => CopilotBrief.fromJson({
                'bullets': ['Medicine check flagged (high): Warfarin + Haridra Khand'],
                'medicines': medicinesJson,
              }),
              markReviewed: (p) async {
                marked = p;
                return PatientMedicines.fromJson({...medicinesJson, 'pending': 0});
              },
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Also takes: Warfarin, Crocin'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.textContaining('Warfarin + Haridra Khand: Turmeric'), findsOneWidget);
      expect(find.textContaining('(same ingredient)'), findsOneWidget);
      await tester.tap(find.text('Mark reviewed'));
      await tester.pumpAndSettle();
      expect(marked, '9876543210');
      expect(find.text('Mark reviewed'), findsNothing);
      expect(find.textContaining('Your doctor reviewed this'), findsOneWidget);
    });

    testWidgets('the follow-up queue shows a flagged medicine check', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            FollowupQueueCard(
              load: () async => FollowupPatient.listFrom({
                'patients': [
                  {
                    'patient': '9876543210',
                    'appointment_id': 21,
                    'name': 'Asha Rao',
                    'reasons': [
                      {'kind': 'medicine_check', 'label': 'Medicine check flagged'},
                    ],
                  }
                ]
              }),
              onOpen: (_) {},
              onContact: (_) {},
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Medicine check flagged'), findsOneWidget);
      final chip = tester.widget<Chip>(find.widgetWithText(Chip, 'Medicine check flagged'));
      expect(chip.backgroundColor, isNot(Colors.white));
    });
  });

  group("patient's notes for the visit", () {
    final notesJson = [
      {'id': 2, 'text': 'Sleeping better', 'day': '18 Nov', 'appointment_id': '21', 'seen': false},
      {'id': 1, 'text': 'Acidity after the churna', 'day': '17 Nov', 'appointment_id': '21', 'seen': false},
    ];

    test('the brief reads the notes, and marking them seen posts for the patient', () async {
      final brief = CopilotBrief.fromJson({
        'bullets': ['Doses: 18 of 24 taken'],
        'visit_notes': [
          ...notesJson,
          {'text': '   '},
          'junk',
        ],
      });
      expect(brief.visitNotes.map((n) => n.text), ['Sleeping better', 'Acidity after the churna']);
      expect(brief.visitNotes.first.day, '18 Nov');
      expect(brief.visitNotes.first.appointmentId, '21');
      expect(CopilotBrief.fromJson({'bullets': []}).visitNotes, isEmpty);

      final gate = FakeGate((o) => (
            200,
            {
              'seen': 2,
              'visit_notes': [for (final n in notesJson) {...n, 'seen': true}]
            }
          ));
      final notes = await serviceWith(gate).markVisitNotesSeen('9876543210');
      expect(gate.asked.single.method, 'POST');
      expect(gate.asked.single.path, 'api/v1/doctor/patients/9876543210/visit-notes/seen');
      expect(gate.asked.single.headers['Authorization'], 'Bearer doctor-token');
      expect(notes.every((n) => n.seen), isTrue);
    });

    testWidgets('the brief card shows the notes, newest first, and the doctor marks them seen', (tester) async {
      String? marked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ListView(children: [
            PreVisitBriefCard(
              patient: '9876543210',
              load: (p, {bool refresh = false}) async => CopilotBrief.fromJson({
                'bullets': ['Doses: 18 of 24 taken'],
                'visit_notes': notesJson,
              }),
              markNotesSeen: (p) async {
                marked = p;
                return VisitNote.listFrom([for (final n in notesJson) {...n, 'seen': true}]);
              },
            ),
          ]),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text("Patient's notes for this visit"), findsOneWidget);
      final first = tester.getTopLeft(find.textContaining('Sleeping better')).dy;
      final second = tester.getTopLeft(find.textContaining('Acidity after the churna')).dy;
      expect(first, lessThan(second));
      expect(find.textContaining('(18 Nov)'), findsOneWidget);
      expect(find.textContaining('· seen'), findsNothing);
      await tester.tap(find.text('Mark seen'));
      await tester.pumpAndSettle();
      expect(marked, '9876543210');
      expect(find.text('Mark seen'), findsNothing);
      expect(find.textContaining('· seen'), findsNWidgets(2));
    });

    testWidgets('no notes, no section', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PreVisitBriefCard(
            patient: '9876543210',
            load: (p, {bool refresh = false}) async => const CopilotBrief(['Doses: 18 of 24 taken']),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text("Patient's notes for this visit"), findsNothing);
    });
  });

  group("Phase C1: the patient's Swastu intake", () {
    final intakeJson = {
      'id': 3,
      'appointment_id': '21',
      'day': '10 Dec',
      'language': 'ta',
      'ai_prepared': true,
      'patient_reported': [
        {'key': 'concern', 'question': 'What is the main health concern?', 'answer': '<b>Knee</b> pain', 'skipped': false},
        {'key': 'allergies', 'question': 'Any allergies?', 'answer': '', 'skipped': true},
        {'key': 'conditions', 'question': 'Long-term conditions?', 'answer': 'சர்க்கரை நோய்', 'skipped': false},
      ],
      'swastu_notes': ['Skipped: allergies', 'Answered in Tamil'],
    };

    Widget card(Map<String, dynamic> brief) => MaterialApp(
          home: Scaffold(
            body: ListView(children: [
              PreVisitBriefCard(
                patient: '9876543210',
                load: (p, {bool refresh = false}) async => CopilotBrief.fromJson(brief),
              ),
            ]),
          ),
        );

    test('the brief reads the intake; none or broken is no intake', () {
      final i = CopilotBrief.fromJson({'bullets': [], 'intake': intakeJson}).intake!;
      expect(i.reported.map((a) => a.answer), ['<b>Knee</b> pain', '', 'சர்க்கரை நோய்']);
      expect(i.reported[1].skipped, isTrue);
      expect(i.swastuNotes, ['Skipped: allergies', 'Answered in Tamil']);
      expect(i.appointmentId, '21');
      expect(CopilotBrief.fromJson({'bullets': []}).intake, isNull);
      expect(CopilotBrief.fromJson({'bullets': [], 'intake': 'junk'}).intake, isNull);
      expect(CopilotBrief.fromJson({'bullets': [], 'intake': {'patient_reported': []}}).intake, isNull);
      final dirty = PatientIntake.fromJson({
        'patient_reported': [
          {'question': 'Q', 'answer': 'a\u0000b\nc'}
        ]
      })!;
      expect(dirty.reported.single.answer, 'a b c');
    });

    testWidgets('two separate sections: the patient\'s words as plain text, Swastu notes marked AI-prepared',
        (tester) async {
      await tester.pumpWidget(card({'bullets': ['Doses: 18 of 24 taken'], 'intake': intakeJson}));
      await tester.pumpAndSettle();
      expect(find.text('Before-visit answers (Swastu intake)'), findsOneWidget);
      final reported = find.byKey(const ValueKey('brief-intake-reported'));
      final notes = find.byKey(const ValueKey('brief-intake-notes'));
      expect(find.descendant(of: reported, matching: find.text('Patient reported (their own words)')), findsOneWidget);
      // verbatim, never interpreted as markup
      expect(find.descendant(of: reported, matching: find.text('<b>Knee</b> pain')), findsOneWidget);
      expect(find.descendant(of: reported, matching: find.text('சர்க்கரை நோய்')), findsOneWidget);
      expect(find.descendant(of: reported, matching: find.text('Skipped')), findsOneWidget);
      expect(find.descendant(of: reported, matching: find.textContaining('Answered in Tamil')), findsNothing);
      expect(find.descendant(of: notes, matching: find.text('Swastu notes')), findsOneWidget);
      expect(find.descendant(of: notes, matching: find.text('AI-prepared, check with the patient. Not a diagnosis.')),
          findsOneWidget);
      expect(find.descendant(of: notes, matching: find.text('• Answered in Tamil')), findsOneWidget);
      expect(find.descendant(of: notes, matching: find.textContaining('Knee')), findsNothing);
      expect(find.text('Confirmed by the patient on 10 Dec for this booking'), findsOneWidget);
    });

    testWidgets('no intake from the gate (flag off, or not this doctor\'s booking): nothing shown', (tester) async {
      await tester.pumpWidget(card({'bullets': ['Doses: 18 of 24 taken']}));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('brief-intake')), findsNothing);
      expect(find.text('Swastu notes'), findsNothing);
    });

    testWidgets('readable at the largest text size', (tester) async {
      await tester.pumpWidget(MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
          child: card({'bullets': [], 'intake': intakeJson})));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('brief-intake')), findsOneWidget);
    });
  });
}

class FakeRecorder implements NoteRecorder {
  final Directory dir;
  FakeRecorder(this.dir);

  @override
  Future<bool> start() async => true;

  @override
  Future<File?> stop() async {
    final f = File('${dir.path}/n.wav')..writeAsBytesSync([1, 2, 3, 4]);
    return f;
  }

  @override
  Future<void> dispose() async {}
}
