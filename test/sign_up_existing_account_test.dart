// The sign-up loop (phone check, 30 Dec): an e-mail/password sign-in with no
// doctor account yet got "Create one first" at sign-in and "This email
// already has an account" at sign-up. Sign-up now opens the existing
// sign-in with the entered password and carries on; a wrong password gets
// one plain message with a reset; sign-in's message offers sign-up with the
// e-mail filled in.
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/auth/forgotpassword.dart';
import 'package:doctro/screens/auth/sign_up_prompts.dart';
import 'package:doctro/screens/auth/signup.dart';
import 'package:doctro/services/core_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
    await t.pump(const Duration(milliseconds: 120));
  }
}

Never _fail(String code) => throw FirebaseAuthException(code: code);

void main() {
  group('signUpFirebase', () {
    test('a new e-mail makes a new sign-in; no sign-in is tried', () async {
      var signIns = 0;
      expect(
          await signUpFirebase(
              create: () async {}, signIn: () async => signIns++),
          SignUpFirebaseResult.created);
      expect(signIns, 0);
    });

    test('an existing e-mail with the right password carries on', () async {
      var signIns = 0;
      expect(
          await signUpFirebase(
              create: () async => _fail('email-already-in-use'),
              signIn: () async => signIns++),
          SignUpFirebaseResult.existing);
      expect(signIns, 1);
    });

    for (final code in [
      'wrong-password',
      'invalid-credential',
      'INVALID_LOGIN_CREDENTIALS'
    ]) {
      test('an existing e-mail with a wrong password ($code)', () async {
        expect(
            await signUpFirebase(
                create: () async => _fail('email-already-in-use'),
                signIn: () async => _fail(code)),
            SignUpFirebaseResult.wrongPassword);
      });
    }

    test('other answers', () async {
      Future<SignUpFirebaseResult> make(String code) => signUpFirebase(
          create: () async => _fail(code), signIn: () async {});
      expect(await make('weak-password'), SignUpFirebaseResult.weakPassword);
      expect(await make('invalid-email'), SignUpFirebaseResult.badEmail);
      expect(
          await make('too-many-requests'), SignUpFirebaseResult.tooManyTries);
      expect(await make('network-request-failed'), SignUpFirebaseResult.failed);
      expect(
          await signUpFirebase(
              create: () async => _fail('email-already-in-use'),
              signIn: () async => _fail('user-disabled')),
          SignUpFirebaseResult.failed);
    });
  });

  group('prompts', () {
    setUpAll(() async {
      SharedPreferences.setMockInitialValues(doctorPrefs);
      await SharedPreferenceHelper.init();
      HttpOverrides.global = GalleryHttpOverrides();
    });

    Future<void> open(WidgetTester t, void Function(BuildContext) show) async {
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
        home: Builder(
            builder: (c) => Scaffold(
                body: TextButton(
                    onPressed: () => show(c), child: const Text('go')))),
      ));
      await _settle(t);
      await t.tap(find.text('go'));
      await _settle(t);
    }

    testWidgets('wrong password: one plain message and a reset', (t) async {
      await open(t, (c) => showExistingSignInDialog(c));
      expect(
          find.text(
              'This email already has a sign-in. Enter its password, or reset it.'),
          findsOneWidget);
      await t.tap(find.text('Reset password'));
      await _settle(t);
      expect(find.byType(ForgotPasswordScreen), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('no doctor account: sign-up opens with the e-mail filled in',
        (t) async {
      await open(t, (c) => showNoDoctorAccountDialog(c, ' d@b.co '));
      expect(
          find.text(
              'No AyurEze doctor account uses this sign-in yet. Create one first.'),
          findsOneWidget);
      await t.tap(find.text('Create account'));
      await _settle(t);
      expect(find.byType(CreateAccount), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'd@b.co'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('either prompt closes with Cancel', (t) async {
      await open(t, (c) => showNoDoctorAccountDialog(c, 'd@b.co'));
      await t.tap(find.text('Cancel'));
      await _settle(t);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(CreateAccount), findsNothing);
    });
  });
}
