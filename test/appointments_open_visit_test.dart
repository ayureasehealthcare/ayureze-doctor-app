// TestMu run 11 (2 Jan 2027): rows in Menu > Appointments couldn't be
// opened; the doctor could approve only from the patient page. A row now
// opens the visit page (the one the Patients list opens: Approve for a
// pending visit, read-only for a cancelled one), and the list is loaded
// again on the way back.
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/appointment/appointment_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    HttpOverrides.global = GalleryHttpOverrides();
  });

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('upcoming and past rows open their visit', (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.0;
    addTearDown(t.view.reset);
    rootBundle.clear();
    var loads = 0;
    galleryRouter = (method, uri) {
      if (uri.path.endsWith('/appointment_history')) loads++;
      return defaultRoutes(method, uri);
    };
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
    final opened = <int>[];
    await t.pumpWidget(MaterialApp(
      locale: const Locale('en', 'US'),
      supportedLocales: appLocales,
      localizationsDelegates: const [
        LanguageLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AppointmentHistoryScreen(
          openVisit: (context, id) async => opened.add(id)),
    ));
    await settle(t);
    expect(loads, 1);

    // A pending visit (Ravi Kumar, #42): the visit page has Approve.
    await t.tap(find.byKey(const ValueKey('appt-upcoming-42')));
    await settle(t);
    expect(opened, [42]);
    expect(loads, 2, reason: 'reloaded after the visit page closes');

    // Past tab: a rejected visit opens too (the visit page is read-only
    // for cancelled visits).
    await t.tap(find.byType(Tab).at(1));
    await settle(t);
    await t.tap(find.byKey(const ValueKey('appt-past-33')));
    await settle(t);
    expect(opened, [42, 33]);

    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}
