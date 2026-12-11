import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/services/adherence_service.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/widgets/adherence_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The gate's adherence answer for the doctor's own patient; 404 otherwise.
class FakeGate implements HttpClientAdapter {
  final calls = <String>[];
  int status = 200;

  static final answer = {
    'since': '2026-12-01',
    'doses_shown': true,
    'days': [
      {
        'date': '2026-12-09',
        'recorded': false,
        'doses_due': null,
        'doses_taken': null,
        'whatsapp_taken': 0,
        'checkin': false
      },
      {
        'date': '2026-12-10',
        'recorded': true,
        'doses_due': 4,
        'doses_taken': 4,
        'doses_skipped': 0,
        'doses_missed': 0,
        'whatsapp_taken': 0,
        'checkin': true
      },
      {
        'date': '2026-12-11',
        'recorded': true,
        'doses_due': 4,
        'doses_taken': 3,
        'doses_skipped': 1,
        'doses_missed': 0,
        'whatsapp_taken': 1,
        'checkin': false
      },
    ],
    'totals': {
      'doses_due': 8,
      'doses_taken': 7,
      'doses_skipped': 1,
      'doses_missed': 0,
      'whatsapp_taken': 1
    },
    'days_recorded': 2,
    'checkin_days': 1,
    'days_total': 3,
  };

  @override
  Future<ResponseBody> fetch(
      RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    calls.add('${o.method} ${o.path} ${o.headers['Authorization']}');
    return ResponseBody.fromString(
        jsonEncode(status == 200 ? answer : {'detail': 'Not Found'}), status,
        headers: {
          Headers.contentTypeHeader: ['application/json']
        });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('the flag is a feature switch, off without the gate', () {
    CoreFlags.setForTest({});
    expect(AdherenceService.enabled, isFalse);
    CoreFlags.setForTest({CoreFlags.adherenceView: true});
    expect(AdherenceService.enabled, isTrue);
    expect(
        CoreFlags.parse({
          'flags': {'doctor_adherence_view_enabled': true}
        }),
        {'doctor_adherence_view_enabled': true});
    CoreFlags.setForTest({});
  });

  test('reads the numbers as recorded; not this doctor\'s patient: null',
      () async {
    final gate = FakeGate();
    final dio = Dio(BaseOptions(baseUrl: 'https://astra.example/'))
      ..httpClientAdapter = gate;
    final svc = AdherenceService(dio: dio, token: () async => 'tok');
    final a = (await svc.load('9876543210'))!;
    expect(gate.calls.single,
        'GET api/v1/doctor/patients/9876543210/adherence Bearer tok');
    expect((a.dosesTaken, a.dosesDue, a.dosesSkipped, a.whatsappTaken),
        (7, 8, 1, 1));
    expect((a.daysRecorded, a.checkinDays, a.daysTotal), (2, 1, 3));
    expect(a.days.first.recorded, isFalse);
    expect(a.days.first.dosesTaken, isNull);
    gate.status = 404;
    expect(await svc.load('9000000009'), isNull);
  });

  testWidgets(
      'the card shows totals, per day and "no record", co-pilot wording',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: AdherenceCard(
                    patient: '9876543210',
                    enabled: true,
                    load: (_) async =>
                        PatientAdherence.fromJson(FakeGate.answer))))));
    await tester.pumpAndSettle();
    expect(find.text('Doses taken: 7 of 8 on 2 recorded days'), findsOneWidget);
    expect(find.text('0 missed, 1 skipped'), findsOneWidget);
    expect(find.text('Check-in days: 1 of 3'), findsOneWidget);
    expect(find.text('Wed 9 Dec · no record'), findsOneWidget);
    expect(find.text('Thu 10 Dec · 4/4 · checked in'), findsOneWidget);
    expect(find.textContaining('not a diagnosis'), findsOneWidget);
    for (final w in [
      'non-compliant',
      'poor adherence',
      'diagnos',
      'increase',
      'stop taking'
    ]) {
      expect(
          CopilotStrings.en.entries.where((e) =>
              e.key.startsWith('copilot_adh_') &&
              e.value.contains(w) &&
              !e.value.contains('not a diagnosis')),
          isEmpty,
          reason: w);
    }
  });

  testWidgets(
      'flag off or not this doctor\'s patient: nothing shown, nothing asked',
      (tester) async {
    var asked = 0;
    await tester.pumpWidget(MaterialApp(
        home: AdherenceCard(
            key: const ValueKey('a'),
            patient: '9876543210',
            enabled: false,
            load: (_) async {
              asked++;
              return null;
            })));
    await tester.pumpAndSettle();
    expect(asked, 0);
    expect(find.byKey(const ValueKey('adherence-card')), findsNothing);
    await tester.pumpWidget(MaterialApp(
        home: AdherenceCard(
            key: const ValueKey('b'),
            patient: '9000000009',
            enabled: true,
            load: (_) async {
              asked++;
              return null;
            })));
    await tester.pumpAndSettle();
    expect(asked, 1);
    expect(find.byKey(const ValueKey('adherence-card')), findsNothing);
  });

  test('en, ta and hi have the new keys; ta and hi translated', () {
    final keys = CopilotStrings.en.keys
        .where((k) => k.startsWith('copilot_adh_'))
        .toList();
    expect(keys.length, 11);
    for (final lang in ['en', 'ta', 'hi']) {
      final map = jsonDecode(File('lib/localization/language/$lang.json')
          .readAsStringSync()
          .replaceFirst('﻿', '')) as Map;
      for (final k in keys) {
        expect(map[k], isA<String>(), reason: '$k in $lang');
        if (lang == 'en') expect(map[k], CopilotStrings.en[k]);
        if (lang != 'en') {
          expect(map[k], isNot(CopilotStrings.en[k]), reason: '$k in $lang');
        }
      }
    }
  });

  testWidgets('without a dose-sharing consent: check-in days only',
      (tester) async {
    final answer = {
      'since': '2026-12-01',
      'doses_shown': false,
      'doses_note': 'hidden',
      'days': [
        {'date': '2026-12-10', 'checkin': true},
        {'date': '2026-12-11', 'checkin': false},
      ],
      'checkin_days': 1,
      'days_total': 2,
    };
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: AdherenceCard(
                    patient: '9876543210',
                    enabled: true,
                    load: (_) async => PatientAdherence.fromJson(answer))))));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('adherence-doses-hidden')), findsOneWidget);
    expect(find.byKey(const ValueKey('adherence-doses')), findsNothing);
    expect(find.text('Check-in days: 1 of 2'), findsOneWidget);
    expect(find.text('Thu 10 Dec · checked in'), findsOneWidget);
    expect(find.textContaining('/'), findsNothing);
  });
}
