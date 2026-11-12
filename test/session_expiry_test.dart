import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/retrofit/session_expiry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late GlobalKey<NavigatorState> key;
  late int signOuts;
  late int signInBuilds;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SharedPreferenceHelper.init();
    await SharedPreferenceHelper.setString(Preferences.auth_token, 'expired');
    await SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
    key = GlobalKey<NavigatorState>();
    signOuts = 0;
    signInBuilds = 0;
    SessionExpiry.navigator = key;
    SessionExpiry.signOut = () async => signOuts++;
  });

  Widget app() => MaterialApp(
        navigatorKey: key,
        home: const Text('home'),
        routes: {
          'SignIn': (_) {
            signInBuilds++;
            return const Text('sign in');
          },
        },
      );

  testWidgets('a 401 clears the session, signs out and shows sign-in',
      (tester) async {
    await tester.pumpWidget(app());
    await tester.runAsync(SessionExpiry.handle);
    await tester.pumpAndSettle();

    expect(find.text('sign in'), findsOneWidget);
    expect(find.text('home'), findsNothing);
    expect(signOuts, 1);
    expect(SharedPreferenceHelper.hasDoctroSession(), isFalse);
  });

  testWidgets('concurrent 401s navigate once', (tester) async {
    await tester.pumpWidget(app());
    await tester.runAsync(() => Future.wait(
        [SessionExpiry.handle(), SessionExpiry.handle(), SessionExpiry.handle()]));
    await tester.pumpAndSettle();
    expect(signOuts, 1);
    expect(signInBuilds, 1);

    // A late 401 while already on sign-in doesn't push it again.
    await tester.runAsync(SessionExpiry.handle);
    await tester.pumpAndSettle();
    expect(signInBuilds, 1);
    expect(find.text('sign in'), findsOneWidget);
  });
}
