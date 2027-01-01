// Video call hardening (2027-01-01): network drop, reconnecting, pass
// renewal and one call screen at a time (the same rules as the patient app).
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:doctro/VideoCall/overlay_handler.dart';
import 'package:doctro/localization/language_localization.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/videoCall/agora_join.dart';
import 'package:doctro/screens/videoCall/call_rules.dart';
import 'package:doctro/screens/videoCall/video_Call.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  test('only a network drop waits for the patient', () {
    expect(remoteLeftOnPurpose(UserOfflineReasonType.userOfflineQuit), true);
    expect(remoteLeftOnPurpose(UserOfflineReasonType.userOfflineDropped), false);
  });

  test('reconnecting is shown; failed or taken-over ends the call', () {
    expect(linkFor(ConnectionStateType.connectionStateReconnecting),
        CallLink.reconnecting);
    expect(linkFor(ConnectionStateType.connectionStateFailed), CallLink.lost);
    expect(
        connectionEndsCall(ConnectionStateType.connectionStateFailed,
            ConnectionChangedReasonType.connectionChangedLost),
        true);
    expect(
        connectionEndsCall(ConnectionStateType.connectionStateDisconnected,
            ConnectionChangedReasonType.connectionChangedSameUidLogin),
        true);
    expect(
        connectionEndsCall(ConnectionStateType.connectionStateReconnecting,
            ConnectionChangedReasonType.connectionChangedInterrupted),
        false);
  });

  test('a pass is renewed only for the same room and own uid', () {
    const fresh = AgoraJoin('new', 25);
    expect(
        renewalToken(channel: 'r', uid: 25, freshChannel: 'r', fresh: fresh),
        'new');
    expect(
        renewalToken(channel: 'r', uid: 25, freshChannel: 's', fresh: fresh),
        isNull);
    expect(
        renewalToken(channel: 'r', uid: 0, freshChannel: 'r', fresh: fresh),
        isNull);
    expect(
        renewalToken(
            channel: 'r',
            uid: 25,
            freshChannel: 'r',
            fresh: AgoraJoin.choose(token: 'shared')),
        isNull);
  });

  test('a call needs a room and a token', () {
    expect(canJoin('r', const AgoraJoin('t', 25)), true);
    expect(canJoin('', const AgoraJoin('t', 25)), false);
    expect(canJoin('r', const AgoraJoin('', 0)), false);
  });

  testWidgets('a second call screen closes itself and keeps the first',
      (tester) async {
    rootBundle.clear();
    CallScreens.reset();
    final holder = Object();
    expect(CallScreens.claim(holder), true);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => OverlayHandlerProvider(),
      child: MaterialApp(
        locale: const Locale('en', 'US'),
        supportedLocales: appLocales,
        localizationsDelegates: const [
          LanguageLocalization.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          VideoCall(callEnd: false, id: 1, flag: 'InComming'))),
              child: const Text('home'),
            ),
          ),
        ),
      ),
    ));
    // The language JSON loads asynchronously; let it.
    for (var i = 0; i < 10; i++) {
      await tester
          .runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await tester.pump(const Duration(milliseconds: 120));
    }
    await tester.tap(find.text('home'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(VideoCall), findsNothing);
    expect(find.text('home'), findsOneWidget);
    expect(CallScreens.busy, true);
    CallScreens.reset();
  });
}
