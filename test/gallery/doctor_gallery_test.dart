// Screen gallery of the doctor app's main screens, for design review.
// Renders PNGs into build/gallery/ (not committed). The normal suite skips
// it (tag `gallery`, see dart_test.yaml); run it with
//   flutter test --concurrency=1 --run-skipped --tags gallery test/gallery
@Tags(['gallery'])
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayurveda_test.dart' as ayur;
import 'gallery_harness.dart';
import '../doctor_home_test.dart' as home;
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/copilot/ayurveda_assessment_screen.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main() {
  shot('01-home-today', (t) => home.pumpHome(t));
  shot('02-home-today-360-big-text',
      (t) => home.pumpHome(t, size: const Size(360, 780), scale: 1.3));
  // The whole Today page: stats and the quick-action tiles below the fold.
  shot('01b-home-today-full',
      (t) => home.pumpHome(t, size: const Size(390, 2200)));
  shot('03-home-patients', (t) => home.pumpHome(t, tab: 1));
  // Tall enough for the whole page: the contrast audit samples the
  // screenshot, so a chip scrolled past the bottom (Agni's "Mild" was at
  // y 2858 on a 2600 screen) was measured against the wrong pixels.
  shot('04-ayurveda', (t) => ayurveda(t, const Size(390, 3600)));
  shot('05-ayurveda-360-big-text',
      (t) => ayurveda(t, const Size(360, 2400), scale: 1.3));
  shot('06-prescription', (t) => prescription(t));
  shot('07-prescription-hindi', (t) => prescription(t, hindi: true));
}

Future<void> prescription(WidgetTester t, {bool hindi = false}) async {
  size(t, const Size(390, 1700));
  // The translation files are read with rootBundle.loadString, which
  // decodes big files (hi.json) on a background isolate. That can't finish
  // inside the test's fake async, so the localizations never loaded and
  // the shot was blank (black). Read them for real first; the bundle keeps
  // the finished answer for the app to use.
  await t.runAsync(() async {
    for (final code in ['en', if (hindi) 'hi']) {
      await rootBundle.loadString('lib/localization/language/$code.json');
    }
  });
  await t.pumpWidget(MaterialApp(
      theme: AyurezeTheme.theme(),
      debugShowCheckedModeBanner: false,
      locale: hindi ? const Locale('hi', 'IN') : const Locale('en', 'US'),
      supportedLocales: appLocales,
      localizationsDelegates: const [
        LanguageLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: PrescriptionScreen(
          patientId: '123',
          patientName: 'Asha Rao',
          patientPhone: '1234567890',
          doctorId: 'DOC1',
          loadPatientProfile: (_) async => {
            'latest_astra_fill': {
              'chief_complaint': 'Acidity after meals for 3 weeks',
            }
          },
        ),
      )));
  await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
}

/// The Ayurveda screen in the app's own theme, with a patient's
/// self-assessed Prakriti and an AI-drafted Agni waiting for review.
Future<void> ayurveda(WidgetTester t, Size s, {double scale = 1}) async {
  size(t, s);
  final gate = ayur.gateFor(suggestions: ayur.prakritiSuggestion);
  await t.pumpWidget(MaterialApp(
    theme: AyurezeTheme.theme(),
    debugShowCheckedModeBanner: false,
    home: MediaQuery(
      data: MediaQueryData(size: s, textScaler: TextScaler.linear(scale)),
      child: AyurvedaAssessmentScreen(
        patient: '9876543210',
        patientName: 'Asha Rao',
        appointmentId: '21',
        appointmentType: 'clinic',
        aiSuggestions: const {'agni': 'manda'},
        service: ayur.ayurvedaWith(gate),
      ),
    ),
  ));
}
