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

  test('readings requests time out after 15 seconds', () {
    final options = readingsOptions();
    expect(options.connectTimeout, const Duration(seconds: 15));
    expect(options.receiveTimeout, const Duration(seconds: 15));
  });
}
