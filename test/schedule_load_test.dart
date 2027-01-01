// Phone recording 31 Dec (flag doctor_lively_ui_enabled): Schedule showed
// "Try again" instead of the week. The working hours are read as the
// server sends them (numbers as text, period_list as text or a list); a
// refusal is a failed load; a reply the app cannot read no longer makes the
// error handler throw (which left the week empty with "Try again").
import 'dart:io';

import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/working_hours.dart';
import 'package:doctro/screens/schedule/ScheduleTimings.dart';
import 'package:doctro/theme/lively.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_http.dart';
import 'gallery/fixtures.dart';
import 'gallery/gallery_harness.dart';

void main() {
  group('reading the week', () {
    test('numbers as text and period_list as a list are read', () {
      final w = Workinghours.fromJson({
        'success': true,
        'data': [
          {
            'id': '7',
            'doctor_id': 3,
            'day_index': 'Monday',
            'period_list': [
              {'start_time': '09:00 am', 'end_time': '01:00 pm'}
            ],
            'status': '1',
          },
          'not a day',
        ],
      });
      expect(w.data, hasLength(1));
      final d = w.data!.single;
      expect(d.id, 7);
      expect(d.status, 1);
      expect(d.periodList, contains('09:00 am'));
    });

    test('no days: an empty week; a refusal: no data', () {
      expect(
          Workinghours.fromJson({'success': true, 'data': null}).data, isEmpty);
      expect(Workinghours.fromJson({'success': false, 'msg': 'No doctor'}).data,
          isNull);
    });
  });

  group('the screen', () {
    setUpAll(() async {
      SharedPreferences.setMockInitialValues(doctorPrefs);
      await SharedPreferenceHelper.init();
      HttpOverrides.global = GalleryHttpOverrides();
    });
    setUp(() {
      rootBundle.clear();
      LivelyUi.debugOverride = true;
    });
    tearDown(() {
      galleryRouter = defaultRoutes;
      LivelyUi.reset();
    });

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

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 10; i++) {
        await t
            .runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 120));
      }
    }

    Future<void> open(WidgetTester t, Object? Function() hours) async {
      size(t, const Size(412, 915));
      galleryRouter = (method, uri) => uri.path.endsWith('/working_hours')
          ? hours()
          : defaultRoutes(method, uri);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
      await t.pumpWidget(app(const ScheduleTimings()));
      await settle(t);
    }

    testWidgets('a week sent with numbers as text shows its days', (t) async {
      await open(
          t,
          () => {
                'success': true,
                'data': [
                  for (final (i, day) in [(1, 'Monday'), (2, 'Tuesday')])
                    {
                      'id': '$i',
                      'doctor_id': '3',
                      'day_index': day,
                      'period_list': [
                        {'start_time': '09:00 am', 'end_time': '01:00 pm'}
                      ],
                      'status': '1',
                    }
                ],
              });
      t.takeException();
      expect(find.byKey(const ValueKey('schedule-load-failed')), findsNothing);
      expect(find.byKey(const ValueKey('schedule-empty')), findsNothing);
      expect(find.byKey(const ValueKey('schedule-day-0')), findsOneWidget);
      expect(find.text('Tuesday'), findsWidgets);
    });

    testWidgets('a refusal is a failed load with Try again', (t) async {
      await open(t, () => {'success': false, 'msg': 'Doctor not found'});
      t.takeException();
      expect(
          find.byKey(const ValueKey('schedule-load-failed')), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byKey(const ValueKey('schedule-empty')), findsNothing);
    });

    // TestMu phone check 1 Jan: an empty week showed the "Add time slots"
    // line with a "Try again" button (a failure's button on an empty week).
    testWidgets('an empty week: no Try again, the real next step instead',
        (t) async {
      await open(t, () => {'success': true, 'data': []});
      t.takeException();
      expect(find.byKey(const ValueKey('schedule-load-failed')), findsNothing);
      final empty = find.byKey(const ValueKey('schedule-empty'));
      expect(empty, findsOneWidget);
      expect(find.text('Try again'), findsNothing);
      expect(
          find.descendant(
              of: empty, matching: find.text('Ask support to set up my week')),
          findsOneWidget);
      expect(
          find.descendant(
              of: empty, matching: find.textContaining("isn't open yet")),
          findsOneWidget);
      // The 7 days show, off (they can be switched on once the server has
      // them; it now adds the week for a doctor with none).
      for (var i = 0; i < 7; i++) {
        expect(find.byKey(ValueKey('schedule-day-$i'), skipOffstage: false),
            findsOneWidget);
        expect(find.byKey(ValueKey('schedule-day-off-$i'), skipOffstage: false),
            findsOneWidget);
      }
      for (final d in ['Sunday', 'Wednesday', 'Saturday']) {
        expect(find.text(d, skipOffstage: false), findsWidgets);
      }
      // A day the server doesn't have can't be saved: no editor, a note.
      await t.tap(find.byTooltip('Edit hours').first);
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('the week the server adds (7 days, off, with ids) opens',
        (t) async {
      await open(
          t,
          () => {
                'success': true,
                'data': [
                  for (final (i, day) in [
                    'Sunday',
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                    'Saturday'
                  ].indexed)
                    {
                      'id': 100 + i,
                      'doctor_id': 3,
                      'day_index': day,
                      'period_list': '[]',
                      'status': 0,
                    }
                ],
              });
      t.takeException();
      expect(find.byKey(const ValueKey('schedule-empty')), findsNothing);
      expect(find.byKey(const ValueKey('schedule-day-off-0')), findsOneWidget);
      await t.tap(find.byTooltip('Edit hours').first);
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('a day with no times yet opens for adding times', (t) async {
      await open(
          t,
          () => {
                'success': true,
                'data': [
                  {
                    'id': '9',
                    'doctor_id': '3',
                    'day_index': 'Monday',
                    'period_list': [],
                    'status': '1',
                  }
                ],
              });
      t.takeException();
      expect(find.byKey(const ValueKey('schedule-day-0')), findsOneWidget);
      await t.tap(find.byTooltip('Edit hours'));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });
}
