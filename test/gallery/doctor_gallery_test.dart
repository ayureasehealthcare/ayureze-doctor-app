// Screen gallery of the doctor app's main screens, for design review.
// Renders PNGs into build/gallery/ (not committed). The normal suite skips
// it (tag `gallery`, see dart_test.yaml); run it with
//   flutter test --concurrency=1 --run-skipped --tags gallery test/gallery
@Tags(['gallery'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ayurveda_test.dart' as ayur;
import '../doctor_home_test.dart' as home;
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/copilot/ayurveda_assessment_screen.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

const galleryDir = 'build/gallery';

bool _fontsLoaded = false;

/// The test engine draws text in a box font unless real fonts are loaded.
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  final h = Platform.environment['HOME'] ?? '';
  final sdk =
      Platform.environment['FLUTTER_ROOT'] ?? '$h/.local/flutter-sdk/flutter';
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  // Copies with Devanagari merged in (see the patient app's
  // tool/flow_fonts_merge.py), so Hindi isn't drawn as boxes.
  final merged = '$h/.local/flowfonts';
  String pick(String name, String original) =>
      File('$merged/$name').existsSync() ? '$merged/$name' : original;
  Future<void> family(String name, Iterable<String> files) async {
    final loader = FontLoader(name);
    var any = false;
    for (final f in files) {
      final file = File(f);
      if (!file.existsSync()) continue;
      any = true;
      loader.addFont(Future.value(
          ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    }
    if (any) await loader.load();
  }

  for (final fam in ['Inter', 'Newsreader']) {
    await family(fam, [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        pick('$fam-$w.ttf', 'assets/fonts/$fam-$w.ttf'),
    ]);
  }
  await family('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      pick('Roboto-$w.ttf', '$material/Roboto-$w.ttf'),
  ]);
  await family('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
}

/// Saves what is on the test screen as build/gallery/[name].png.
Future<void> shoot(WidgetTester tester, String name) async {
  await tester.pump();
  final view = tester.view;
  // The root layer already scales by the device pixel ratio, so the
  // physical size at ratio 1 is the whole screen.
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(Offset.zero & view.physicalSize);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$galleryDir/$name.png')
      ..parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void shot(String name, Future<void> Function(WidgetTester) open) {
  testWidgets(name, (tester) async {
    await tester.runAsync(loadFonts);
    await open(tester);
    await tester.pumpAndSettle();
    await shoot(tester, name);
  });
}

void main() {
  shot('01-home-today', (t) => home.pumpHome(t));
  shot('02-home-today-360-big-text',
      (t) => home.pumpHome(t, size: const Size(360, 780), scale: 1.3));
  shot('03-home-patients', (t) => home.pumpHome(t, tab: 1));
  shot('04-ayurveda', (t) => ayurveda(t, const Size(390, 2600)));
  shot('05-ayurveda-360-big-text',
      (t) => ayurveda(t, const Size(360, 2400), scale: 1.3));
  shot('06-prescription', (t) => prescription(t));
  shot('07-prescription-hindi', (t) => prescription(t, hindi: true));
}

Future<void> prescription(WidgetTester t, {bool hindi = false}) async {
  size(t, const Size(390, 1700));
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

void size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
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
