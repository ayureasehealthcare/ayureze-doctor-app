// Screen gallery of the doctor app's remaining screens (visit page,
// appointments, schedule, settings, notifications, calls, profile, chat),
// rendered with sample data for design review. The screens are the real
// ones: their API calls are answered by a fake HttpClient (fake_http.dart)
// from fixtures.dart, and the chat's Firestore by fake_firebase.dart.
// Renders PNGs into build/gallery/ (not committed). Run with
//   flutter test --concurrency=1 --run-skipped --tags gallery \
//     test/gallery/screens_gallery_test.dart
@Tags(['gallery'])
library;

import 'dart:io';
import 'dart:ui' as ui;

import 'package:doctro/VideoCall/overlay_handler.dart';
import 'package:doctro/chat/pages/chat_page.dart';
import 'package:doctro/chat/pages/home_page.dart';
import 'package:doctro/chat/providers/auth_provider.dart' as chat;
import 'package:doctro/chat/providers/chat_provider.dart';
import 'package:doctro/chat/providers/home_provider.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/appointment/appointment_history.dart';
import 'package:doctro/screens/astra/astra_ai_chat_screen.dart';
import 'package:doctro/screens/auth/SignIn.dart';
import 'package:doctro/screens/videoCall/video_Call.dart';
import 'package:doctro/screens/appointment/cancel_appointment.dart';
import 'package:doctro/screens/home%20page/patient_information.dart';
import 'package:doctro/screens/notification/notifications.dart';
import 'package:doctro/screens/profile/profile.dart';
import 'package:doctro/screens/schedule/ScheduleTimings.dart';
import 'package:doctro/screens/setting/Setting.dart';
import 'package:doctro/screens/setting/legal_page.dart';
import 'package:doctro/screens/setting/changeLanguage.dart';
import 'package:doctro/screens/videoCall/videocallhistory.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/theme_provider.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_firebase.dart';
import 'fake_http.dart';
import 'fixtures.dart';
import 'gallery_harness.dart';

const _w = 390.0;

void main() {
  // --- 1. Patient / visit page, one shot per tab. Tall: the tab view is
  // 54% of the screen height, so a short screen would clip the tab.
  for (final (i, tab) in ['info', 'illness', 'prescription'].indexed) {
    screen('${10 + i}-visit-patient-$tab', Size(_w, i == 1 ? 4300 : 3300),
        () => patientDetailsScreen(id: 41), after: (t) async {
      if (i > 0) await tapTab(t, i);
    });
  }

  // --- 2. Appointment history: upcoming, past, empty, error.
  screen('13-appointments-history-upcoming', const Size(_w, 1250),
      () => AppointmentHistoryScreen());
  screen('14-appointments-history-past', const Size(_w, 920),
      () => AppointmentHistoryScreen(),
      after: (t) => tapTab(t, 1));
  screen('15-appointments-history-empty', const Size(_w, 844),
      () => AppointmentHistoryScreen(),
      routes: only('appointment_history', emptyHistory));
  screen('16-appointments-history-error-offline', const Size(_w, 844),
      () => AppointmentHistoryScreen(),
      routes: only('appointment_history', offline));

  // --- 3. Cancelled appointments.
  screen('17-appointments-cancelled', const Size(_w, 844),
      () => CancelAppointmentScreen());

  // --- 4. Schedule timings.
  screen('18-schedule-timings', const Size(_w, 3300),
      () => const ScheduleTimings());

  // --- 5. Settings and language.
  screen('19-settings', const Size(_w, 1300), () => SettingScreen());
  screen('20-settings-language', const Size(_w, 844),
      () => const ChangeLanguage());

  // --- 6. Notifications: list, empty, error.
  screen('21-notifications', const Size(_w, 1150), () => NotificationsScreen());
  screen('22-notifications-empty', const Size(_w, 844),
      () => NotificationsScreen(),
      routes: only('notification', emptyNotifications));
  screen('23-notifications-error-offline', const Size(_w, 844),
      () => NotificationsScreen(),
      routes: only('notification', offline));

  // --- 7. Video call history.
  screen('24-videocall-history', const Size(_w, 844), () => VideoCallHistory());

  // --- 8. Profile: the three steps of its stepper (Continue between).
  for (final (i, step) in ['personal', 'education', 'other'].indexed) {
    screen('${25 + i}-profile-$step', Size(_w, i == 0 ? 900 : 1400),
        () => ProfileScreen(), after: (t) async {
      for (var k = 0; k < i; k++) {
        await t.tap(find.byType(OslerButton));
        await pumpFor(t, rounds: 4);
      }
    });
  }

  // --- 10. Sign-in, and the video call (no camera here: the remote view
  // waits, the controls are the real ones).
  screen('30-sign-in', const Size(_w, 900), () => SignIn());
  // TestMu 23 Dec (B6): a corrected email clears its error as you type.
  screen('30b-sign-in-corrected-email', const Size(_w, 900), () => SignIn(),
      after: (t) async {
    final fields = find.byType(TextFormField);
    await t.enterText(fields.at(0), 'not-an-email');
    await t.enterText(fields.at(1), 'x');
    // At 2.0x text the button is below the fold: scroll to it as a person
    // would (the page scrolls; nothing overflows).
    await t.ensureVisible(find.text('Sign In').first);
    await t.pump();
    await t.tap(find.text('Sign In').first);
    await t.pump();
    expect(find.text('Please Enter Valid Email'), findsOneWidget);
    await t.enterText(fields.at(0), 'ravi@my-clinic.in');
    await t.pump();
    expect(find.text('Please Enter Valid Email'), findsNothing);
  });
  screen('31-video-call', const Size(_w, 844),
      () => VideoCall(id: 41, callEnd: false, flag: 'OutGoing'));

  // --- 11. The drawer, open over a blank page.
  screen('32-drawer', const Size(_w, 1100),
      () => const Scaffold(drawer: ModernDrawer(), body: SizedBox.expand()),
      after: (t) async {
    t.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await pumpFor(t, rounds: 6);
  });

  // --- 12. Astra chat: the greeting, the draft banner and the input bar.
  screen('33-astra-chat', const Size(_w, 844), () => const AstraAIChatScreen(),
      routes: (method, uri) => uri.host == 'astra.ayureze.in' &&
              uri.path.endsWith('/brain/health')
          ? const {
              'engine_api': {'status': 'online'}
            }
          : defaultRoutes(method, uri));

  // --- 9. Chat list and a conversation (Firestore faked in memory).
  screen('28-chat-list', const Size(_w, 844), () => HomePage());
  screen('28b-chat-list-empty', const Size(_w, 844), () => HomePage(),
      routes: only('appointment_history', emptyHistory));
  screen(
      '34-privacy-policy',
      const Size(_w, 844),
      () => LegalPage(
          title: 'Privacy Policy',
          loader: () async => '<h1>Privacy</h1><p>Test text</p>',
          htmlView: (h) => SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text('Privacy\n\nHow we use your data, in a test '
                  'page. Effective [Insert Date].'))));
  screen(
      '29-chat-conversation',
      const Size(_w, 844),
      () => ChatPage(
            peerId: 'pt-asha-uid',
            peerAvatar: '',
            peerNickname: 'Asha Rao',
            token: '',
            isNavigate: 'chatHome',
          ));
}

/// Routes [api] (a Laravel path after /public/api/) to [reply], the rest
/// to the default fixtures.
FakeRoute only(String api, Object reply) =>
    (method, uri) => uri.host == 'ayureze.org' && uri.path == '/public/api/$api'
        ? reply
        : defaultRoutes(method, uri);

Future<void> tapTab(WidgetTester t, int index) async {
  await t.tap(find.byType(Tab).at(index));
  await pumpFor(t, rounds: 4);
}

/// Real async for the network fakes and image decoding, plus frames.
Future<void> pumpFor(WidgetTester t, {int rounds = 10}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
    await t.pump(const Duration(milliseconds: 120));
  }
}

bool _ready = false;

Future<void> _setUpOnce(WidgetTester t) async {
  await t.runAsync(loadFonts);
  if (_ready) return;
  _ready = true;
  await t.runAsync(() async {
    SharedPreferences.setMockInitialValues(doctorPrefs);
    await SharedPreferenceHelper.init();
    await setupGalleryFirebase();
    reportPng = await _reportPage();
  });
  HttpOverrides.global = GalleryHttpOverrides();
}

final _firestore = FakeFirestore({
  'users': {
    for (final (id, uid, name, last) in [
      (
        141,
        'pt-asha-uid',
        'Asha Rao',
        'Thank you doctor, the burning is less now.'
      ),
      (
        142,
        'pt-ravi-uid',
        'Ravi Kumar',
        'Should I continue the oil massage daily?'
      ),
      (
        144,
        'pt-irfan-uid',
        'Mohammed Irfan',
        'Sent the sleep diary for this week.'
      ),
      (
        143,
        'pt-lakshmi-uid',
        'Lakshmi Venkatesh',
        'Can we move Thursday to 5 pm?'
      ),
    ])
      uid: {
        'id': uid,
        'userId': '$id',
        'nickname': name,
        'photoUrl': '',
        'content': last,
        'userType': 'patient',
        'pushToken': '',
      },
  },
  'messages/pt-asha-uid-doc-meena-uid/pt-asha-uid-doc-meena-uid': {
    for (final (i, (from, text)) in [
      (
        'pt-asha-uid',
        'Namaste doctor. I started the Avipattikar churna yesterday.'
      ),
      (
        'doc-meena-uid',
        'Good. Take it with warm water after dinner, not on an empty stomach.'
      ),
      ('pt-asha-uid', 'Okay. Can I still have curd at lunch?'),
      (
        'doc-meena-uid',
        'Better to avoid curd for now; buttermilk with roasted jeera is fine.'
      ),
      ('pt-asha-uid', 'Thank you doctor, the burning is less now.'),
    ].indexed)
      'm$i': {
        'idFrom': from,
        'idTo': from == 'doc-meena-uid' ? 'pt-asha-uid' : 'doc-meena-uid',
        'timestamp':
            '${DateTime(2026, 11, 30, 18, 2 + i * 7).millisecondsSinceEpoch}',
        'content': text,
        'type': TypeMessage.text,
      },
  },
});

void screen(String name, Size s, Widget Function() build,
    {FakeRoute routes = defaultRoutes,
    Future<void> Function(WidgetTester)? after}) {
  testWidgets(name, (t) async {
    await _setUpOnce(t);
    // The bundle caches the translation file's Future, completed in an
    // earlier test's fake-async zone, where it would never deliver again.
    rootBundle.clear();
    galleryRouter = routes;
    // Toasts (Fluttertoast) have no platform here; log them instead.
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('PonnamKarthik/fluttertoast'), (call) async {
      // ignore: avoid_print
      print('GALLERY toast in $name: ${(call.arguments as Map?)?['msg']}');
      return true;
    });
    // The voice recorder (Astra chat) has no platform here either.
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('com.llfbandit.record/messages'),
        (call) async => null);
    size(t, s);
    final prefs = await t.runAsync(SharedPreferences.getInstance);
    await t.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<chat.AuthProvider>(
            create: (_) => chat.AuthProvider(
                firebaseAuth: galleryAuth(),
                prefs: prefs!,
                firebaseFirestore: _firestore)),
        Provider<HomeProvider>(
            create: (_) => HomeProvider(firebaseFirestore: _firestore)),
        Provider<ChatProvider>(
            create: (_) => ChatProvider(
                prefs: prefs!,
                firebaseFirestore: _firestore,
                firebaseStorage: _NoStorage())),
        ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
        ChangeNotifierProvider<OverlayHandlerProvider>(
            create: (_) => OverlayHandlerProvider()),
      ],
      child: MaterialApp(
        theme: AyurezeTheme.theme(),
        debugShowCheckedModeBanner: false,
        locale: const Locale('en', 'US'),
        supportedLocales: appLocales,
        localizationsDelegates: const [
          LanguageLocalization.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: build(),
      ),
    ));
    await pumpFor(t);
    if (after != null) await after(t);
    await pumpFor(t, rounds: 4);
    // Let entrance/ink animations finish (spinners would never settle).
    await t.pump(const Duration(seconds: 2));
    // A spinner still up is reported (the offline shots expect one).
    final spinners = find.byType(CircularProgressIndicator).evaluate().length;
    // ignore: avoid_print
    if (spinners > 0) print('GALLERY $name: $spinners spinner(s) on screen');
    await audit(t, name);
    await shoot(t, name);
    // Unmount so the next test starts clean (and pending timers stop).
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });
}

class _NoStorage implements FirebaseStorage {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A plain lab-report page (white sheet, title bar, rows), as PNG bytes.
Future<List<int>> _reportPage() async {
  const w = 300.0, h = 400.0;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);
  c.drawRect(const Rect.fromLTWH(0, 0, w, 46),
      Paint()..color = const Color(0xFF2E5E4E));
  final line = Paint()..color = const Color(0xFFCFD8D3);
  for (var y = 70.0; y < h - 20; y += 22) {
    c.drawRect(Rect.fromLTWH(20, y, w * 0.45, 8), line);
    c.drawRect(Rect.fromLTWH(w * 0.62, y, w * 0.25, 8), line);
  }
  final img = await rec.endRecording().toImage(w.toInt(), h.toInt());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}
