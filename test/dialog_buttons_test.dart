// Tapping a day's edit icon in Schedule Timings dimmed the screen and showed
// nothing (Appetize, 3 Dec 2026): AlertDialog measures its content with
// IntrinsicWidth, and the clay button inside was built with a LayoutBuilder,
// which can't answer that, so the dialog never laid out. The same button sits
// in dialogs on Profile, Prescription, Assessment and Care plan.
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/schedule/ScheduleTimings.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'support/find_icon.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';
import 'gallery/gallery_harness.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    HttpOverrides.global = GalleryHttpOverrides();
  });
  // A cached language file left by the previous test stops the next app
  // from loading it again.
  setUp(rootBundle.clear);

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('en', 'US'),
        supportedLocales: appLocales,
        localizationsDelegates: const [
          LanguageLocalization.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: home,
      );

  // The language JSON loads asynchronously; let it, then build.
  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('an OslerButton in an AlertDialog lays out', (t) async {
    await t.pumpWidget(app(Builder(
      builder: (context) => TextButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Hours'),
            content: const Text('Monday'),
            actions: [OslerButton(text: 'OK', onPressed: () {})],
          ),
        ),
        child: const Text('open'),
      ),
    )));
    await settle(t);
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('OK'), findsOneWidget);
    expect(t.getSize(find.byType(OslerButton)).width, greaterThan(40));
  });

  testWidgets('an OslerButton still fills a column and hugs its label in a row',
      (t) async {
    await t.runAsync(loadFonts);
    await t.pumpWidget(app(Scaffold(
      body: Column(children: [
        SizedBox(
            width: 300,
            child: OslerButton(text: 'Save hours', onPressed: () {})),
        Row(children: [OslerButton(text: 'Go', onPressed: () {})]),
      ]),
    )));
    await settle(t);
    expect(t.takeException(), isNull);
    final buttons = find.byType(OslerButton);
    expect(t.getSize(buttons.at(0)).width, 300);
    final hug = t.getSize(buttons.at(1)).width;
    expect(hug, lessThan(150));
    expect(hug, greaterThan(30));
  });

  testWidgets('Schedule Timings: the edit icon opens the hours dialog',
      (t) async {
    await t.runAsync(loadFonts);
    size(t, const Size(412, 915)); // Pixel 7
    galleryRouter = defaultRoutes;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
    await t.pumpWidget(app(const ScheduleTimings()));
    await settle(t);
    t.takeException(); // the day list's own layout is not under test here
    await t.tap(findIcon(AppIcons.editCalendar).first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(OslerButton).hitTestable(), findsOneWidget);
    await shoot(t, 'schedule_hours_dialog');
  });
}
