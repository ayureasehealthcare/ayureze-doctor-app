// Phone check (TestMu, 30 Dec): on sign-up's Clinical Profile the summary
// ran a long email past the card ("...@example.co" cut at the screen edge).
// The value now wraps inside the card; section titles ("Professional
// Credentials") wrap too at 1.3x on a 360 dp phone.
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/auth/professional_registration_screen.dart';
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

  const email = 'audit-doctor-20261223@example.com';
  for (final scale in [1.0, 1.3]) {
    testWidgets('a long email fits the summary card at ${scale}x', (t) async {
      t.view.physicalSize = const Size(360, 1400);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      rootBundle.clear();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
      await t.pumpWidget(MaterialApp(
        locale: const Locale('en', 'US'),
        supportedLocales: appLocales,
        localizationsDelegates: const [
          LanguageLocalization.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const ProfessionalRegistrationScreen(personalData: {
          'name': 'TEST Doctor',
          'email': email,
          'dob': '01-01-2002',
          'gender': 'Male',
          'phone': '0000000000',
          'password': 'x',
          'phone_code': '+91',
        }),
      ));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 120));
      }

      expect(t.takeException(), isNull);
      final value = find.text(email);
      expect(value, findsOneWidget);
      // Drawn inside the screen, not past its right edge.
      expect(t.getRect(value).right, lessThanOrEqualTo(360));
    });
  }
}
