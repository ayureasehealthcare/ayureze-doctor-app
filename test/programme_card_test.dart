import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/programme_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeGate implements HttpClientAdapter {
  final List<RequestOptions> asked = [];
  final (int, Object) Function(RequestOptions) reply;
  FakeGate(this.reply);

  @override
  Future<ResponseBody> fetch(
      RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    final (status, body) = reply(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

const programmeJson = {
  'programme': {
    'programme': 'sugar',
    'name': 'Blood sugar balance',
    'status': 'active',
    'started': '2026-10-01',
    'day': 31,
    'week': 5,
    'weeks_total': 13,
    'scores': [
      {'week': 1, 'score': 48},
      {'week': 4, 'score': 62},
    ],
    'measures': [
      {
        'kind': 'sugar_fasting',
        'label': 'Fasting sugar',
        'unit': 'mg/dL',
        'baseline': '140',
        'latest': '118',
        'trend': 'better'
      },
      {'kind': 'weight', 'label': 'Weight', 'unit': 'kg', 'baseline': '80', 'latest': null},
    ],
    'reviews': [
      {'day': 30, 'due': true},
      {'day': 60, 'due': false},
    ],
  },
};

void main() {
  test('the programme is read from the gate as the doctor', () async {
    final gate = FakeGate((o) => (200, programmeJson));
    final dio = Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate;
    final p = await CopilotService(dio: dio, token: () async => 'doctor-token').programme('9876543210');
    expect(gate.asked.single.path, 'api/v1/doctor/patients/9876543210/programme');
    expect(gate.asked.single.headers['Authorization'], 'Bearer doctor-token');
    expect(p!.name, 'Blood sugar balance');
    expect(p.progress, 'Week 5 of 13');
    expect(p.scores, [(1, 48), (4, 62)]);
    expect((p.firstScore, p.latestScore), (48, 62));
    expect(p.measures.first.trend, 'better');
    expect(p.measures[1].latest, isNull);
    expect(p.reviewsDue, [30]);
  });

  test('no programme, or a refusal, reads as such', () async {
    expect(PatientProgramme.fromJson({'programme': null}), isNull);
    expect(PatientProgramme.fromJson('nonsense'), isNull);
    final gate = FakeGate((o) => (403, {'detail': 'You can see this only for patients with a visit with you.'}));
    final dio = Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate;
    expect(() => CopilotService(dio: dio, token: () async => 't').programme('1'),
        throwsA(isA<CopilotException>().having((e) => e.message, 'message', contains('visit with you'))));
    expect(
        PatientProgramme.fromJson({
          'programme': {'name': 'Calm & sleep', 'status': 'maintain'}
        })!
            .progress,
        'Finished · maintain mode');
  });

  testWidgets('the patient page shows name, week, score trend and baseline against latest', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ProgrammeCard(patient: '9876543210', load: (_) async => PatientProgramme.fromJson(programmeJson)))));
    await tester.pumpAndSettle();
    expect(find.text('Blood sugar balance · Week 5 of 13'), findsOneWidget);
    expect(find.byKey(const ValueKey('programme-score')), findsOneWidget);
    expect(find.text('Swastu Score 62 (week 1: 48)'), findsOneWidget);
    expect(find.text('140 → 118 mg/dL'), findsOneWidget);
    expect(find.text('80 → — kg'), findsOneWidget);
    expect(find.text('Day-30 review is due.'), findsOneWidget);
  });

  testWidgets('without a programme, or a patient, nothing shows', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Column(children: [
      ProgrammeCard(patient: '1', load: (_) async => null),
      ProgrammeCard(patient: '2', load: (_) async => throw const CopilotException('down')),
      const ProgrammeCard(patient: null),
    ]))));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
  });
}
