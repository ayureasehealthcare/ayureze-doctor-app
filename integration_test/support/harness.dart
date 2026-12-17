// Shared helpers for the on-device journeys (integration_test/app_test.dart).
//
// SAFETY: these run against the real servers on Firebase Test Lab or a
// USB phone. Journeys only read: they never sign in with real
// credentials, never submit a valid login, write a prescription, change a
// care plan, start a call or send a message.

import 'dart:io' show Platform;

import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/main.dart' as app;
import 'package:doctro/theme/app_look.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Logged-in journeys run only when the build was given a test account:
///   --dart-define=DOCTOR_TEST_ACCOUNT=true
///   --dart-define=DOCTOR_TEST_TOKEN=(session token of a TEST doctor)
/// Optional: DOCTOR_TEST_ID (that doctor's id), DOCTOR_TEST_PATIENT (a
/// test patient whose care plan may be viewed). Never a real doctor.
const bool testAccount = bool.fromEnvironment('DOCTOR_TEST_ACCOUNT');
const String testToken = String.fromEnvironment('DOCTOR_TEST_TOKEN');
const String testDoctorId = String.fromEnvironment('DOCTOR_TEST_ID');
const String testPatient = String.fromEnvironment('DOCTOR_TEST_PATIENT');

bool get loggedInJourneys => testAccount && testToken.isNotEmpty;

/// Why logged-in journeys are skipped, or null when they run.
String? get loggedInSkipReason => loggedInJourneys
    ? null
    : 'No test account: build with --dart-define=DOCTOR_TEST_ACCOUNT=true '
        'and --dart-define=DOCTOR_TEST_TOKEN=... to run logged-in journeys.';

late IntegrationTestWidgetsFlutterBinding binding;

/// Errors a journey tolerates (logged, not failed): a photo that could not
/// be downloaded on the test device's network.
bool _tolerated(FlutterErrorDetails d) => d.library == 'image resource service';

/// A journey: a testWidgets whose Flutter errors (layout overflow,
/// build/paint exceptions) are collected and fail the journey at the end.
void journey(String name, Future<void> Function(WidgetTester tester) body,
    {bool skip = false}) {
  testWidgets(name, (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      if (_tolerated(details)) {
        debugPrint('[journey] tolerated: ${details.exceptionAsString()}');
        return;
      }
      errors.add(details);
    };
    try {
      await body(tester);
    } finally {
      FlutterError.onError = previous;
      tester.platformDispatcher.clearAllTestValues();
    }
    expect(
      errors.map((e) => e.exceptionAsString().split('\n').first).toList(),
      isEmpty,
      reason: 'Flutter errors during "$name" (overflow or exceptions)',
    );
  }, skip: skip);
}

/// Pumps frames for [total] without waiting for every animation to end
/// (home has a repeating pulse, so pumpAndSettle would never return).
Future<void> settle(WidgetTester tester,
    {Duration total = const Duration(seconds: 2)}) async {
  const step = Duration(milliseconds: 100);
  for (var t = Duration.zero; t < total; t += step) {
    await tester.pump(step);
  }
}

/// Pumps until [finder] finds something, or fails after [timeout].
Future<void> pumpUntil(WidgetTester tester, Finder finder,
    {Duration timeout = const Duration(seconds: 30)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
    if (finder.evaluate().isNotEmpty) return;
  }
  fail('Timed out after $timeout waiting for $finder');
}

bool _surfaceIsImage = false;

/// A screenshot named [name] (kept in the test report). On Android the
/// surface is turned into an image once per journey; it is restored when
/// the journey ends.
Future<void> shot(WidgetTester tester, String name) async {
  if (!kIsWeb && Platform.isAndroid && !_surfaceIsImage) {
    await binding.convertFlutterSurfaceToImage();
    _surfaceIsImage = true;
    addTearDown(() => _surfaceIsImage = false);
  }
  await tester.pump(const Duration(milliseconds: 100));
  await binding.takeScreenshot(name);
}

/// Signs out on this device only (no server call) and resets the language
/// and look, so the app opens on the sign-in screen in English.
Future<void> resetDevice() async {
  await SharedPreferenceHelper.init();
  await SharedPreferenceHelper.clearDoctroSession();
  await SharedPreferenceHelper.setString(
      Preferences.current_language_code, 'en');
  await AppLookChoice.set(AppLookMode.system);
}

/// Stores the TEST doctor's session token so the app opens on home.
Future<void> seedTestSession() async {
  await resetDevice();
  await SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
  await SharedPreferenceHelper.setString(Preferences.auth_token, testToken);
  if (testDoctorId.isNotEmpty) {
    await SharedPreferenceHelper.setString(Preferences.doctorId, testDoctorId);
  }
}

/// Boots the real app (main.dart: Firebase, preferences, gate switches)
/// and waits for its first screen.
Future<void> bootApp(WidgetTester tester) async {
  await app.main();
  await settle(tester, total: const Duration(seconds: 3));
}
