// The visit page (patient detail), the patient's prescriptions list and one
// prescription, with the Lively look on, at 1.0x / 1.3x / 2.0x text on a
// 360 dp phone: nothing overflows, no tab label is cut and no word breaks
// in two (2x before: "Clinic · Mys/elf", "Decembe/r", "Prescri…"). And the
// Chats list shows skeleton rows while it loads (Lively only; the spinner
// with the flag off). Sample data only.
import 'dart:async';
import 'dart:io';

import 'package:doctro/chat/chat_contacts.dart';
import 'package:doctro/chat/pages/home_page.dart';
import 'package:doctro/chat/providers/home_provider.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/appointment/cancel_appointment.dart';
import 'package:doctro/screens/home%20page/patient_history_screen.dart';
import 'package:doctro/widgets/clay_ui.dart' show GlassCard;
import 'package:doctro/theme/lively_inputs.dart' show LivelySearchField;
import 'package:doctro/screens/home%20page/patient_information.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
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
import 'gallery/gallery_harness.dart' show loadFonts;
import 'patient_history_test.dart' show FakeGate, serviceWith, rxList;

const _docs = {
  'documents': [
    {
      'document_id': 'D1',
      'description': 'Complete blood count report December',
      'doc_type': 'lab_report',
      'created_at': '2026-11-02T08:00:00'
    }
  ]
};

const _rxOne = {
  'data': {
    'prescription_id': 'RX-OLD',
    'status': 'active',
    'diagnosis': 'Amlapitta with occasional heartburn after late dinners',
    'doctor_name': 'Dr. Test Vaidya',
    'created_at': '2026-10-01T10:00:00',
    'advice': 'Early light dinner; no tea after 6 pm.',
    'medicines': [
      {
        'medicine_name': 'Avipattikar churna',
        'dose': '1 tsp',
        'schedule': '1-0-1',
        'timing': 'before food',
        'duration': '15 days',
        'instructions': 'With lukewarm water'
      }
    ]
  }
};

void _phone(WidgetTester t, double scale, {double height = 800}) {
  t.view.physicalSize = Size(360, height);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

/// No word of [text] is broken across two lines: its box is at least as
/// wide as its widest word.
void _noWordBroken(WidgetTester t, String text) {
  final p = t.renderObject<RenderParagraph>(find.text(text));
  final scaler = p.textScaler;
  final style = (p.text as TextSpan).style;
  var widest = 0.0;
  for (final w in text.split(RegExp(r'\s+'))) {
    final tp = TextPainter(
        text: TextSpan(text: w, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler)
      ..layout();
    if (tp.width > widest) widest = tp.width;
    tp.dispose();
  }
  expect(p.size.width, greaterThanOrEqualTo(widest - 0.5),
      reason: '"$text" breaks a word');
}

/// [text] is drawn in full on one line (not cut or faded).
void _whole(WidgetTester t, String text) {
  final p = t.renderObject<RenderParagraph>(find.text(text));
  expect(p.didExceedMaxLines, isFalse, reason: '"$text" cut');
  expect(p.size.width,
      greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity) - 0.5),
      reason: '"$text" cut');
}

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 40)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Widget _app(Widget home) => MaterialApp(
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
    );

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
  });
  setUp(() {
    LivelyUi.reset();
    LivelyUi.debugOverride = true;
  });
  tearDown(LivelyUi.reset);

  group('prescriptions list and one prescription', () {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('x$scale: tabs whole, cards and the prescription fit',
          (t) async {
        await t.runAsync(loadFonts);
        _phone(t, scale, height: 1400);
        final gate = FakeGate((o) => o.path.endsWith('/RX-OLD')
            ? (200, _rxOne)
            : o.path.contains('documents')
                ? (200, _docs)
                : (200, rxList));
        await t.pumpWidget(MaterialApp(
            theme: AyurezeTheme.theme(),
            home: PatientHistoryScreen(
                patientId: 'uid-1',
                patientName: 'Test Patient',
                service: serviceWith(gate))));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        for (final label in ['Prescriptions', 'Documents', 'Intake']) {
          await t.ensureVisible(find.text(label));
          await t.pumpAndSettle();
          _whole(t, label);
        }
        _noWordBroken(t, 'Draft: not confirmed, not sent to the patient');
        // Documents: the title keeps its words whole beside / above Open.
        await t.ensureVisible(find.byKey(const ValueKey('hist-tab-docs')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('hist-tab-docs')));
        await t.pumpAndSettle();
        _noWordBroken(t, 'Complete blood count report December');
        expect(find.byKey(const ValueKey('hist-doc-open-D1')), findsOneWidget);
        expect(t.takeException(), isNull);
        // One prescription.
        await t.ensureVisible(find.byKey(const ValueKey('hist-tab-rx')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('hist-tab-rx')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('hist-rx-RX-OLD')));
        await t.pumpAndSettle();
        expect(find.byType(PrescriptionHistoryScreen), findsOneWidget);
        _noWordBroken(
            t, 'Amlapitta with occasional heartburn after late dinners');
        _noWordBroken(t, 'Avipattikar churna');
        expect(t.takeException(), isNull);
      });
    }
  });

  group('visit page (patient detail)', () {
    setUpAll(() async {
      await setupGalleryFirebase();
      HttpOverrides.global = GalleryHttpOverrides();
      galleryRouter = defaultRoutes;
    });
    tearDownAll(() => HttpOverrides.global = null);

    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('x$scale: header and facts keep their words whole',
          (t) async {
        await t.runAsync(loadFonts);
        rootBundle.clear();
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            const MethodChannel('PonnamKarthik/fluttertoast'),
            (call) async => true);
        _phone(t, scale, height: 1600);
        await t.pumpWidget(Provider<HomeProvider>(
            create: (_) =>
                HomeProvider(firebaseFirestore: FakeFirestore(const {})),
            child: _app(patientDetailsScreen(id: 41))));
        await _settle(t);
        expect(t.takeException(), isNull);
        // The fixture visit: "Clinic · Myself", booking id #AYZ-104231.
        final facts = find.textContaining('Clinic');
        expect(facts, findsWidgets);
        final fact = (t.widget<Text>(facts.first)).data!;
        _noWordBroken(t, fact);
        final booking = find.textContaining('AYZ-104231');
        expect(booking, findsOneWidget);
        _noWordBroken(t, t.widget<Text>(booking).data!);
        // Large text: the three facts one under the other.
        final amount = t.getTopLeft(find.text('₹600'));
        final clinic = t.getTopLeft(facts.first);
        if (scale >= 2.0) {
          expect(clinic.dy, greaterThan(amount.dy + 20));
        } else {
          expect((clinic.dy - amount.dy).abs(), lessThan(40));
        }
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      });
    }
  });

  group('Cancelled appointments (Lively sweep)', () {
    setUpAll(() async {
      await setupGalleryFirebase();
      HttpOverrides.global = GalleryHttpOverrides();
      galleryRouter = defaultRoutes;
    });
    tearDownAll(() => HttpOverrides.global = null);

    for (final on in [true, false]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('lively $on x$scale: blocks and the Lively search',
            (t) async {
          LivelyUi.debugOverride = on;
          await t.runAsync(loadFonts);
          rootBundle.clear();
          _phone(t, scale, height: 1600);
          await t.pumpWidget(_app(CancelAppointmentScreen()));
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.byType(LivelySearchField),
              on ? findsOneWidget : findsNothing);
          final row = t
              .widget<GlassCard>(find.byKey(const ValueKey('cancelled-row-0')));
          expect(row.livelyBlock, on ? isNotNull : isNull);
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 1));
        });
      }
    }

    // TestMu phone check 1 Jan: the title was cut ("Canceled Appointme…").
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('x$scale: the title is whole and spelt "Cancelled"',
          (t) async {
        LivelyUi.debugOverride = true;
        await t.runAsync(loadFonts);
        rootBundle.clear();
        _phone(t, scale, height: 1600);
        await t.pumpWidget(_app(CancelAppointmentScreen()));
        await _settle(t);
        expect(t.takeException(), isNull);
        final title = find.descendant(
            of: find.byKey(const ValueKey('cancelled-title')),
            matching: find.text('Cancelled Appointments'));
        expect(title, findsOneWidget);
        final p = t.renderObject<RenderParagraph>(title);
        expect(p.didExceedMaxLines, isFalse);
        expect(
            p.size.width,
            greaterThanOrEqualTo(
                p.getMaxIntrinsicWidth(double.infinity) - 0.5));
        final r = t.getRect(title);
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(360));
        expect(find.textContaining('Canceled'), findsNothing);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      });
    }
  });

  group('Chats while loading', () {
    Future<Completer<List<ChatContact>>> open(WidgetTester t) async {
      rootBundle.clear();
      final wait = Completer<List<ChatContact>>();
      await t.pumpWidget(_app(HomePage(loadContacts: (_) => wait.future)));
      await _settle(t, 4); // the translations load first
      return wait;
    }

    testWidgets('Lively: skeleton rows, no spinner; then the list', (t) async {
      final wait = await open(t);
      expect(find.byKey(const ValueKey('chat-list-skeleton')), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      wait.complete(const []);
      await _settle(t, 4);
      expect(find.byKey(const ValueKey('chat-list-skeleton')), findsNothing);
      expect(find.byKey(const ValueKey('chat-list-empty')), findsOneWidget);
    });

    testWidgets('flag off: the spinner as before', (t) async {
      LivelyUi.debugOverride = false;
      final wait = await open(t);
      expect(find.byKey(const ValueKey('chat-list-skeleton')), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      wait.complete(const []);
      await _settle(t, 4);
    });

    testWidgets('reduce motion: the skeleton stands still', (t) async {
      rootBundle.clear();
      final wait = Completer<List<ChatContact>>();
      await t.pumpWidget(MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _app(HomePage(loadContacts: (_) => wait.future))));
      await _settle(t, 4);
      expect(find.byKey(const ValueKey('chat-list-skeleton')), findsOneWidget);
      expect(t.binding.hasScheduledFrame, isFalse);
      wait.complete(const []);
      await _settle(t, 4);
    });
  });
}
