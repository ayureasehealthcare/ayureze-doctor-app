import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/screens/copilot/ayurveda_assessment_screen.dart';
import 'package:doctro/screens/copilot/care_plan_screen.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/services/care_plan_service.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/ayurveda_card.dart';
import 'package:doctro/widgets/copilot_brief.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

  Iterable<RequestOptions> posts(String end) =>
      asked.where((o) => o.method == 'POST' && o.path.endsWith(end));
}

Dio _dio(FakeGate gate) =>
    Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate;

AyurvedaService ayurvedaWith(FakeGate gate) =>
    AyurvedaService(dio: _dio(gate), token: () async => 'doctor-token');

Map<String, dynamic> confirmedRow(
        {int id = 3,
        int version = 1,
        String appointment = '18',
        String modality = 'in_person',
        Map<String, dynamic>? fields,
        List<String> shared = const []}) =>
    {
      'id': id,
      'version': version,
      'status': 'confirmed',
      'doctor_name': 'Dr. Meena Rao',
      'appointment_id': appointment,
      'modality': modality,
      'fingerprint': 'fp-$id',
      'confirmed_on': '2026-11-02',
      'fields': fields ??
          {
            'agni': {
              'value': 'manda',
              'note': '',
              'provenance': 'clinician_confirmed',
              'source': 'clinician',
              'not_assessed': null
            },
            'prakriti': {
              'value': 'vata_pitta',
              'note': '',
              'provenance': 'clinician_confirmed',
              'source': 'patient_app',
              'not_assessed': null
            },
          },
      'shared': shared,
      'dismissed': [],
      'audit': [
        {'at': 1764000000, 'role': 'doctor', 'action': 'confirmed', 'detail': 'version 1'}
      ],
    };

/// The gate as its code behaves: a view, a draft echoed back with a
/// fingerprint, a confirmed version.
FakeGate gateFor(
    {Map<String, dynamic>? suggestions,
    Map<String, dynamic>? draft,
    Map<String, dynamic>? current,
    List<Map<String, dynamic>> history = const [],
    Map<String, dynamic>? aiReply}) {
  late FakeGate gate;
  gate = FakeGate((o) {
    if (o.method == 'GET' && o.path.endsWith('/ayurveda')) {
      return (
        200,
        {
          'draft': draft,
          'current': current,
          'history': history,
          'suggestions': suggestions ?? {},
          'shareable': ['prakriti']
        }
      );
    }
    if (o.path.endsWith('/draft')) {
      final a = (o.data as Map)['assessment'] as Map;
      return (
        200,
        {
          'draft': {
            'id': 7,
            'version': null,
            'status': 'draft',
            'doctor_name': 'Dr. Meena Rao',
            'appointment_id': (o.data as Map)['appointment_id'],
            'modality': a['modality'],
            'fingerprint': 'fp-7',
            'fields': a['fields'],
            'shared': a['shared'],
            'dismissed': a['dismissed'],
          }
        }
      );
    }
    if (o.path.endsWith('/ai-draft')) {
      return (
        200,
        {
          'ai_suggestions': aiReply ?? {},
          'label': 'AI draft: check every finding before you accept it.'
        }
      );
    }
    if (o.path.endsWith('/confirm')) {
      return (200, {'assessment': confirmedRow(id: 7, appointment: '21')});
    }
    if (o.path.endsWith('/discard')) {
      return (200, {'assessment': {'id': 7, 'status': 'discarded'}});
    }
    return (404, {'detail': 'Not Found'});
  });
  return gate;
}

const prakritiSuggestion = {
  'prakriti': {
    'value': 'vata_pitta',
    'from': "Swastu's Prakriti questionnaire",
    'detail': 'Vata-Pitta (Vata 45%, Pitta 35%, Kapha 20%)',
    'at': 1764000000
  },
  'bp': {'value': '128/84', 'from': "patient's home reading", 'detail': ''},
  'nadi': {'value': 'vata', 'from': 'made up'}, // not self-assessable: ignored
};

Future<FakeGate> openScreen(WidgetTester tester,
    {String? type = 'clinic',
    Map<String, dynamic>? suggestions,
    Map<String, dynamic>? draft,
    Map<String, dynamic>? current,
    List<Map<String, dynamic>> history = const [],
    Map<String, Object> ai = const {},
    Map<String, dynamic>? aiReply,
    Size size = const Size(900, 5000),
    double scale = 1.0}) async {
  final gate = gateFor(
      suggestions: suggestions,
      draft: draft,
      current: current,
      history: history,
      aiReply: aiReply);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: AyurvedaAssessmentScreen(
        patient: '9876543210',
        patientName: 'Asha Rao',
        appointmentId: '21',
        appointmentType: type,
        aiSuggestions: ai,
        service: ayurvedaWith(gate),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return gate;
}

Future<void> openGroup(WidgetTester tester, String g) async {
  final toggle = find.byKey(ValueKey('ayur-group-toggle-$g'));
  await tester.scrollUntilVisible(toggle, 200,
      scrollable: find.descendant(
          of: find.byKey(const ValueKey('ayur-list')),
          matching: find.byType(Scrollable)).first);
  await tester.pumpAndSettle();
  await tester.tap(toggle);
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final f = find.byKey(ValueKey(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  group('the record', () {
    test('modality decides what can be assessed; nothing is filled in for it',
        () {
      expect(ayurvedaBlocked('nadi', Modality.inPerson), isFalse);
      expect(ayurvedaBlocked('nadi', Modality.video), isTrue);
      expect(ayurvedaBlocked('sparsha', Modality.video), isTrue);
      expect(ayurvedaBlocked('jihva', Modality.video), isFalse);
      expect(ayurvedaBlocked('jihva', Modality.phone), isTrue);
      expect(ayurvedaBlocked('agni', Modality.phone), isFalse);
      expect(Modality.fromAppointmentType('video'), Modality.video);
      expect(Modality.fromAppointmentType('clinic'), Modality.inPerson);
      expect(Modality.fromAppointmentType(null), isNull);
      final d = AssessmentDraft(modality: Modality.video, fields: {
        'nadi': const Finding(value: 'vata', provenance: Provenance.observed),
        'agni': const Finding(value: 'manda', provenance: Provenance.observed),
      });
      final j = d.toJson();
      expect((j['fields'] as Map).keys, ['agni']); // the gate records nadi as not assessed
    });

    test('self-assessments and AI suggestions start as labelled drafts only',
        () {
      final view = AyurvedaView.fromJson({'suggestions': prakritiSuggestion});
      expect(view.suggestions.keys.toSet(), {'prakriti', 'bp'});
      final d = assessmentStart(
          modality: Modality.inPerson,
          suggestions: view.suggestions,
          ai: const {
            'agni': 'manda',
            'nadi': 'vata', // an examination finding: never from AI
            'koshta': 'very hard', // not a choice: ignored
            'dosha': ['vata'],
          });
      expect(d.fields['prakriti']!.provenance, Provenance.selfAssessed);
      expect(d.fields['prakriti']!.source, 'patient_app');
      expect(d.fields['bp']!.provenance, Provenance.selfAssessed);
      expect(d.fields['agni']!.provenance, Provenance.aiDraft);
      expect(d.fields['dosha']!.values, ['vata']);
      expect(d.fields.containsKey('nadi'), isFalse);
      expect(d.fields.containsKey('koshta'), isFalse);
      expect(d.pending, ['prakriti', 'agni', 'dosha', 'bp']);
      // not over the doctor's finding, never one they rejected
      final again = assessmentStart(
          modality: Modality.inPerson,
          draft: StoredAssessment.fromJson({
            'id': 7,
            'status': 'draft',
            'modality': 'in_person',
            'fields': {
              'prakriti': {'value': 'kapha', 'provenance': 'clinician_observed'}
            },
            'dismissed': ['bp'],
          }),
          suggestions: view.suggestions);
      expect(again.fields['prakriti']!.text, 'kapha');
      expect(again.fields['prakriti']!.provenance, Provenance.observed);
      expect(again.fields.containsKey('bp'), isFalse);
    });

    test('nothing is sent as confirmed; editing a confirmed version re-opens it',
        () {
      final current = StoredAssessment.fromJson(confirmedRow())!;
      final d = assessmentStart(current: current);
      expect(d.modality, Modality.inPerson);
      expect(d.fields['agni']!.provenance, Provenance.observed);
      expect(d.fields['prakriti']!.source, 'patient_app');
      expect(jsonEncode(d.toJson()), isNot(contains('clinician_confirmed')));
      // not-assessed rows are written again by the gate for the modality
      final video = StoredAssessment.fromJson(confirmedRow(
          modality: 'video',
          fields: {
            'nadi': {'value': '', 'not_assessed': 'video'},
            'agni': {'value': 'sama', 'provenance': 'clinician_confirmed'}
          }))!;
      expect(assessmentStart(current: video).fields.keys, ['agni']);
    });

    test('accepting keeps where it came from; editing makes it the doctor\'s',
        () {
      const drafted = Finding(
          value: 'vata_pitta',
          provenance: Provenance.selfAssessed,
          source: 'patient_app');
      final ok = acceptFinding(drafted);
      expect((ok.provenance, ok.source), (Provenance.observed, 'patient_app'));
      final changed = editFinding('prakriti', drafted, 'kapha');
      expect((changed.provenance, changed.source),
          (Provenance.observed, 'clinician'));
      final same = editFinding('prakriti', drafted, 'vata_pitta');
      expect(same.source, 'patient_app');
      // on a video visit a measurement is the patient's reading out loud
      final bp = editFinding('bp', null, '130/85', modality: Modality.video);
      expect(bp.source, 'patient_reported');
      expect(editFinding('bp', null, '130/85', modality: Modality.inPerson).source,
          'clinician');
    });

    test('shared only with a finding; problems named before sending', () {
      expect(const AssessmentDraft().problem(), 'modality');
      expect(
          const AssessmentDraft(modality: Modality.phone).problem(), 'empty');
      final d = AssessmentDraft(modality: Modality.inPerson, fields: {
        'agni': const Finding(value: 'manda', provenance: Provenance.observed)
      }, shared: {
        'prakriti'
      });
      expect(d.problem(), isNull);
      expect(d.toJson()['shared'], isEmpty);
    });

    test('sharing is per finding: only values the doctor will confirm', () {
      const observed = Finding(value: 'manda', provenance: Provenance.observed);
      final d = AssessmentDraft(modality: Modality.video, fields: {
        'agni': observed,
        'koshta':
            const Finding(value: 'krura', provenance: Provenance.observed),
        'bp': const Finding(
            value: '130/85',
            provenance: Provenance.observed,
            source: 'patient_reported'),
        'prakriti': const Finding(
            value: 'vata',
            provenance: Provenance.selfAssessed,
            source: 'patient_app'),
        'ama': const Finding(
            value: 'mild', provenance: Provenance.aiDraft, source: 'ai'),
        'nidra': const Finding(
            note: 'wakes at 3 am', provenance: Provenance.observed),
        'mala': const Finding(notAssessed: 'not_done'),
        'nadi': observed, // can't be assessed on a video visit
      }, shared: {
        'bp',
        'agni',
        'prakriti',
        'ama',
        'nidra',
        'mala',
        'nadi',
        'vaya'
      });
      expect(d.shareable('agni'), isTrue);
      expect(d.shareable('koshta'), isTrue);
      for (final k in ['prakriti', 'ama', 'nidra', 'mala', 'nadi', 'vaya']) {
        expect(d.shareable(k), isFalse, reason: k);
      }
      // catalogue order; koshta was not switched on (off by default)
      expect(d.sharedList, ['agni', 'bp']);
      expect(d.toJson()['shared'], ['agni', 'bp']);
    });

    test('the confirm request carries the shared findings (none by default)',
        () async {
      final gate = gateFor();
      final service = ayurvedaWith(gate);
      final draft = StoredAssessment.fromJson(
          {'id': 7, 'status': 'draft', 'fingerprint': 'fp-7'})!;
      await service.confirm('9876543210', draft);
      await service.confirm('9876543210', draft, shared: ['bp', 'prakriti']);
      expect(gate.posts('/7/confirm').map((o) => o.data), [
        {'confirm': 'confirm_findings', 'fingerprint': 'fp-7', 'shared': []},
        {
          'confirm': 'confirm_findings',
          'fingerprint': 'fp-7',
          'shared': ['prakriti', 'bp']
        },
      ]);
    });

    test(
        'care plan hints and the brief carry only confirmed findings, labelled',
        () {
      final a = StoredAssessment.fromJson(confirmedRow())!;
      expect(ayurvedaCarePlanHints(a),
          ['Prakriti: Vata-Pitta', 'Agni: Manda (weak)']);
      expect(ayurvedaCarePlanHints(null), isEmpty);
      final brief = CopilotBrief.fromJson({
        'bullets': ['x'],
        'ayurveda': {
          'label': 'Clinician-confirmed Ayurveda findings',
          'doctor_name': 'Dr. Meena Rao',
          'confirmed_on': '2026-11-02',
          'lines': ['Agni: Manda', 'Not assessed (video): Nadi, Sparsha']
        }
      });
      expect(brief.ayurveda!.lines, hasLength(2));
      expect(CopilotBrief.fromJson({'bullets': []}).ayurveda, isNull);
    });
  });

  group('AI draft from the dictation', () {
    test('reads only string or string-list values from the gate', () {
      expect(
          aiDraftValues({
            'ai_suggestions': {
              'agni': {'value': 'manda', 'provenance': 'ai_draft'},
              'ahara': {'value': ['ushna', 'laghu']},
              'bad1': {'value': 3},
              'bad2': 'manda',
              'bad3': {'value': ''},
            }
          }),
          {
            'agni': 'manda',
            'ahara': ['ushna', 'laghu']
          });
      expect(aiDraftValues(null), isEmpty);
      expect(aiDraftValues({'ai_suggestions': []}), isEmpty);
    });

    test('never overwrites a finding, a rejection or what the visit cannot give',
        () {
      const draft = AssessmentDraft(
          modality: Modality.video,
          fields: {
            'agni': Finding(
                value: 'sama',
                provenance: Provenance.observed,
                source: 'clinician')
          },
          dismissed: {'koshta'});
      final r = withAiDraft(draft, const {
        'agni': 'manda', // the doctor's own finding stays
        'koshta': 'krura', // rejected before
        'nadi': 'vata', // not AI-draftable, and not on video
        'unknown_field': 'x',
      });
      expect(r.added, 0);
      expect(r.draft.fields['agni']!.value, 'sama');
      expect(r.draft.fields.containsKey('koshta'), isFalse);
      expect(r.draft.fields.containsKey('nadi'), isFalse);
    });
  });

  group('the screen', () {
    testWidgets(
        'a self-assessed Prakriti is a labelled draft; confirm waits for it, then for the tick',
        (tester) async {
      final gate = await openScreen(tester, suggestions: prakritiSuggestion);
      expect(find.byKey(const ValueKey('ayur-drafts-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-accept-prakriti')), findsOneWidget);
      expect(find.textContaining('Vata 45%'), findsOneWidget);
      // drafts not reviewed: nothing is sent
      await tapKey(tester, 'ayur-confirm');
      expect(find.textContaining('drafted findings first'), findsOneWidget);
      expect(gate.posts('/draft'), isEmpty);
      await tapKey(tester, 'ayur-accept-prakriti');
      await tapKey(tester, 'ayur-reject-bp');
      await tapKey(tester, 'ayur-confirm');
      final saved = gate.posts('/draft').single.data as Map;
      final a = saved['assessment'] as Map;
      expect(saved['appointment_id'], '21');
      expect(a['fields']['prakriti'],
          {'value': 'vata_pitta', 'note': '', 'provenance': 'clinician_observed', 'source': 'patient_app'});
      expect((a['fields'] as Map).containsKey('bp'), isFalse);
      expect(a['dismissed'], ['bp']);
      final confirm = find.byKey(const ValueKey('ayur-confirm-final'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(gate.posts('/confirm'), isEmpty);
      await tester.tap(find.byKey(const ValueKey('ayur-confirm-tick')));
      await tester.pump();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(gate.posts('/7/confirm').single.data,
          {'confirm': 'confirm_findings', 'fingerprint': 'fp-7', 'shared': []});
    });

    testWidgets('cancelling the confirmation confirms nothing', (tester) async {
      final gate = await openScreen(tester);
      await openGroup(tester, 'agni');
      await tapKey(tester, 'ayur-chip-agni-manda');
      await tapKey(tester, 'ayur-confirm');
      expect(find.text('I assessed these findings and confirm them.'),
          findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(gate.posts('/draft'), hasLength(1));
      expect(gate.posts('/confirm'), isEmpty);
    });

    testWidgets(
        'draft from my dictation: sent to the gate, shown as AI drafts, nothing saved',
        (tester) async {
      final gate = await openScreen(tester, aiReply: {
        'agni': {'value': 'manda', 'provenance': 'ai_draft', 'source': 'ai'}
      });
      await tapKey(tester, 'ayur-ai-draft');
      await tester.enterText(find.byKey(const ValueKey('ayur-ai-text')),
          'Appetite low for two weeks. Agni: manda.');
      await tapKey(tester, 'ayur-ai-go');
      final sent = gate.posts('/ai-draft').single;
      expect(sent.path, endsWith('/9876543210/ayurveda/ai-draft'));
      expect((sent.data as Map)['transcript'],
          'Appetite low for two weeks. Agni: manda.');
      expect(find.text('AI draft'), findsWidgets);
      expect(find.text('AI drafts added: 1. Check each one.'), findsOneWidget);
      // Nothing is saved or confirmed by the draft itself.
      expect(gate.posts('/draft'), isEmpty);
      expect(gate.posts('/confirm'), isEmpty);
    });

    testWidgets('a dictation with nothing to suggest says so', (tester) async {
      await openScreen(tester, aiReply: {});
      await tapKey(tester, 'ayur-ai-draft');
      await tester.enterText(
          find.byKey(const ValueKey('ayur-ai-text')), 'Patient is well.');
      await tapKey(tester, 'ayur-ai-go');
      expect(find.text('No findings to suggest from this dictation.'),
          findsOneWidget);
    });

    testWidgets('an AI draft is labelled and rejected without a trace in the record',
        (tester) async {
      final gate = await openScreen(tester, ai: const {'agni': 'tikshna'});
      expect(find.text('AI draft'), findsWidgets);
      await tapKey(tester, 'ayur-reject-agni');
      await tapKey(tester, 'ayur-chip-koshta-krura');
      await tapKey(tester, 'ayur-save');
      final a = (gate.posts('/draft').single.data as Map)['assessment'] as Map;
      expect((a['fields'] as Map).keys, ['koshta']);
      expect(a['dismissed'], ['agni']);
      expect(a['fields']['koshta']['source'], 'clinician');
    });

    testWidgets('a video visit shows Nadi and Sparsha as not assessed (video)',
        (tester) async {
      final gate = await openScreen(tester, type: 'video');
      await openGroup(tester, 'ashtavidha');
      expect(find.byKey(const ValueKey('ayur-na-nadi')), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-na-sparsha')), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-chip-nadi-vata')), findsNothing);
      expect(find.byKey(const ValueKey('ayur-chip-jihva-sama')), findsOneWidget);
      await openGroup(tester, 'vitals');
      expect(find.textContaining("patient's own reading"), findsWidgets);
      final bp = find.byKey(const ValueKey('ayur-input-bp'));
      await tester.ensureVisible(bp);
      await tester.enterText(bp, '130/85');
      await tapKey(tester, 'ayur-save');
      final a = (gate.posts('/draft').single.data as Map)['assessment'] as Map;
      expect(a['modality'], 'video');
      expect((a['fields'] as Map).containsKey('nadi'), isFalse);
      expect(a['fields']['bp']['source'], 'patient_reported');
    });

    testWidgets('switching to phone clears findings it cannot give and says so',
        (tester) async {
      final gate = await openScreen(tester);
      await openGroup(tester, 'ashtavidha');
      await tapKey(tester, 'ayur-chip-jihva-sama');
      await tapKey(tester, 'ayur-modality-phone');
      expect(find.textContaining('Cleared'), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-na-jihva')), findsOneWidget);
      await openGroup(tester, 'agni');
      await tapKey(tester, 'ayur-chip-agni-sama');
      await tapKey(tester, 'ayur-save');
      final a = (gate.posts('/draft').single.data as Map)['assessment'] as Map;
      expect((a['fields'] as Map).keys, ['agni']);
    });

    testWidgets('without a known modality or any finding nothing is saved',
        (tester) async {
      final gate = await openScreen(tester, type: null);
      await openGroup(tester, 'agni');
      await tapKey(tester, 'ayur-chip-agni-manda');
      await tapKey(tester, 'ayur-save');
      expect(find.text('Choose how the visit is happening first.'),
          findsOneWidget);
      await tapKey(tester, 'ayur-modality-in_person');
      await tapKey(tester, 'ayur-chip-agni-manda'); // off again: nothing left
      await tapKey(tester, 'ayur-save');
      expect(
          find.textContaining('Record at least one finding'), findsOneWidget);
      expect(gate.posts('/draft'), isEmpty);
    });

    testWidgets(
        'share with patient: a switch per confirmed finding, off by default, sent with the confirmation',
        (tester) async {
      final gate = await openScreen(tester,
          suggestions: prakritiSuggestion, ai: const {'agni': 'tikshna'});
      expect(find.byKey(const ValueKey('ayur-share-hint')), findsOneWidget);
      // a draft waiting for review has no switch
      expect(find.byKey(const ValueKey('ayur-share-prakriti')), findsNothing);
      // (the AI draft opened its group)
      expect(find.byKey(const ValueKey('ayur-accept-agni')), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-share-agni')), findsNothing);
      await tapKey(tester, 'ayur-accept-prakriti');
      await tapKey(tester, 'ayur-reject-agni');
      await tapKey(tester, 'ayur-reject-bp');
      await tapKey(tester, 'ayur-chip-koshta-krura');
      for (final k in ['prakriti', 'koshta']) {
        final share = find.byKey(ValueKey('ayur-share-$k'));
        expect(tester.widget<SwitchListTile>(share).value, isFalse, reason: k);
      }
      expect(
          find.textContaining('Share with patient: Prakriti'), findsOneWidget);
      expect(find.byKey(const ValueKey('ayur-share-agni')), findsNothing);
      await tapKey(tester, 'ayur-share-koshta');
      expect(find.text('Shared with the patient'), findsOneWidget);
      await tapKey(tester, 'ayur-confirm');
      final a = (gate.posts('/draft').single.data as Map)['assessment'] as Map;
      expect(a['shared'], ['koshta']);
      expect(find.text('Shared with the patient: Koshta'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('ayur-confirm-tick')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('ayur-confirm-final')));
      await tester.pumpAndSettle();
      expect(gate.posts('/7/confirm').single.data, {
        'confirm': 'confirm_findings',
        'fingerprint': 'fp-7',
        'shared': ['koshta']
      });
    });

    testWidgets('nothing switched on: the confirmation says nothing is shared',
        (tester) async {
      await openScreen(tester);
      await openGroup(tester, 'agni');
      await tapKey(tester, 'ayur-chip-agni-manda');
      await tapKey(tester, 'ayur-confirm');
      expect(find.byKey(const ValueKey('ayur-confirm-shared')), findsOneWidget);
      expect(find.text('Shared with the patient: nothing'), findsOneWidget);
    });

    test('every new sharing word is in every app language', () {
      for (final lang in ['en', 'hi', 'ta', 'te', 'kn', 'ml', 'mr', 'bn', 'gu', 'pa', 'or']) {
        final raw = File('lib/localization/language/$lang.json')
            .readAsStringSync()
            .replaceFirst('\uFEFF', '');
        final words = jsonDecode(raw) as Map;
        for (final k in [
          AyurvedaStrings.shareField,
          AyurvedaStrings.shareNote,
          AyurvedaStrings.shareHint,
          AyurvedaStrings.sharedTag,
          AyurvedaStrings.sharedNone,
        ]) {
          expect(words[k], isA<String>(), reason: '$lang: $k');
          if (lang != 'en') {
            expect(words[k], isNot(AyurvedaStrings.en[k]), reason: '$lang: $k');
          }
        }
        expect(words.containsKey('ayur_share_prakriti'), isFalse);
      }
    });

    testWidgets('history lists earlier visits; a draft can be discarded',
        (tester) async {
      final gate = await openScreen(tester, draft: {
        'id': 7,
        'status': 'draft',
        'modality': 'in_person',
        'appointment_id': '21',
        'fingerprint': 'fp-7',
        'fields': {
          'agni': {
            'value': 'manda',
            'provenance': 'clinician_observed',
            'source': 'clinician'
          }
        }
      }, history: [
        confirmedRow()
      ]);
      expect(find.byKey(const ValueKey('ayur-history')), findsOneWidget);
      expect(find.text('Visit 18 · Version 1 · confirmed'), findsOneWidget);
      expect(find.text('Agni: Manda (weak)'), findsOneWidget);
      expect(find.text('Shared with the patient: nothing'), findsOneWidget);
      await tapKey(tester, 'ayur-discard');
      expect(gate.posts('/7/discard'), hasLength(1));
    });

    testWidgets('bigger text at 360 px: every group opens without overflow',
        (tester) async {
      await openScreen(tester,
          suggestions: prakritiSuggestion,
          ai: const {'agni': 'manda'},
          size: const Size(360, 780),
          scale: 1.6);
      for (final g in ayurvedaGroups.skip(2)) {
        await openGroup(tester, g);
      }
      await tester.drag(find.byKey(const ValueKey('ayur-list')),
          const Offset(0, -20000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('ayur-confirm')), findsOneWidget);
    });
  });

  group('elsewhere', () {
    testWidgets('the patient page card shows the last confirmed findings and a draft',
        (tester) async {
      final gate = gateFor(
          draft: {'id': 7, 'status': 'draft', 'modality': 'in_person', 'fields': {}},
          history: [confirmedRow()]);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: AyurvedaCard(
                  patient: '9876543210',
                  patientName: 'Asha',
                  appointmentId: '21',
                  service: ayurvedaWith(gate)))));
      await tester.pumpAndSettle();
      expect(find.text('Agni: Manda (weak)'), findsOneWidget);
      expect(find.text('Clinician-confirmed'), findsOneWidget);
      expect(find.text('You have a draft for this visit.'), findsOneWidget);
      expect(gate.asked.single.queryParameters, {'appointment': '21'});
    });

    testWidgets("Swastu's Brief shows confirmed findings under their own label",
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: PreVisitBriefCard(
                      patient: '1',
                      load: (p, {refresh = false}) async => CopilotBrief.fromJson({
                            'bullets': ['Sugar 150'],
                            'ayurveda': {
                              'doctor_name': 'Dr. Meena Rao',
                              'confirmed_on': '2026-11-02',
                              'lines': ['Agni: Manda']
                            }
                          }))))));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('brief-ayurveda')), findsOneWidget);
      expect(find.text('Clinician-confirmed Ayurveda findings'), findsOneWidget);
      expect(find.text('Agni: Manda'), findsOneWidget);
    });

    testWidgets('the care plan editor shows the findings as context, copies nothing',
        (tester) async {
      final ayur = gateFor(history: [confirmedRow()]);
      final plans = FakeGate((o) => (200, {'current': null, 'history': [], 'conflicts': []}));
      tester.view.physicalSize = const Size(900, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
          home: CarePlanScreen(
              patient: '9876543210',
              patientName: 'Asha',
              service: CarePlanService(dio: _dio(plans), token: () async => 't'),
              ayurveda: ayurvedaWith(ayur))));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('care-plan-edit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('care-plan-ayurveda-hints')), findsOneWidget);
      expect(find.text('Agni: Manda (weak)'), findsOneWidget);
      final pathya = tester.widgetList<TextField>(find.byType(TextField))
          .map((t) => t.controller?.text ?? '')
          .join('|');
      expect(pathya, isNot(contains('Manda')));
    });
  });
}
