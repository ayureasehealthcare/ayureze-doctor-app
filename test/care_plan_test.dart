import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/screens/copilot/care_plan_screen.dart';
import 'package:doctro/services/care_plan_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Answers each request from [reply] and keeps what was asked.
class FakeGate implements HttpClientAdapter {
  final List<RequestOptions> asked = [];
  final (int, Object) Function(RequestOptions) reply;
  FakeGate(this.reply);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    final (status, body) = reply(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

CarePlanService serviceWith(FakeGate gate) => CarePlanService(
    dio: Dio(BaseOptions(baseUrl: 'https://gate.test/'))
      ..httpClientAdapter = gate,
    token: () async => 'doctor-token');

String day(DateTime d) => d.toIso8601String().substring(0, 10);

Map<String, dynamic> stored(
    {int id = 5, int? version, String status = 'draft', bool ai = false}) {
  final t = DateTime.now();
  return {
    'id': id,
    'version': version,
    'status': status,
    'doctor_name': 'Dr. Meena Rao',
    'approved_on': version == null ? null : day(t),
    'fingerprint': 'fp-$id',
    'ai_draft': ai,
    'instructions': 'Light dinner.',
    'medicines': [
      {
        'name': 'Triphala churna',
        'dose': '1 tsp',
        'frequency': 'once a day',
        'timing': 'night',
        'anupana': 'warm water'
      }
    ],
    'pathya': ['Warm water'],
    'apathya': ['Curd at night'],
    'activity': [],
    'warning_signs': ['Black stools'],
    'monitoring': [],
    'effective_from': day(t),
    'effective_to': day(t.add(const Duration(days: 30))),
    'follow_up': null,
  };
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  group('the plan content', () {
    test(
        'prefilled from the prescription sent, keeping the current plan\'s guidance',
        () {
      final base = CarePlanContent.fromJson(stored());
      final c = carePlanPrefill(
          prescription: [
            {
              'medicine_name': 'Ashwagandha Capsules',
              'dosage': '1 capsule',
              'frequency': 'twice_daily',
              'timing': 'After Food',
              'duration_days': 30,
              'instructions': 'with milk'
            },
            {'medicine_name': 'Ashwagandha Capsules', 'dosage': '2'},
          ],
          aiNote: 'Review in 4 weeks.',
          base: base,
          today: DateTime(2026, 11, 29));
      expect(c.medicines.single.name, 'Ashwagandha Capsules');
      expect(c.medicines.single.frequency, 'twice daily');
      expect(c.medicines.single.notes, 'with milk');
      expect(c.pathya, ['Warm water']);
      expect(c.instructions, 'Light dinner.\n\nReview in 4 weeks.');
      expect(c.effectiveTo, DateTime(2026, 12, 28)); // the longest course
    });

    test('problems are named before anything is sent', () {
      final t = DateTime(2026, 11, 29);
      expect(CarePlanContent(effectiveFrom: t, effectiveTo: t).problem(),
          'The plan is empty.');
      expect(
          CarePlanContent(
                  medicines: const [PlanMedicine('')],
                  effectiveFrom: t,
                  effectiveTo: t)
              .problem(),
          'Each medicine needs a name.');
      expect(
          CarePlanContent(
                  pathya: const ['x'],
                  effectiveFrom: t,
                  effectiveTo: t.subtract(const Duration(days: 1)))
              .problem(),
          isNotNull);
      final ok = CarePlanContent(
          pathya: const ['x'],
          effectiveFrom: t,
          effectiveTo: t.add(const Duration(days: 3)));
      expect(ok.problem(), isNull);
      expect(ok.toJson()['effective_to'], '2026-12-02');
    });
  });

  group('the gate', () {
    test('approve quotes the exact fingerprint with an explicit confirmation',
        () async {
      final gate = FakeGate((o) => o.path.endsWith('/draft')
          ? (200, {'draft': stored()})
          : (200, {'plan': stored(version: 1, status: 'approved')}));
      final s = serviceWith(gate);
      final draft = await s.saveDraft(
          '9876543210', CarePlanContent.fromJson(stored()),
          appointmentId: '21', prescriptionId: 'PRES-1', aiDraft: true);
      final plan = await s.approve('9876543210', draft);
      expect(plan.version, 1);
      final sent = gate.asked[0].data as Map;
      expect(gate.asked[0].path,
          'api/v1/doctor/patients/9876543210/care-plan/draft');
      expect(sent['ai_draft'], isTrue);
      expect(sent['prescription_id'], 'PRES-1');
      expect(gate.asked[1].path,
          'api/v1/doctor/patients/9876543210/care-plan/5/approve');
      expect(gate.asked[1].data, {'confirm': 'approve', 'fingerprint': 'fp-5'});
      expect(gate.asked[1].headers['Authorization'], 'Bearer doctor-token');
    });

    test('refusals reach the doctor in the gate\'s words', () async {
      final s = serviceWith(FakeGate((o) => (
            403,
            {
              'detail':
                  'You can see this only for patients with a visit with you.'
            }
          )));
      expect(() => s.view('9876543210'),
          throwsA(predicate((e) => '$e'.contains('visit with you'))));
      final stale = serviceWith(FakeGate(
          (o) => (409, {'detail': 'The plan changed since you reviewed it.'})));
      expect(() => stale.approve('1', StoredCarePlan.fromJson(stored())!),
          throwsA(predicate((e) => '$e'.contains('changed since'))));
    });

    test('mark reviewed posts to the gate and reads its count and view',
        () async {
      final gate = FakeGate((o) => (
            200,
            {
              'reviewed': 2,
              'current': stored(id: 9, version: 2, status: 'approved'),
              'history': [],
              'conflicts': []
            }
          ));
      final r = await serviceWith(gate).conflictsReviewed('9876543210');
      expect(gate.asked.single.method, 'POST');
      expect(gate.asked.single.path,
          'api/v1/doctor/patients/9876543210/care-plan/conflicts/reviewed');
      expect(gate.asked.single.headers['Authorization'], 'Bearer doctor-token');
      expect(r.reviewed, 2);
      expect(r.view.current!.version, 2);
      expect(r.view.conflicts, isEmpty);
    });

    test('the view: current, draft, versions with audit, open conflicts', () {
      final v = CarePlanView.fromJson({
        'current': stored(id: 9, version: 2, status: 'approved'),
        'draft': stored(id: 11, ai: true),
        'history': [
          {
            ...stored(id: 9, version: 2, status: 'approved'),
            'audit': [
              {'action': 'approved', 'detail': 'version 2', 'at': 1}
            ]
          },
          {
            'id': 4,
            'version': 1,
            'status': 'superseded',
            'doctor_name': 'Dr. Meena Rao',
            'audit': []
          },
        ],
        'conflicts': [
          {
            'medicine': 'Triphala churna',
            'plan_says': '1 tsp',
            'prescription_says': '2 tablets'
          }
        ],
      });
      expect(v.current!.version, 2);
      expect(v.draft!.aiDraft, isTrue);
      expect(v.history.map((h) => h.status), ['approved', 'superseded']);
      expect(v.history.first.audit.single.action, 'approved');
      expect(v.conflicts.single.prescriptionSays, '2 tablets');
    });

    test('conflict status, reviewer and resolved list come from the gate', () {
      final v = CarePlanView.fromJson({
        'current': stored(id: 9, version: 2, status: 'approved'),
        'history': [],
        'conflicts': [
          {'id': 1, 'medicine': 'A', 'status': 'open'},
          {
            'id': 2,
            'medicine': 'B',
            'status': 'reviewed_unresolved',
            'reviewed_at': 1700000000,
            'reviewed_by': 'Dr. Meena Rao'
          },
          {'id': 3, 'medicine': 'C'},
          {'id': 4, 'medicine': 'D', 'status': 'something-new'},
        ],
        'resolved_conflicts': [
          {'id': 5, 'medicine': 'E'}
        ],
      });
      expect(v.openConflicts.map((c) => c.id), [1, 3, 4]);
      expect(v.reviewedConflicts.single.id, 2);
      expect(v.reviewedConflicts.single.reviewedBy, 'Dr. Meena Rao');
      expect(v.reviewedConflicts.single.reviewedAt, isNotNull);
      expect(v.resolvedConflicts.single.status, PlanConflict.resolved);
    });

    test('mark reviewed sends the ids it was given', () async {
      final gate = FakeGate((o) => (200, {'reviewed': 1, 'conflicts': []}));
      await serviceWith(gate).conflictsReviewed('9876543210', ids: [1, 2]);
      expect(gate.asked.single.data, {
        'ids': [1, 2]
      });
    });
  });

  group('on screen', () {
    Future<FakeGate> open(WidgetTester tester,
        {String aiNote = '',
        Map<String, dynamic>? current,
        List<Map<String, dynamic>> conflicts = const [],
        bool oldGate = false}) async {
      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final gate = FakeGate((o) {
        if (o.path.endsWith('/draft')) {
          return (200, {'draft': stored(ai: aiNote.isNotEmpty)});
        }
        if (o.path.endsWith('/approve')) {
          return (200, {'plan': stored(version: 1, status: 'approved')});
        }
        if (o.path.endsWith('/withdraw')) {
          return (200, {'plan': stored(version: 1, status: 'withdrawn')});
        }
        if (o.path.endsWith('/conflicts/reviewed')) {
          final ids = ((o.data as Map?)?['ids'] as List?)?.cast<int>();
          var n = conflicts.length;
          if (!oldGate) {
            n = 0;
            conflicts = [
              for (final c in conflicts)
                if (ids == null || ids.contains(c['id']))
                  {
                    ...c,
                    'status': 'reviewed_unresolved',
                    'reviewed_at': 1,
                    'reviewed_by': 'Dr. Meena Rao'
                  }
                else
                  c
            ];
            n = conflicts
                .where((c) => c['status'] == 'reviewed_unresolved')
                .length;
          }
          return (
            200,
            {
              'reviewed': n,
              'current': current,
              'draft': null,
              'history': [],
              'conflicts': conflicts
            }
          );
        }
        return (
          200,
          {
            'current': current,
            'draft': null,
            'history': [],
            'conflicts': conflicts
          }
        );
      });
      await tester.pumpWidget(MaterialApp(
          home: CarePlanScreen(
              patient: '9876543210',
              patientName: 'Asha Rao',
              prescription: const [
                {
                  'medicine_name': 'Triphala churna',
                  'dosage': '1 tsp',
                  'frequency': 'once a day'
                }
              ],
              prescriptionId: 'PRES-1',
              aiNote: aiNote,
              service: serviceWith(gate))));
      await tester.pumpAndSettle();
      return gate;
    }

    testWidgets('an AI draft is labelled; approve needs the review tick',
        (tester) async {
      final gate = await open(tester, aiNote: 'Warm water; light dinner.');
      expect(find.byKey(const ValueKey('care-plan-ai-banner')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('care-plan-approve')));
      await tester.pumpAndSettle();
      expect(gate.asked.where((o) => o.path.endsWith('/draft')),
          hasLength(1)); // saved first
      final approve = find.byKey(const ValueKey('care-plan-approve-confirm'));
      expect(tester.widget<FilledButton>(approve).onPressed,
          isNull); // not until ticked
      expect(gate.asked.where((o) => o.path.endsWith('/approve')), isEmpty);
      await tester.tap(find.byKey(const ValueKey('care-plan-reviewed')));
      await tester.pump();
      await tester.tap(approve);
      await tester.pumpAndSettle();
      final sent = gate.asked.where((o) => o.path.endsWith('/approve')).single;
      expect(sent.data, {'confirm': 'approve', 'fingerprint': 'fp-5'});
    });

    testWidgets('cancelling the review approves nothing', (tester) async {
      final gate = await open(tester);
      expect(find.byKey(const ValueKey('care-plan-ai-banner')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('care-plan-approve')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(gate.asked.where((o) => o.path.endsWith('/approve')), isEmpty);
    });

    testWidgets('withdrawing needs a reason', (tester) async {
      final gate = await open(tester,
          current: stored(id: 9, version: 1, status: 'approved'));
      await tester.tap(find.byKey(const ValueKey('care-plan-withdraw')));
      await tester.pumpAndSettle();
      final confirm = find.byKey(const ValueKey('care-plan-withdraw-confirm'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      await tester.enterText(
          find.byKey(const ValueKey('care-plan-withdraw-reason')),
          'Moved to hospital care');
      await tester.pump();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      final sent =
          gate.asked.where((o) => o.path.endsWith('/9/withdraw')).single;
      expect(sent.data,
          {'confirm': 'withdraw', 'reason': 'Moved to hospital care'});
    });

    testWidgets('conflicts are marked reviewed only after confirming',
        (tester) async {
      final gate = await open(tester,
          current: stored(id: 9, version: 1, status: 'approved'),
          conflicts: [
            {
              'id': 1,
              'medicine': 'Triphala churna',
              'plan_says': '1 tsp',
              'prescription_says': '2 tablets'
            }
          ]);
      expect(find.byKey(const ValueKey('care-plan-conflicts')), findsOneWidget);
      final mark = find.byKey(const ValueKey('care-plan-conflicts-reviewed'));
      await tester.tap(mark);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(gate.asked.where((o) => o.path.endsWith('/conflicts/reviewed')),
          isEmpty);
      await tester.tap(mark);
      await tester.pumpAndSettle();
      expect(find.textContaining('1 difference(s)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('care-plan-conflicts-confirm')));
      await tester.pumpAndSettle();
      expect(
          gate.asked
              .where((o) => o.path.endsWith('/conflicts/reviewed'))
              .single
              .method,
          'POST');
      // Reviewing fixes nothing: the difference stays, as reviewed but not
      // resolved, with no second "Mark reviewed".
      expect(find.byKey(const ValueKey('care-plan-conflicts')), findsOneWidget);
      expect(find.byKey(const ValueKey('care-plan-conflicts-reviewed-open')),
          findsOneWidget);
      expect(find.textContaining('Triphala churna'), findsWidgets);
      expect(mark, findsNothing);
      expect(find.text('Marked 1 difference(s) reviewed.'), findsOneWidget);
      expect(find.textContaining('does not change the patient'), findsOneWidget);

      final sent = gate.asked
          .where((o) => o.path.endsWith('/conflicts/reviewed'))
          .single;
      expect(sent.data, {
        'ids': [1]
      });

      // Opening the screen again: the gate's status, not a local note, says
      // reviewed.
      await tester.pumpWidget(const SizedBox());
      await open(tester,
          current: stored(id: 9, version: 1, status: 'approved'),
          conflicts: [
            {
              'id': 1,
              'medicine': 'Triphala churna',
              'plan_says': '1 tsp',
              'prescription_says': '2 tablets',
              'status': 'reviewed_unresolved',
              'reviewed_at': 1,
              'reviewed_by': 'Dr. Meena Rao'
            }
          ]);
      expect(find.byKey(const ValueKey('care-plan-conflicts-reviewed-open')),
          findsOneWidget);
      expect(mark, findsNothing);

      // "Update care plan" opens the plan editor.
      await tester.tap(find.byKey(const ValueKey('care-plan-conflicts-update')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('care-plan-editor')), findsOneWidget);

      // A new plan in effect (an edit): the reviewed difference is gone.
      await tester.pumpWidget(const SizedBox());
      await open(tester,
          current: stored(id: 10, version: 2, status: 'approved'));
      expect(find.byKey(const ValueKey('care-plan-conflicts')), findsNothing);
    });

    testWidgets('an old gate without status shows conflicts as open',
        (tester) async {
      final gate = await open(tester,
          current: stored(id: 9, version: 1, status: 'approved'),
          oldGate: true,
          conflicts: [
            {
              'medicine': 'Triphala churna',
              'plan_says': '1 tsp',
              'prescription_says': '2 tablets'
            }
          ]);
      expect(find.byKey(const ValueKey('care-plan-conflicts-reviewed-open')),
          findsNothing);
      final mark = find.byKey(const ValueKey('care-plan-conflicts-reviewed'));
      expect(mark, findsOneWidget);
      await tester.tap(mark);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('care-plan-conflicts-confirm')));
      await tester.pumpAndSettle();
      // No ids on the conflicts: nothing is sent, which the gate reads as all.
      expect(
          gate.asked
              .where((o) => o.path.endsWith('/conflicts/reviewed'))
              .single
              .data,
          isNull);
      // The old gate still reports them without status, so they stay open.
      expect(mark, findsOneWidget);
    });

    testWidgets(
        'after Smart Prescribe the care plan is offered, never started without a tap',
        (tester) async {
      var opened = false;
      await tester.pumpWidget(MaterialApp(
          home: Builder(
              builder: (context) => TextButton(
                  onPressed: () async {
                    await offerCarePlanAfterPrescription(context,
                        result: 'not a prescription',
                        patient: '1',
                        patientName: 'Asha');
                    if (!context.mounted) return;
                    await offerCarePlanAfterPrescription(context,
                        result:
                            const PrescriptionSent(prescriptionId: 'PRES-1'),
                        patient: '1',
                        patientName: 'Asha');
                    opened = true;
                  },
                  child: const Text('go')))));
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('care-plan-offer')),
          findsOneWidget); // only for a sent prescription
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
      expect(find.byType(CarePlanScreen), findsNothing);
    });
  });
}
