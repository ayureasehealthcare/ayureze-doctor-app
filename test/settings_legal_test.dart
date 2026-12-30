// Settings: Privacy policy and Terms come from the server (`GET setting`
// fields privacy_policy / terms_and_conditions, the admin panel's HTML).
// No text from the server: the rows stay hidden. With text: the rows show
// and open an in-app page with it; offline, the page says so with Retry.
// Fakes only: no request leaves the test.
import 'dart:async';

import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/setting.dart';
import 'package:doctro/screens/setting/Setting.dart';
import 'package:doctro/screens/setting/legal_page.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fixtures.dart';
import 'lively_test.dart' show contrast;

Widget _app(Widget home) => MaterialApp(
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

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Stands in for the web view: shows the HTML it was given as text.
Widget _fakeHtml(String html) =>
    SingleChildScrollView(child: Text(html, key: const ValueKey('legal-html')));

const _privacy = '<h1>Privacy</h1><p>Server privacy text</p>';
const _terms = '<h1>Terms</h1><p>Server terms text</p>';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
  });
  setUp(() => rootBundle.clear());
  tearDown(() {
    LivelyUi.reset();
    AppLook.dark = false;
  });

  Future<void> open(WidgetTester t, Future<LegalTexts?> Function() loader,
      {bool lively = false}) async {
    LivelyUi.debugOverride = lively;
    t.view.physicalSize = const Size(390, 1800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(SettingScreen(
      videoCallLoader: () async => false,
      videoCallUpdater: (_) async => true,
      legalLoader: loader,
      legalHtmlView: _fakeHtml,
    )));
    await _settle(t);
  }

  final privacyRow = find.byKey(const ValueKey('settings-privacy-policy'));
  final termsRow = find.byKey(const ValueKey('settings-terms'));

  group('Setting model', () {
    test('reads privacy_policy and terms_and_conditions', () {
      final s = Setting.fromJson({
        'success': true,
        'data': {
          'id': 1,
          'business_name': 'AyurEze',
          'privacy_policy': _privacy,
          'terms_and_conditions': _terms,
        },
      });
      expect(s.data?.businessName, 'AyurEze');
      expect(s.data?.privacyPolicy, _privacy);
      expect(s.data?.termsAndConditions, _terms);
      expect(s.data?.toJson()['privacy_policy'], _privacy);
    });

    test('missing or non-string fields are null', () {
      final d = Data.fromJson({'id': 1, 'privacy_policy': 3});
      expect(d.privacyPolicy, isNull);
      expect(d.termsAndConditions, isNull);
    });
  });

  group('rows', () {
    testWidgets('hidden when the server sent nothing', (t) async {
      await open(t, () async => null);
      expect(privacyRow, findsNothing);
      expect(termsRow, findsNothing);
      expect(find.text('Privacy Policy'), findsNothing);
    });

    testWidgets('hidden when the fields are empty or blank', (t) async {
      await open(
          t,
          () async =>
              const LegalTexts(privacyPolicy: '', termsAndConditions: '  \n'));
      expect(privacyRow, findsNothing);
      expect(termsRow, findsNothing);
    });

    testWidgets('hidden when loading fails', (t) async {
      await open(t, () async => throw Exception('offline'));
      expect(privacyRow, findsNothing);
      expect(termsRow, findsNothing);
    });

    testWidgets('each shows only when its page has text', (t) async {
      await open(t, () async => const LegalTexts(privacyPolicy: _privacy));
      expect(privacyRow, findsOneWidget);
      expect(termsRow, findsNothing);
    });

    for (final lively in [false, true]) {
      testWidgets('both show, 48 dp tall (lively: $lively)', (t) async {
        await open(
            t,
            () async => const LegalTexts(
                privacyPolicy: _privacy, termsAndConditions: _terms),
            lively: lively);
        expect(find.text('Privacy Policy'), findsOneWidget);
        expect(find.text('Terms & Conditions'), findsOneWidget);
        expect(t.getSize(privacyRow).height, greaterThanOrEqualTo(48));
        expect(t.getSize(termsRow).height, greaterThanOrEqualTo(48));
      });
    }
  });

  group('page', () {
    testWidgets('privacy row opens the server text', (t) async {
      await open(
          t,
          () async => const LegalTexts(
              privacyPolicy: _privacy, termsAndConditions: _terms));
      await t.tap(privacyRow);
      await _settle(t);
      expect(find.text(_privacy), findsOneWidget);
      // Title from the translation key.
      expect(find.widgetWithText(AppBar, 'Privacy Policy'), findsOneWidget);
    });

    testWidgets('terms row opens the server text', (t) async {
      await open(
          t,
          () async => const LegalTexts(
              privacyPolicy: _privacy, termsAndConditions: _terms));
      await t.tap(termsRow);
      await _settle(t);
      expect(find.text(_terms), findsOneWidget);
      expect(find.widgetWithText(AppBar, 'Terms & Conditions'), findsOneWidget);
    });

    testWidgets('loading, then offline message with Retry, then text',
        (t) async {
      var calls = 0;
      var offline = true;
      final first = Completer<void>();
      Future<String?> loader() async {
        calls++;
        if (calls == 1) await first.future;
        if (offline) throw Exception('offline');
        return _privacy;
      }

      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(LegalPage(
          title: 'Privacy Policy', loader: loader, htmlView: _fakeHtml)));
      await _settle(t); // translations load; the first fetch still waits
      expect(find.byKey(const ValueKey('legal-loading')), findsOneWidget);
      first.complete();
      await _settle(t);
      expect(find.byKey(const ValueKey('legal-error')), findsOneWidget);
      expect(find.textContaining("Couldn't open this page"), findsOneWidget);
      final retry = find.byKey(const ValueKey('legal-retry'));
      expect(t.getSize(retry).height, greaterThanOrEqualTo(48));

      offline = false;
      await t.tap(retry);
      await _settle(t);
      expect(calls, 2);
      expect(find.byKey(const ValueKey('legal-error')), findsNothing);
      expect(find.text(_privacy), findsOneWidget);
    });

    testWidgets('empty text counts as not available', (t) async {
      await t.pumpWidget(_app(LegalPage(
          title: 'Terms', loader: () async => '   ', htmlView: _fakeHtml)));
      await _settle(t);
      expect(find.byKey(const ValueKey('legal-error')), findsOneWidget);
      expect(find.byKey(const ValueKey('legal-html')), findsNothing);
    });
  });

  group('web view document', () {
    test('no scripts, server body kept, readable colours', () {
      for (final dark in [false, true]) {
        AppLook.dark = dark;
        final text = AyurezeTheme.textPrimary;
        final bg = AyurezeTheme.surface;
        expect(contrast(text, bg), greaterThanOrEqualTo(4.5), reason: '$dark');
        final doc = legalHtmlDocument(_privacy, text: text, background: bg);
        expect(doc, contains(_privacy));
        expect(doc, contains("default-src 'none'"));
        expect(doc, isNot(contains('script-src')));
      }
      AppLook.dark = false;
    });
  });
}
