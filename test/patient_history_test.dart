import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/constant/history_strings.dart';
import 'package:doctro/screens/home%20page/patient_history_screen.dart';
import 'package:doctro/services/patient_history_service.dart';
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
}

PatientHistoryService serviceWith(FakeGate gate) => PatientHistoryService(
    dio: Dio(BaseOptions(baseUrl: 'https://gate.test/'))
      ..httpClientAdapter = gate,
    token: () async => 'doctor-token');

const rxList = {
  'prescriptions': [
    {
      'prescription_id': 'RX-OLD',
      'status': 'active',
      'diagnosis': 'Amlapitta',
      'doctor_name': 'Dr. Meena Rao',
      'created_at': '2026-10-01T10:00:00',
      'medicines': [
        {
          'medicine_name': 'Avipattikar churna',
          'dose': '1 tsp',
          'schedule': '1-0-1',
          'timing': 'before food',
          'duration': '15 days'
        }
      ]
    },
    {
      'prescription_id': 'RX-NEW',
      'status': 'draft',
      'diagnosis': 'Follow-up',
      'created_at': '2026-12-01T10:00:00',
      'medicines': []
    },
  ],
  'count': 2
};

void main() {
  group('reading the gate', () {
    test('prescriptions: newest first, every one labelled', () async {
      final gate = FakeGate((o) => (200, rxList));
      final list = await serviceWith(gate).prescriptions('uid-1');
      expect(gate.asked.single.path, 'api/v1/api/prescriptions/patient/uid-1');
      expect(gate.asked.single.headers['Authorization'], 'Bearer doctor-token');
      expect(list.map((r) => r.id), ['RX-NEW', 'RX-OLD']);
      expect(list.first.state, RxState.draft);
      expect(list.last.state, RxState.confirmed);
      expect(list.last.medicines.single.line,
          '1 tsp · 1-0-1 · before food · 15 days');
    });

    test('only a confirmed prescription reads as final', () {
      expect(rxStateOf({'status': 'draft'}), RxState.draft);
      expect(rxStateOf({'status': 'pending_draft'}), RxState.draft);
      expect(
          rxStateOf({'status': 'active', 'confirmed': false}), RxState.draft);
      expect(rxStateOf({'status': 'pending', 'confirmed': true}),
          RxState.confirmed);
      expect(rxStateOf({'status': 'approved'}), RxState.confirmed);
      expect(rxStateOf({'status': 'withdrawn'}), RxState.ended);
      expect(
          rxStateOf({'status': 'cancelled', 'confirmed': true}), RxState.ended);
      expect(rxStateOf({'status': 'pending_review'}), RxState.unconfirmed);
      expect(rxStateOf({}), RxState.unconfirmed);
    });

    test('one prescription, wrapped in data or prescription', () async {
      final gate = FakeGate((o) => (
            200,
            {
              'success': true,
              'data': {'prescription_id': 'RX-1', 'status': 'completed'}
            }
          ));
      final rx = await serviceWith(gate).prescription('RX-1');
      expect(gate.asked.single.path, 'api/v1/api/prescriptions/RX-1');
      expect(rx.state, RxState.confirmed);
    });

    test('documents and intake records', () async {
      final gate = FakeGate((o) => o.path.contains('documents')
          ? (
              200,
              {
                'documents': [
                  {
                    'document_id': 'D1',
                    'description': 'CBC report',
                    'doc_type': 'lab_report',
                    'created_at': '2026-11-02T08:00:00'
                  },
                  {'no_id': true}
                ]
              }
            )
          : (
              200,
              [
                {
                  'id': 7,
                  'status': 'confirmed',
                  'created_at': '2026-11-03T08:00:00',
                  'data': {
                    'raw_transcript': 'Burning in the chest after meals',
                    'structured_data': {'primary_complaint': 'Acidity'}
                  }
                },
                {'id': 8, 'status': 'pending'}
              ]
            ));
      final s = serviceWith(gate);
      final docs = await s.documents('uid-1');
      expect(docs.single.title, 'CBC report');
      final intakes = await s.intakes('uid-1');
      expect(gate.asked.last.path, 'api/v1/astra-fill/patient/uid-1/records');
      expect(intakes.single.complaint, 'Acidity');
      expect(intakes.single.confirmed, isTrue);
    });

    test('403 is "after a visit", 404 is not found, no answer is network',
        () async {
      Future<HistoryProblem> problem(int status) async {
        try {
          await serviceWith(FakeGate((o) => (status, {'detail': 'x'})))
              .prescriptions('p');
        } on HistoryException catch (e) {
          return e.problem;
        }
        throw 'no error';
      }

      expect(await problem(403), HistoryProblem.noAccess);
      expect(await problem(404), HistoryProblem.notFound);
      expect(await problem(500), HistoryProblem.failed);
      expect(historyProblemKey(HistoryProblem.noAccess), 'hist_no_access');
    });

    test('a downloaded file is told apart by its bytes', () {
      Uint8List b(List<int> x) => Uint8List.fromList(x);
      expect(historyFileFrom(b(utf8.encode('%PDF-1.7 ...')), null).kind, 'pdf');
      expect(historyFileFrom(b([0xFF, 0xD8, 0xFF, 0xE0]), null).kind, 'image');
      expect(
          historyFileFrom(b([0x89, 0x50, 0x4E, 0x47, 1]), null).kind, 'image');
      final link = historyFileFrom(
          b(utf8.encode('{"url": "https://files.test/a.pdf"}')),
          'application/json');
      expect(link.kind, 'link');
      expect(link.link, 'https://files.test/a.pdf');
      expect(
          historyFileFrom(
                  b(utf8.encode('{"url": "http://x"}')), 'application/json')
              .kind,
          'other');
    });
  });

  group('strings', () {
    final placeholder = RegExp(r'\{\w+\}');
    List<String> names(String s) =>
        placeholder.allMatches(s).map((m) => m[0]!).toList()..sort();
    for (final lang in [
      'en',
      'hi',
      'ta',
      'te',
      'kn',
      'ml',
      'mr',
      'bn',
      'gu',
      'pa',
      'or'
    ]) {
      test('$lang has every history key with the same placeholders', () {
        final map = jsonDecode(File('lib/localization/language/$lang.json')
            .readAsStringSync()
            .replaceFirst('﻿', '')) as Map<String, dynamic>;
        for (final e in HistoryStrings.en.entries) {
          final v = map[e.key];
          expect(v, isA<String>(), reason: '${e.key} missing in $lang');
          expect(names(v as String), names(e.value), reason: '${e.key} $lang');
          if (lang == 'en') expect(v, e.value, reason: e.key);
        }
      });
    }
  });

  group('on screen', () {
    Future<FakeGate> open(WidgetTester tester,
        (int, Object) Function(RequestOptions) reply) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final gate = FakeGate(reply);
      await tester.pumpWidget(MaterialApp(
          home: PatientHistoryScreen(
              patientId: 'uid-1',
              patientName: 'Asha Rao',
              service: serviceWith(gate))));
      await tester.pumpAndSettle();
      return gate;
    }

    testWidgets('a draft is labelled as a draft, a confirmed one as confirmed',
        (tester) async {
      await open(tester, (o) => (200, rxList));
      expect(find.text('History: Asha Rao'), findsOneWidget);
      expect(find.byKey(const ValueKey('hist-rx-state-draft')), findsOneWidget);
      expect(find.text('Draft: not confirmed, not sent to the patient'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('hist-rx-state-confirmed')),
          findsOneWidget);
    });

    testWidgets('opening a prescription shows it read only with its label',
        (tester) async {
      await open(
          tester,
          (o) => o.path.endsWith('/RX-OLD')
              ? (200, {'data': (rxList['prescriptions'] as List).first})
              : (200, rxList));
      await tester.tap(find.byKey(const ValueKey('hist-rx-RX-OLD')));
      await tester.pumpAndSettle();
      expect(find.byType(PrescriptionHistoryScreen), findsOneWidget);
      expect(find.text('Avipattikar churna'), findsOneWidget);
      expect(find.text('Confirmed'), findsOneWidget);
    });

    testWidgets('without a visit each tab says so plainly, no retry',
        (tester) async {
      await open(tester, (o) => (403, {'detail': 'visit needed'}));
      expect(find.text("You can see this patient's history after a visit."),
          findsOneWidget);
      expect(find.byKey(const ValueKey('hist-retry')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('hist-tab-docs')));
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('hist-problem-noAccess')), findsOneWidget);
    });

    testWidgets('empty lists and a failed load (with retry)', (tester) async {
      var calls = 0;
      await open(tester, (o) {
        if (o.path.contains('prescriptions')) {
          calls++;
          return calls == 1 ? (500, {'detail': 'boom'}) : (200, []);
        }
        return (200, []);
      });
      expect(find.byKey(const ValueKey('hist-retry')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hist-retry')));
      await tester.pumpAndSettle();
      expect(find.text('No prescriptions yet.'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('hist-tab-intake')));
      await tester.pumpAndSettle();
      expect(find.text('No intake forms yet.'), findsOneWidget);
    });
  });

  test('a document download names the patient whose list was opened',
      () async {
    final gate = FakeGate((o) => (200, {'url': 'https://files.test/a.pdf'}));
    await serviceWith(gate).download('DOC-7', 'uid-1');
    expect(gate.asked.single.path, 'api/v1/documents/download/DOC-7');
    expect(gate.asked.single.queryParameters, {'patient_id': 'uid-1'});
  });
}
