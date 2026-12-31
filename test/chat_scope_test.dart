// Chats lists only the signed-in doctor's own patients (from the server's
// visit list), search stays inside that list, and nothing in the app lists
// people from the chat store by type.
import 'dart:io';

import 'package:doctro/chat/chat_contacts.dart';
import 'package:doctro/chat/pages/home_page.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/appointment_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fixtures.dart';

AppointmentHistory _history() => AppointmentHistory.fromJson({
      'success': true,
      'data': {
        'upcoming_appointment': [
          {
            'id': 10,
            'date': '2027-01-04',
            'user_id': 1,
            'patient_name': 'Patient One',
            'user': {'id': 1, 'fullImage': '', 'firebase_uid': 'uidOne'},
          },
        ],
        'past_appointment': [
          {
            'id': 9,
            'date': '2026-12-01',
            'user_id': 1,
            'patient_name': 'Patient One',
            'user': {'id': 1, 'fullImage': '', 'firebase_uid': 'uidOne'},
          },
          {
            'id': 8,
            'date': '2026-11-20',
            'user_id': 2,
            'patient_name': 'Second Person',
            'user': {'id': 2, 'fullImage': ''},
          },
        ],
      },
    });

void main() {
  group('contacts come from the doctor\'s own visits only', () {
    test('each patient once, with the chat id the server gave', () {
      final c = chatContactsFrom(_history());
      expect(c.map((e) => e.userId), [1, 2]);
      expect(c[0].firebaseUid, 'uidOne');
      expect(c[0].name, 'Patient One');
      expect(c[1].firebaseUid, isNull);
      expect(c[1].visitId, 8);
    });

    test('no visits, no contacts', () {
      expect(chatContactsFrom(null), isEmpty);
      expect(chatContactsFrom(AppointmentHistory.fromJson({'data': <String, dynamic>{}})),
          isEmpty);
    });

    test('search only narrows the doctor\'s own list', () {
      final c = chatContactsFrom(_history());
      expect(filterChatContacts(c, '').length, 2);
      expect(filterChatContacts(c, 'second').map((e) => e.userId), [2]);
      expect(filterChatContacts(c, 'someone else'), isEmpty);
    });
  });

  group('Chats screen', () {
    setUpAll(() async {
      SharedPreferences.setMockInitialValues(doctorPrefs);
      await SharedPreferenceHelper.init();
    });

    Future<void> open(WidgetTester t, HomePage page) async {
      rootBundle.clear();
      await t.pumpWidget(MaterialApp(
        locale: const Locale('en', 'US'),
        supportedLocales: appLocales,
        localizationsDelegates: const [
          LanguageLocalization.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: page,
      ));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 60));
      }
    }

    testWidgets('lists only the doctor\'s patients; search stays inside',
        (t) async {
      await open(
          t,
          HomePage(
              loadContacts: (_) async => chatContactsFrom(_history()),
              resolveChatId: (_, __) async => null));
      expect(find.byKey(const ValueKey('chat-contact-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('chat-contact-2')), findsOneWidget);
      expect(find.text('Patient One'), findsOneWidget);

      await t.enterText(find.byKey(const ValueKey('chat-search')), 'second');
      await t.pump();
      expect(find.byKey(const ValueKey('chat-contact-1')), findsNothing);
      expect(find.byKey(const ValueKey('chat-contact-2')), findsOneWidget);

      await t.enterText(find.byKey(const ValueKey('chat-search')), 'nobody');
      await t.pump();
      expect(find.byKey(const ValueKey('chat-search-empty')), findsOneWidget);
    });

    testWidgets('a doctor with no patients sees an empty state, nobody else',
        (t) async {
      await open(t, HomePage(loadContacts: (_) async => const []));
      expect(find.byKey(const ValueKey('chat-list-empty')), findsOneWidget);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('a patient with no chat yet says so instead of opening',
        (t) async {
      int? askedFor;
      await open(
          t,
          HomePage(
              loadContacts: (_) async => chatContactsFrom(_history()),
              resolveChatId: (_, c) async {
                askedFor = c.visitId;
                return null;
              }));
      await t.tap(find.byKey(const ValueKey('chat-contact-2')));
      for (var i = 0; i < 4; i++) {
        await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      // Asked about the doctor's own visit with that patient (id 8).
      expect(askedFor, 8);
      expect(find.text("This patient hasn't set up chat yet."), findsOneWidget);
    });

    testWidgets('a failed load offers Try again', (t) async {
      await open(t,
          HomePage(loadContacts: (_) async => throw Exception('offline')));
      expect(find.byKey(const ValueKey('chat-list-failed')), findsOneWidget);
    });
  });

  test('no code lists the chat store\'s people by type or as a whole', () {
    final offenders = <String>[];
    final byType = RegExp(
        r'(userType|userId)\s*,\s*(isEqualTo|whereIn|arrayContains)');
    final wholeUsers = RegExp(
        r'collection\(\s*(FirestoreConstants\.pathUserCollection|pathCollection|"users"|' +
            r"'users')\s*\)\s*\.(limit|snapshots|get|orderBy)\(");
    for (final f in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      final src = f.readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
      if (byType.hasMatch(src) || wholeUsers.hasMatch(src)) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
