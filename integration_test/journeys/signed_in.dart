// Logged-in journeys: READ-ONLY, and only with a TEST doctor account
// supplied at build time (see support/harness.dart). They open screens and
// look; they never tap anything that writes (no prescription, care plan
// change, call, message, cancel or payment).

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/helpers/navigator_key.dart';
import 'package:doctro/screens/appointment/appointment_history.dart';
import 'package:doctro/screens/copilot/care_plan_screen.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';
import 'signed_out.dart' show strings;

Future<void> _openHome(WidgetTester tester) async {
  await seedTestSession();
  addTearDown(SharedPreferenceHelper.clearDoctroSession);
  await bootApp(tester);
  await pumpUntil(tester, find.byType(LoginHomeScreen));
  // Today's visits and the patient list load from the server.
  await settle(tester, total: const Duration(seconds: 6));
}

Future<void> _back(WidgetTester tester) async {
  navigatorKey.currentState!.pop();
  await settle(tester);
}

void signedInJourneys() {
  group('signed in (test account, read-only)', () {
    journey('home, patients and appointments', (tester) async {
      await _openHome(tester);
      final en = await strings('en');
      await shot(tester, 'home_today');

      final patientsTab = find.text(en[AppString.home_tab_patients] as String);
      await pumpUntil(tester, patientsTab);
      await tester.tap(patientsTab.first);
      await settle(tester, total: const Duration(seconds: 3));
      await shot(tester, 'home_patients');

      await tester.tap(find.text(en[AppString.home_tab_today] as String).first);
      await settle(tester);

      navigatorKey.currentState!.pushNamed('AppointmentHistoryScreen');
      await pumpUntil(tester, find.byType(AppointmentHistoryScreen));
      await settle(tester, total: const Duration(seconds: 5));
      await shot(tester, 'appointments_list');
      await _back(tester);
      expect(find.byType(LoginHomeScreen), findsOneWidget);
    }, skip: !loggedInJourneys);

    journey('care plan view (no edits)', (tester) async {
      await _openHome(tester);
      // Opened without a prescription or note, so nothing is prefilled
      // and nothing is saved; the journey never taps edit or approve.
      navigatorKey.currentState!.push(MaterialPageRoute(
          builder: (_) => const CarePlanScreen(
              patient: testPatient, patientName: 'Test patient')));
      await pumpUntil(tester, find.byType(CarePlanScreen));
      await settle(tester, total: const Duration(seconds: 6));
      await shot(tester, 'care_plan_view');
      await _back(tester);
    }, skip: !loggedInJourneys || testPatient.isEmpty);
  });
}
