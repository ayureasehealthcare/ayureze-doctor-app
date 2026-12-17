// Signed-out journeys: no account, no server writes. The sign-in form is
// only ever submitted with input it must refuse on the phone.

import 'dart:convert';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/helpers/navigator_key.dart';
import 'package:doctro/localization/localization_constant.dart' as l10n;
import 'package:doctro/main.dart' show MyApp;
import 'package:doctro/screens/auth/SignIn.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/harness.dart';

/// The app's text for [code], English underneath (as the app shows it).
Future<Map<String, dynamic>> strings(String code) async {
  Future<Map<String, dynamic>> read(String c) async {
    final raw =
        await rootBundle.loadString('lib/localization/language/$c.json');
    return json.decode(raw.startsWith('\uFEFF') ? raw.substring(1) : raw)
        as Map<String, dynamic>;
  }

  final en = await read('en');
  return code == 'en' ? en : {...en, ...await read(code)};
}

Future<void> _openSignIn(WidgetTester tester) async {
  await resetDevice();
  await bootApp(tester);
  await pumpUntil(tester, find.byType(SignIn));
  await settle(tester);
}

Finder _field(int i) => find.descendant(
    of: find.byType(OslerInput).at(i), matching: find.byType(EditableText));

/// Taps Login. Only called while the form holds input the validators
/// refuse, so nothing is sent.
Future<void> _tapLogin(WidgetTester tester) async {
  final button = find.byType(OslerButton).first;
  await tester.ensureVisible(button);
  await tester.tap(button);
  await settle(tester, total: const Duration(milliseconds: 600));
}

void signedOutJourneys() {
  group('signed out', () {
    journey('cold start opens the sign-in screen', (tester) async {
      final started = DateTime.now();
      await _openSignIn(tester);
      final en = await strings('en');
      expect(find.text(en[AppString.login_heading] as String), findsOneWidget);
      debugPrint('[journey] cold start to sign-in: '
          '${DateTime.now().difference(started).inMilliseconds} ms');
      await shot(tester, 'signin_cold_start');
    });

    journey('sign-in refuses bad input without submitting', (tester) async {
      await _openSignIn(tester);
      final en = await strings('en');

      // Empty form: both fields complain, nothing is sent.
      await _tapLogin(tester);
      expect(find.text(en[AppString.please_enter_email] as String),
          findsOneWidget);
      expect(find.text(en[AppString.please_enter_password] as String),
          findsOneWidget);
      await shot(tester, 'signin_empty_errors');

      // Not an email: refused on the phone. The password stays empty, so
      // the form can never pass validation.
      await tester.enterText(_field(0), 'not-an-email');
      await _tapLogin(tester);
      expect(find.text(en[AppString.please_enter_valid_email] as String),
          findsOneWidget);
      expect(find.text(en[AppString.please_enter_password] as String),
          findsOneWidget);
      expect(find.byType(SignIn), findsOneWidget);
      await shot(tester, 'signin_invalid_email');
    });

    journey('labels and icons render', (tester) async {
      await _openSignIn(tester);
      final en = await strings('en');
      for (final key in [
        AppString.login_heading,
        AppString.login_to_your_account,
        AppString.login_email_hint,
        AppString.login_password_hint,
        AppString.login_forgot_password,
        AppString.login_button,
      ]) {
        expect(find.text(en[key] as String), findsWidgets, reason: key);
      }
      // No text shows a missing translation.
      expect(find.textContaining('null'), findsNothing);
      // Icons and images (field icons, the doctor photo, Google mark).
      expect(find.byType(OslerInput), findsNWidgets(2));
      expect(find.byType(Image), findsWidgets);
      for (final e in find.byType(Image).evaluate()) {
        final size = e.size;
        expect(size != null && size.width > 0 && size.height > 0, isTrue,
            reason: 'an image painted at zero size');
      }
      await shot(tester, 'signin_labels_icons');

      // Forgot password opens and closes (read-only: nothing is sent).
      final forgot = find.text(en[AppString.login_forgot_password] as String);
      await tester.ensureVisible(forgot);
      await tester.tap(forgot);
      await settle(tester);
      await shot(tester, 'forgot_password');
      navigatorKey.currentState!.pop();
      await settle(tester);
      expect(find.byType(SignIn), findsOneWidget);
    });

    journey('language: English, Tamil and Hindi', (tester) async {
      await _openSignIn(tester);
      try {
        for (final code in ['en', 'ta', 'hi']) {
          final text = await strings(code);
          final context = navigatorKey.currentContext!;
          // ignore: use_build_context_synchronously
          MyApp.setLocale(context, await l10n.setLocale(code));
          await settle(tester);
          expect(find.text(text[AppString.login_heading] as String),
              findsOneWidget,
              reason: 'sign-in heading in $code');
          expect(
              find.text(text[AppString.login_button] as String), findsWidgets,
              reason: 'login button in $code');
          await _tapLogin(tester);
          expect(find.text(text[AppString.please_enter_email] as String),
              findsOneWidget,
              reason: 'validation message in $code');
          await shot(tester, 'signin_$code');
        }
      } finally {
        final context = navigatorKey.currentContext;
        final en = await l10n.setLocale('en');
        // ignore: use_build_context_synchronously
        if (context != null) MyApp.setLocale(context, en);
        await settle(tester);
      }
    });

    journey('dark mode and large text do not overflow', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      await _openSignIn(tester);
      await shot(tester, 'signin_dark_large_text');
      // Scroll the whole form: overflow is reported as a Flutter error,
      // which fails this journey.
      await tester.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -600));
      await settle(tester);
      await _tapLogin(tester);
      await shot(tester, 'signin_dark_large_text_errors');

      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      await settle(tester);
      await shot(tester, 'signin_dark_text_200');
    });

    journey('reduced motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await _openSignIn(tester);
      final context = tester.element(find.byType(SignIn));
      expect(MediaQuery.disableAnimationsOf(context), isTrue);
      final en = await strings('en');
      final forgot = find.text(en[AppString.login_forgot_password] as String);
      await tester.ensureVisible(forgot);
      await tester.tap(forgot);
      await settle(tester);
      navigatorKey.currentState!.pop();
      await settle(tester);
      expect(find.byType(SignIn), findsOneWidget);
      await shot(tester, 'signin_reduced_motion');
    });
  });
}
