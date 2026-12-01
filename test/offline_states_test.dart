// The appointment list and notifications, opened with the phone offline,
// end on a message with "Try again" instead of a spinner that never stops.
// (The gallery caught the original bug, but normal runs skip the gallery.)
import 'dart:io';

import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/appointment/appointment_history.dart';
import 'package:doctro/screens/notification/notifications.dart';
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

  Future<void> openOffline(WidgetTester t, Widget screen) async {
    rootBundle.clear();
    galleryRouter = (_, __) => offline;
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
      home: screen,
    ));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  for (final (name, build) in <(String, Widget Function())>[
    ('appointment history', () => AppointmentHistoryScreen()),
    ('notifications', () => NotificationsScreen()),
  ]) {
    testWidgets('$name offline: Try again, no endless spinner', (t) async {
      await openOffline(t, build());
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final retry = find.byKey(const ValueKey('empty-state-action'));
      expect(retry, findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      // No "0 total appointments" while nothing could be loaded.
      expect(find.textContaining('total appointments'), findsNothing);

      // Back online: Try again loads the list.
      galleryRouter = defaultRoutes;
      await t.tap(retry);
      for (var i = 0; i < 10; i++) {
        await t
            .runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
        await t.pump(const Duration(milliseconds: 120));
      }
      expect(retry, findsNothing);
      if (name == 'appointment history') {
        expect(find.textContaining('total appointments'), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  }
}
