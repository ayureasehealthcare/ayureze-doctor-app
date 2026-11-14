import 'package:doctro/widgets/patient_readings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('readings from the gate, labelled with units', () {
    final list = PatientReading.listFrom({
      'readings': [
        {'kind': 'bp', 'value': '130/85', 'at': 1762828800},
        {'kind': 'weight', 'value': '72', 'at': 1762742400},
        {'kind': 'weight'}, // incomplete rows are skipped
      ]
    });
    expect(list.map((r) => '${r.label}: ${r.display}'),
        ['Blood pressure: 130/85 mmHg', 'Weight: 72 kg']);
  });

  testWidgets('the card shows the latest of each, and hides when empty',
      (tester) async {
    String? asked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          PatientReadingsCard(
            phone: '+91 98765 43210',
            load: (p) async {
              asked = p;
              return [
                PatientReading('sugar', '140', DateTime(2026, 11, 11)),
                PatientReading('sugar', '150', DateTime(2026, 11, 10)),
              ];
            },
          ),
          PatientReadingsCard(phone: '9', load: (_) async => const []),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(asked, '+91 98765 43210');
    expect(find.text('Readings from Swastu'), findsOneWidget);
    expect(find.textContaining('Blood sugar: 140 mg/dL'), findsOneWidget);
    expect(find.textContaining('10 Nov  Blood sugar 150'), findsOneWidget);
  });

  test('values saved from a lab report photo have names and units', () {
    final list = PatientReading.listFrom({
      'readings': [
        {'kind': 'sugar_fasting', 'value': '132', 'at': 1762828800},
        {'kind': 'ldl', 'value': '96', 'at': 1762828800},
        {'kind': 'tsh', 'value': '2.1', 'at': 1762828800},
        {'kind': 'hb', 'value': '11.2', 'at': 1762828800},
        {'kind': 'vitamin_d', 'value': '18', 'at': 1762828800},
        {'kind': 'b12', 'value': '450', 'at': 1762828800},
        {'kind': 'uric_acid', 'value': '6.1', 'at': 1762828800},
      ]
    });
    expect(list.map((r) => '${r.label}: ${r.display}'), [
      'Fasting blood sugar: 132 mg/dL',
      'LDL cholesterol: 96 mg/dL',
      'TSH: 2.1 µIU/mL',
      'Haemoglobin: 11.2 g/dL',
      'Vitamin D: 18 ng/mL',
      'Vitamin B12: 450 pg/mL',
      'Uric acid: 6.1 mg/dL',
    ]);
    expect(list.first.fromReport, isTrue);
    expect(PatientReading('sugar', '140', DateTime(2026)).fromReport, isFalse);
  });

  test('readings requests time out after 15 seconds', () {
    final options = readingsOptions();
    expect(options.connectTimeout, const Duration(seconds: 15));
    expect(options.receiveTimeout, const Duration(seconds: 15));
  });

  test('a Prakriti reading is taken apart and labelled self-assessed', () {
    final r = PatientReading('prakriti', 'Vata-Pitta: V45 P35 K20; now: Vata',
        DateTime(2026, 11, 14));
    expect(r.label, 'Prakriti (self-assessed)');
    expect(r.display, 'Vata-Pitta (Vata 45%, Pitta 35%, Kapha 20%)');
    expect(r.prakriti!.latelyLine, 'Lately: Vata raised');
    expect(
        PrakritiReading.parse('Tridosha: V35 P35 K30; now: balanced')!
            .latelyLine,
        'Lately: in balance');
    expect(
        PrakritiReading.parse('Kapha (mixed): V30 P25 K45; now: Pitta')!.type,
        'Kapha (mixed)');
    expect(PrakritiReading.parse('nonsense'), isNull);
    expect(PatientReading('weight', '72', DateTime(2026)).prakriti, isNull);
  });

  testWidgets(
      'the card shows the latest Prakriti on its own, apart from the numbers',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          PatientReadingsCard(
            phone: '9876543210',
            load: (_) async => [
              PatientReading('prakriti', 'Vata-Pitta: V45 P35 K20; now: Pitta',
                  DateTime(2026, 11, 14)),
              PatientReading('weight', '72', DateTime(2026, 11, 13)),
              PatientReading(
                  'prakriti',
                  'Vata-Pitta: V45 P35 K20; now: balanced',
                  DateTime(2026, 11, 1)),
            ],
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Prakriti (self-assessed)'), findsOneWidget);
    expect(find.text('Vata-Pitta'), findsOneWidget);
    expect(find.text('Vata 45%  ·  Pitta 35%  ·  Kapha 20%'), findsOneWidget);
    expect(find.text('Lately: Pitta raised'), findsOneWidget);
    expect(
        find.textContaining('Please confirm in consultation'), findsOneWidget);
    expect(find.textContaining('Weight: 72 kg'), findsOneWidget);
    expect(find.textContaining('now: '), findsNothing); // never the raw value
  });

  test('the watch\'s 7-day averages from the gate read as one line each', () {
    final watch = WatchAverage.listFrom({
      'readings': [],
      'watch': [
        {
          'kind': 'steps',
          'label': 'Steps',
          'unit': '/day',
          'avg': 6420,
          'days': 7,
          'before': 7100,
          'trend': '↓'
        },
        {
          'kind': 'sleep',
          'label': 'Sleep',
          'unit': 'h',
          'avg': 6.5,
          'days': 5,
          'before': null,
          'trend': ''
        },
        {
          'kind': 'resting_hr',
          'label': 'Resting HR',
          'unit': 'bpm',
          'avg': 64,
          'days': 7,
          'before': 63,
          'trend': '→'
        },
        {'kind': 'steps'}, // incomplete rows are skipped
      ]
    });
    expect(watch.map((w) => w.line),
        ['Steps 6,420/day ↓ from 7,100', 'Sleep 6.5 h', 'Resting HR 64 bpm →']);
    expect(WatchAverage.listFrom({'readings': []}), isEmpty);
  });

  testWidgets('the card shows the watch averages, even with no other readings',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          PatientReadingsCard(
            phone: '9876543210',
            loadAll: (_) async => (
              readings: const <PatientReading>[],
              watch: const [
                WatchAverage('steps', 'Steps', '/day', 8000, 6, 6000, '↑')
              ],
              manas: ManasShared.none,
            ),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Readings from Swastu'), findsOneWidget);
    expect(find.textContaining('7-day average'), findsOneWidget);
    expect(find.textContaining('Steps 8,000/day ↑ from 6,000  ·  6 days'),
        findsOneWidget);
  });

  test('the shared mood and weekly check are read strictly', () {
    final m = ManasShared.from({
      'manas': {
        'mood': {'avg': 2.4, 'days': 6, 'before': 3.6, 'trend': '↓'},
        'phq2': {'value': 3, 'at': 1763100000},
        'gad2': {'value': 9, 'at': 1763100000},
      }
    });
    expect(m.moodLine, 'Mood 2.4 / 5, 7-day average ↓ from 3.6  ·  6 days');
    expect(m.phq2!.value, 3);
    expect(m.gad2, isNull); // out of range
    expect(m.atCutOff, isTrue);
    expect(ManasShared.from({'readings': []}).isEmpty, isTrue);
    expect(
        ManasShared.from({
          'manas': {
            'mood': {'avg': 9}
          }
        }).isEmpty,
        isTrue);
    expect(PatientReading('phq2', '3', DateTime(2026)).label, 'PHQ-2 screen');
    expect(PatientReading('mood', '4', DateTime(2026)).display, '4 of 5');
  });

  testWidgets(
      'the card shows the shared mood and scores, labelled, not as chips',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(children: [
          PatientReadingsCard(
            phone: '9876543210',
            loadAll: (_) async => (
              readings: [PatientReading('mood', '4', DateTime(2026, 11, 14))],
              watch: const <WatchAverage>[],
              manas: ManasShared(
                  moodAvg: 3.4,
                  moodDays: 5,
                  moodBefore: 4.1,
                  moodTrend: '↓',
                  phq2: (value: 1, at: DateTime(2026, 11, 14)),
                  gad2: (value: 2, at: DateTime(2026, 11, 14))),
            ),
          ),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Mood and weekly check (shared by the patient)'),
        findsOneWidget);
    expect(find.text('Mood 3.4 / 5, 7-day average ↓ from 4.1  ·  5 days'),
        findsOneWidget);
    expect(find.text('PHQ-2 1 / 6  ·  14 Nov'), findsOneWidget);
    expect(find.text('GAD-2 2 / 6  ·  14 Nov'), findsOneWidget);
    expect(find.textContaining('not a diagnosis'), findsOneWidget);
    expect(find.textContaining('usual cut-off'), findsNothing);
    expect(find.byType(Chip), findsNothing);
  });
}
