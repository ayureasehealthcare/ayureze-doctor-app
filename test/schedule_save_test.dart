// TestMu phone run 5 (1 Jan 2027), Schedule Timings: after saving a day its
// row drew as a tall grey box until the screen was opened again; the edit
// dialog cut off its third time row; Ok then seemed to do nothing; and the
// server's "Timming updated" was shown as it came.
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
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
  group('slot times', () {
    test('picked times are wall-clock text, no time zone', () {
      expect(formatSlotTime(10, 0), '10:00 AM');
      expect(formatSlotTime(0, 5), '12:05 AM');
      expect(formatSlotTime(12, 30), '12:30 PM');
      expect(formatSlotTime(15, 30), '03:30 PM');
    });

    test('saved text reads back as the same time of day', () {
      expect(parseSlotTime('10:00 am'), const TimeOfDay(hour: 10, minute: 0));
      expect(parseSlotTime('03:30 PM'), const TimeOfDay(hour: 15, minute: 30));
      expect(parseSlotTime('12:00 am'), const TimeOfDay(hour: 0, minute: 0));
      expect(parseSlotTime('12:15 pm'), const TimeOfDay(hour: 12, minute: 15));
      expect(parseSlotTime('Start Time'), isNull);
      expect(parseSlotTime(null), isNull);
    });

    test("a day's period_list is read safely", () {
      expect(slotsOf('[{"start_time":"10:00 am","end_time":"10:30 am"}]'),
          [
            {'start_time': '10:00 am', 'end_time': '10:30 am'}
          ]);
      expect(slotsOf(null), isEmpty);
      expect(slotsOf('not json'), isEmpty);
      expect(slotsOf('{"a":1}'), isEmpty);
    });
  });

  group('saving a day', () {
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

    Map<String, Object?> day(int id, String name, List<List<String>> slots) => {
          'id': id,
          'doctor_id': 3,
          'day_index': name,
          'period_list': [
            for (final s in slots) {'start_time': s[0], 'end_time': s[1]}
          ],
          'status': 1,
        };

    testWidgets(
        'a day with more slots than the last day saves and redraws; the '
        "app's own words", (t) async {
      size(t, const Size(360, 640)); // a small phone
      var saves = 0;
      final week = [
        day(1, 'Sunday', [
          ['10:00 am', '10:30 am'],
          ['11:00 am', '11:30 am'],
          ['03:00 pm', '03:30 pm'],
        ]),
        day(7, 'Saturday', [
          ['10:00 am', '10:30 am'],
        ]),
      ];
      galleryRouter = (method, uri) {
        if (uri.path.endsWith('/working_hours')) {
          return {'success': true, 'data': week};
        }
        if (uri.path.endsWith('/update_time')) {
          saves++;
          return {'success': true, 'msg': 'Timming updated'};
        }
        return defaultRoutes(method, uri);
      };
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('PonnamKarthik/fluttertoast'), (_) async => true);
      await t.pumpWidget(app(const ScheduleTimings()));
      await settle(t);
      t.takeException();

      await t.tap(find.byTooltip('Edit hours').first);
      await settle(t);
      expect(t.takeException(), isNull);
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      // The third row is reachable: the dialog's times scroll.
      final third = find.byKey(const ValueKey('schedule-slot-2'));
      expect(third, findsOneWidget);
      await t.scrollUntilVisible(third, 80,
          scrollable: find
              .descendant(of: dialog, matching: find.byType(Scrollable))
              .first);
      expect(find.descendant(of: third, matching: find.text('03:00 pm')),
          findsOneWidget);

      await t.tap(find.text('Ok'));
      await settle(t);
      expect(t.takeException(), isNull,
          reason: 'the redraw after a save must not fail (grey box)');
      expect(find.byType(AlertDialog), findsNothing);
      expect(saves, 1);
      expect(find.text('Your hours are saved.'), findsOneWidget);
      expect(find.text('Timming updated'), findsNothing);
      // Every Sunday slot draws, and Saturday keeps its own one.
      final sunday = find.byKey(const ValueKey('schedule-day-0'));
      for (final time in ['10:00 am', '11:00 am', '03:00 pm', '03:30 pm']) {
        expect(find.descendant(of: sunday, matching: find.text(time)),
            findsOneWidget);
      }
      final saturday =
          find.byKey(const ValueKey('schedule-day-1'), skipOffstage: false);
      expect(
          find.descendant(
              of: saturday,
              matching: find.text('03:00 pm', skipOffstage: false)),
          findsNothing);
    });

    testWidgets('Cancel changes nothing on the page', (t) async {
      size(t, const Size(412, 915));
      galleryRouter = (method, uri) => uri.path.endsWith('/working_hours')
          ? {
              'success': true,
              'data': [
                day(1, 'Sunday', [
                  ['10:00 am', '10:30 am'],
                ]),
              ]
            }
          : defaultRoutes(method, uri);
      await t.pumpWidget(app(const ScheduleTimings()));
      await settle(t);
      t.takeException();
      await t.tap(find.byTooltip('Edit hours'));
      await settle(t);
      await t.tap(find.text('Add More'));
      await t.pump();
      expect(find.byKey(const ValueKey('schedule-slot-1')), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byType(AlertDialog), findsNothing);
      // The page still shows the one slot the server has.
      expect(find.text('10:00 am'), findsOneWidget);
      expect(find.text('Start Time'), findsNothing);
    });
  });
}
