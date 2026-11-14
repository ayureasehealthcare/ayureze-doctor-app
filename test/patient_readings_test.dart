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
}
