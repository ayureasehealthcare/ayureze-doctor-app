// UI round 2 in the doctor app: the chat shows a failed send on the message
// with a retry and a failed stream as an error with Try again; Focus areas
// and languages is translated; the Settings video-call switch goes back
// when the server refuses; the drawer opens Chats and Call history.
// ignore_for_file: subtype_of_sealed_class
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doctro/chat/pages/chat_page.dart';
import 'package:doctro/chat/providers/auth_provider.dart';
import 'package:doctro/chat/providers/chat_provider.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/profile/focus_languages_screen.dart';
import 'package:doctro/screens/setting/Setting.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'gallery/fake_firebase.dart';
import 'gallery/fixtures.dart';
import 'routing_profile_test.dart' show FakeGate, service;

class _NoStorage implements FirebaseStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A chat whose stream and writes the test controls.
class _Chat extends ChatProvider {
  _Chat(SharedPreferences prefs)
      : super(
            prefs: prefs,
            firebaseFirestore: FakeFirestore({}),
            firebaseStorage: _NoStorage());

  int streams = 0;
  bool streamFails = false;
  bool sendFails = false;
  final List<String?> sentIds = [];

  @override
  Future<void> updateDataFirestore(String collectionPath, String docPath,
      Map<String, dynamic> dataNeedUpdate) async {}

  @override
  Stream<QuerySnapshot> getChatStream(String groupChatId, int limit) {
    streams++;
    return streamFails
        ? Stream.error(Exception('offline'))
        : Stream.value(FakeSnapshot(const []));
  }

  @override
  Future<void> sendMessage(String content, int type, String groupChatId,
      String currentUserId, String peerId,
      {String? timestamp}) async {
    sentIds.add(timestamp);
    if (sendFails) throw Exception('offline');
  }

  @override
  Future<bool> sendNotification(String peerId, int type) async => true;
}

Widget _app(Widget home, {Locale locale = const Locale('en', 'US')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: appLocales,
      localizationsDelegates: const [
        LanguageLocalization.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routes: {
        'ChatHome': (_) =>
            Scaffold(appBar: AppBar(), body: const Text('chat list')),
        'VideoCallHistory': (_) =>
            Scaffold(appBar: AppBar(), body: const Text('call history')),
      },
      home: home,
    );

/// Lets the translation files load (real async) and frames settle.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  late SharedPreferences prefs;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    prefs = await SharedPreferences.getInstance();
    await setupGalleryFirebase();
  });

  setUp(() => rootBundle.clear());

  Future<_Chat> openChat(WidgetTester t, {bool streamFails = false}) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final chat = _Chat(prefs)..streamFails = streamFails;
    await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider(
                firebaseAuth: galleryAuth(),
                prefs: prefs,
                firebaseFirestore: FakeFirestore({}))),
        Provider<ChatProvider>.value(value: chat),
      ],
      child: _app(ChatPage(
        peerId: 'pt-asha-uid',
        peerAvatar: '',
        peerNickname: 'Asha Rao',
        token: '',
        isNavigate: 'chatHome',
      )),
    ));
    await _settle(t);
    return chat;
  }

  testWidgets('a failed send stays on the message; tapping it resends once',
      (t) async {
    final chat = await openChat(t);
    chat.sendFails = true;
    await t.enterText(find.byKey(const ValueKey('chat-input')), 'Take rest');
    await t.tap(find.byKey(const ValueKey('chat-send')));
    await _settle(t);
    expect(find.text('Take rest'), findsOneWidget);
    expect(find.text('Not sent — tap to retry'), findsOneWidget);

    chat.sendFails = false;
    await t.tap(find.text('Not sent — tap to retry'));
    await _settle(t);
    expect(find.text('Not sent — tap to retry'), findsNothing);
    // The same id both times: a write that did land is never doubled.
    expect(chat.sentIds, hasLength(2));
    expect(chat.sentIds.toSet(), hasLength(1));
  });

  testWidgets('a failed message stream shows Try again, not a spinner',
      (t) async {
    final chat = await openChat(t, streamFails: true);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const ValueKey('chat-load-failed')), findsOneWidget);
    expect(find.textContaining("Couldn't load messages"), findsOneWidget);
    chat.streamFails = false;
    await t.tap(find.byKey(const ValueKey('empty-state-action')));
    await _settle(t);
    expect(find.byKey(const ValueKey('chat-load-failed')), findsNothing);
    expect(find.text('No message here yet...'), findsOneWidget);
    expect(chat.streams, 2);
  });

  testWidgets('the chat input grows with the text instead of a fixed 50',
      (t) async {
    await openChat(t);
    final field = find.byKey(const ValueKey('chat-input'));
    final one = t.getSize(field).height;
    await t.enterText(field, 'one\ntwo\nthree\nfour');
    await t.pump();
    expect(t.getSize(field).height, greaterThan(one));
    expect(t.getSize(find.byKey(const ValueKey('chat-back'))).width,
        greaterThanOrEqualTo(48));
  });

  testWidgets('Focus areas and languages speaks Tamil', (t) async {
    t.view.physicalSize = const Size(1200, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(FocusLanguagesScreen(service: service(FakeGate())),
        locale: const Locale('ta', 'IN')));
    await _settle(t);
    expect(find.text('கவனப் பகுதிகளும் மொழிகளும்'), findsOneWidget);
    expect(find.textContaining('நோயாளியே எப்போதும் தேர்ந்தெடுக்கிறார்'),
        findsOneWidget);
    expect(find.text('சேமி'), findsOneWidget);
    expect(find.text('Focus areas and languages'), findsNothing);
  });

  group('Settings video calls', () {
    Future<void> open(WidgetTester t, Future<bool> Function(int) send) async {
      t.view.physicalSize = const Size(390, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(SettingScreen(
          videoCallLoader: () async => false,
          videoCallUpdater: send,
          legalLoader: () async => null)));
      await _settle(t);
    }

    bool switchOn(WidgetTester t) => t
        .widget<Switch>(find.byKey(const ValueKey('settings-video-call')))
        .value;

    testWidgets('goes back with an error when the server refuses', (t) async {
      final sent = <int>[];
      await open(t, (v) async {
        sent.add(v);
        return false;
      });
      expect(switchOn(t), isFalse);
      await t.tap(find.byKey(const ValueKey('settings-video-call')));
      await _settle(t);
      expect(sent, [1]);
      expect(switchOn(t), isFalse);
      expect(find.textContaining("Couldn't change patient video calls"),
          findsOneWidget);
    });

    testWidgets('stays on when the server takes it', (t) async {
      await open(t, (_) async => true);
      await t.tap(find.byKey(const ValueKey('settings-video-call')));
      await _settle(t);
      expect(switchOn(t), isTrue);
      expect(find.textContaining("Couldn't change"), findsNothing);
    });
  });

  testWidgets('the drawer opens Chats and Call history, one "Dr."', (t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await prefs.setString('name', 'Dr. Meena Rao');
    final key = GlobalKey<ScaffoldState>();
    await t.pumpWidget(_app(Scaffold(
        key: key, drawer: const ModernDrawer(), body: const Text('desk'))));
    await _settle(t);
    key.currentState!.openDrawer();
    await _settle(t);
    expect(find.text('AyurEze Doctor Desk'), findsOneWidget);
    expect(find.text('Dr. Meena Rao'), findsOneWidget);
    expect(find.textContaining('Dr. Dr.'), findsNothing);
    await t.tap(find.byKey(const ValueKey('drawer-messages')));
    await _settle(t);
    expect(find.text('chat list'), findsOneWidget);
    await t.pageBack();
    await _settle(t);
    key.currentState!.openDrawer();
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('drawer-call-history')));
    await _settle(t);
    expect(find.text('call history'), findsOneWidget);
  });
}
