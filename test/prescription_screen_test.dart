import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';

/// The screen loads the patient's Astra view in initState. These tests give
/// it a loader they control instead of a real network request: a real Dio
/// call left a timer pending after the test ("A Timer is still pending even
/// after the widget tree was disposed").
Widget screen(Future<Map<String, dynamic>> Function(String) load) =>
    MaterialApp(
      home: Scaffold(
        body: PrescriptionScreen(
          patientId: '123',
          patientName: 'Test Patient',
          patientPhone: '1234567890',
          doctorId: 'DOC1',
          loadPatientProfile: load,
        ),
      ),
    );

void main() {
  testWidgets('PrescriptionScreen builds correctly and catches map type error',
      (WidgetTester tester) async {
    final profile = Completer<Map<String, dynamic>>();
    String? asked;
    await tester.pumpWidget(screen((id) {
      asked = id;
      return profile.future;
    }));

    expect(find.text('Prescription for Test Patient'), findsOneWidget);
    expect(asked, '123');
    // Loading the patient's Astra view.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // An intake that is not a map must not break the screen.
    profile.complete({'latest_astra_fill': 'not a map'});
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Medicines'), findsOneWidget);
    expect(find.text('Diagnosis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('closing the screen before the profile arrives is safe',
      (WidgetTester tester) async {
    final profile = Completer<Map<String, dynamic>>();
    await tester.pumpWidget(screen((_) => profile.future));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    profile.complete({'latest_astra_fill': null});
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed load says so and still shows the form',
      (WidgetTester tester) async {
    await tester.pumpWidget(screen((_) async => throw Exception('offline')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Failed to load patient AI view'), findsOneWidget);
    expect(find.text('Medicines'), findsOneWidget);
    // Let the snackbar time out so no timer is left behind.
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
