// Profile & Registration went red ("There should be exactly one item with
// [DropdownButton]'s value: male") for doctors who signed up in the app:
// sign-up stores gender "male", the form lists "Male". Seen on Appetize,
// 3 Dec 2026, with a doctor created through the app's own sign-up.
import 'dart:io';

import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/screens/auth/professional_registration_screen.dart';
import 'package:doctro/widgets/osler_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';

void main() {
  group('matchingDropdownItem', () {
    const genders = ['Male', 'Female', 'Other'];

    test('finds the item whatever the case', () {
      expect(matchingDropdownItem(genders, 'male'), 'Male');
      expect(matchingDropdownItem(genders, 'FEMALE '), 'Female');
      expect(matchingDropdownItem(genders, 'Other'), 'Other');
      expect(matchingDropdownItem(['male', 'female'], 'Male'), 'male');
    });

    test('anything else is no selection', () {
      expect(matchingDropdownItem(genders, null), isNull);
      expect(matchingDropdownItem(genders, ''), isNull);
      expect(matchingDropdownItem(genders, 'unknown'), isNull);
    });
  });

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    HttpOverrides.global = GalleryHttpOverrides();
  });

  for (final (stored, shown) in [
    ('male', 'Male'),
    ('Female', 'Female'),
    ('nonbinary', null),
  ]) {
    testWidgets('the form opens with gender "$stored" from the server',
        (t) async {
      rootBundle.clear();
      galleryRouter = (method, uri) {
        if (uri.path.endsWith('/doctor_profile')) {
          final data = Map<String, dynamic>.from(doctorProfile['data'] as Map)
            ..['gender'] = stored
            ..remove('certificate');
          return {...doctorProfile, 'data': data};
        }
        return defaultRoutes(method, uri);
      };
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
        home: const ProfessionalRegistrationScreen(),
      ));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 120));
      }

      expect(t.takeException(), isNull);
      final genderBox = find.byWidgetPredicate((w) =>
          w is DropdownButton<String> &&
          (w.items ?? []).any((i) => i.value == 'Male'));
      expect(genderBox, findsOneWidget);
      expect(t.widget<DropdownButton<String>>(genderBox).value, shown);
    });
  }

  testWidgets('date of birth shows in full on a phone-width screen',
      (t) async {
    // Side by side with Gender, "01-01-2000" was cut to "01-01-200".
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    rootBundle.clear();
    galleryRouter = (method, uri) {
      if (uri.path.endsWith('/doctor_profile')) {
        final data = Map<String, dynamic>.from(doctorProfile['data'] as Map)
          ..['dob'] = '2000-01-01'
          ..remove('certificate');
        return {...doctorProfile, 'data': data};
      }
      return defaultRoutes(method, uri);
    };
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
      home: const ProfessionalRegistrationScreen(),
    ));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 120));
    }
    expect(t.takeException(), isNull);
    final dob = find.byKey(const ValueKey('profile-dob'));
    await t.ensureVisible(dob);
    await t.pump();
    final field = find.descendant(of: dob, matching: find.byType(EditableText));
    expect(t.widget<EditableText>(field).controller.text, '01-01-2000');
    final painter = TextPainter(
      text: TextSpan(
          text: '01-01-2000', style: t.widget<EditableText>(field).style),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(t.getSize(field).width, greaterThan(painter.width + 8));
  });
}
