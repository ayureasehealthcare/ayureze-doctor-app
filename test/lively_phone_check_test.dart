// Look fixes from the Lively phone check (TestMu, 30 Dec): the sign-in
// heading broke "Welcome" in two at 1.3x beside the photo; the sign-up
// phone hint was cut ("Enter phone ...") and the gender hint was drawn bold
// and clipped to "Select Your" at 1.3x; the drawer avatar was green on the
// green header (only the letters showed).
import 'package:doctro/chat/providers/auth_provider.dart' as chat;
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/auth/SignIn.dart';
import 'package:doctro/screens/auth/signup.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/theme_provider.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_firebase.dart';
import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';
import 'dart:io' show HttpOverrides;
import 'gallery/gallery_harness.dart' show loadFonts;
import 'lively_test.dart' show contrast;

late SharedPreferences _prefs;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pump(WidgetTester t, Widget home, double width, double scale,
    {double height = 1400}) async {
  t.view.physicalSize = Size(width, height);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  rootBundle.clear();
  // Toasts (a refused settings call at start) have no platform here.
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
  await t.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<chat.AuthProvider>(
          create: (_) => chat.AuthProvider(
              firebaseAuth: galleryAuth(),
              prefs: _prefs,
              firebaseFirestore: FakeFirestore({}))),
      ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
    ],
    child: MaterialApp(
      theme: AyurezeTheme.theme(),
      locale: const Locale('en', 'US'),
      supportedLocales: appLocales,
      localizationsDelegates: const [
        LanguageLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: home,
    ),
  ));
  await _settle(t);
}

RenderParagraph _para(WidgetTester t, String text) =>
    t.renderObject<RenderParagraph>(find.text(text).first);

/// Lines the paragraph is drawn in, laid out as the paragraph is.
int _lines(RenderParagraph p) {
  final tp = TextPainter(
      text: p.text,
      textDirection: TextDirection.ltr,
      textScaler: p.textScaler)
    ..layout(maxWidth: p.constraints.maxWidth);
  final n = tp.computeLineMetrics().length;
  tp.dispose();
  return n;
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    _prefs = await SharedPreferences.getInstance();
    await setupGalleryFirebase();
    HttpOverrides.global = GalleryHttpOverrides();
  });
  setUp(() {
    LivelyUi.reset();
    CoreFlags.setForTest(const {});
    LivelyUi.debugOverride = true;
  });
  tearDown(() {
    LivelyUi.reset();
    AppLook.dark = false;
  });

  test('longest word width grows with the text size', () {
    const style = TextStyle(fontSize: 32);
    final a = signInLongestWordWidth(
        'Welcome Doctor', style, const TextScaler.linear(1));
    final b = signInLongestWordWidth(
        'Welcome Doctor', style, const TextScaler.linear(1.3));
    expect(b, greaterThan(a));
    expect(signInLongestWordWidth('', style, TextScaler.noScaling), 0);
  });

  for (final width in [360.0, 411.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('sign-in heading never breaks a word ($width dp, ${scale}x)',
          (t) async {
        await t.runAsync(loadFonts);
        await _pump(t, SignIn(), width, scale);
        final heading = find.text('Welcome Doctor');
        expect(heading, findsOneWidget);
        // Two words: at most two lines (a broken word makes three).
        expect(_lines(_para(t, 'Welcome Doctor')), lessThanOrEqualTo(2));
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('sign-in keeps the photo at 1.0x on a 411 dp phone', (t) async {
    await t.runAsync(loadFonts);
    await _pump(t, SignIn(), 411, 1.0);
    expect(
        find.byWidgetPredicate((w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.contains('confident-doctor')),
        findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('sign-up hints are whole at ${scale}x (411 dp)', (t) async {
      await t.runAsync(loadFonts);
      await _pump(t, CreateAccount(), 411, scale, height: 2400);
      final phone = _para(t, '10-digit number');
      expect(phone.didExceedMaxLines, isFalse, reason: 'phone hint cut');
      final gender = find.descendant(
          of: find.byType(DropdownButtonFormField<String>),
          matching: find.byType(Text));
      final p = t.renderObject<RenderParagraph>(gender.first);
      expect(p.didExceedMaxLines, isFalse, reason: 'gender hint cut');
      expect(p.text.style?.fontWeight, FontWeight.w400);
      expect(t.takeException(), isNull);
    });
  }

  // Phone check (dark, 2026-12-30): the country code showed "+9'" cut.
  for (final width in [360.0, 411.0]) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('sign-up country code "+971" fits ($width dp, ${scale}x)',
          (t) async {
        await t.runAsync(loadFonts);
        await _pump(t, CreateAccount(), width, scale, height: 2400);
        final code = find.text('+91');
        expect(code, findsWidgets);
        final box = t.getSize(code.first);
        final style = DefaultTextStyle.of(t.element(code.first)).style.merge(
            (t.widget(code.first) is EditableText)
                ? (t.widget(code.first) as EditableText).style
                : (t.widget(code.first) as Text).style);
        final painter = TextPainter(
            text: TextSpan(text: '+971', style: style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(t.element(code.first)))
          ..layout();
        expect(painter.width, lessThanOrEqualTo(box.width),
            reason: 'code field too narrow');
      });
    }
  }

  for (final dark in [false, true]) {
    testWidgets('drawer avatar is a light circle on the header (dark: $dark)',
        (t) async {
      AppLook.dark = dark;
      await _prefs.setString('name', 'Dr. Meena Rao');
      final key = GlobalKey<ScaffoldState>();
      await _pump(
          t,
          Scaffold(
              key: key,
              drawer: const ModernDrawer(),
              body: const Text('desk')),
          390,
          1.0);
      key.currentState!.openDrawer();
      await _settle(t);
      final avatar = t.widget<PersonAvatar>(find.byType(PersonAvatar));
      expect(avatar.onBlock, isTrue);
      final header = LivelyBlock.deepGreen.fill;
      expect(contrast(PersonAvatar.onBlockFill, header),
          greaterThanOrEqualTo(3.0));
      expect(
          contrast(PersonAvatar.onBlockInk, PersonAvatar.onBlockFill),
          greaterThanOrEqualTo(4.5));
      // Rows are colour blocks; logout is not (red keeps its meaning).
      final rows = find.descendant(
          of: find.byType(ModernDrawer), matching: find.byType(ListTile));
      expect(rows, findsWidgets);
      final logout = find.ancestor(
          of: find.text('Logout'), matching: find.byType(Container));
      final fills = t
          .widgetList<Container>(logout)
          .map((c) => (c.decoration as BoxDecoration?)?.color)
          .whereType<Color>();
      for (final c in fills) {
        expect(LivelyBlock.values.map((b) => b.fill), isNot(contains(c)));
      }
    });
  }
}
