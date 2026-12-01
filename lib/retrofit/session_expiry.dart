import 'package:doctro/constant/preferences.dart';
import 'package:doctro/helpers/logger.dart';
import 'package:doctro/helpers/navigator_key.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Ends an expired AyurEze session (a 401 the token refresh couldn't fix):
/// clears the stored session, signs out of Firebase/Google and shows the
/// sign-in screen. Several requests can fail with 401 at once; only one
/// of them signs out and navigates.
class SessionExpiry {
  SessionExpiry._();

  static const String signInRoute = 'SignIn';

  static Future<void>? _inFlight;

  /// Replaceable in tests (Firebase isn't available there).
  @visibleForTesting
  static Future<void> Function() signOut = _signOutFirebaseAndGoogle;

  /// Replaceable in tests.
  @visibleForTesting
  static GlobalKey<NavigatorState> navigator = navigatorKey;

  static Future<void> handle() {
    return _inFlight ??= _run().whenComplete(() => _inFlight = null);
  }

  static Future<void> _run() async {
    try {
      await SharedPreferenceHelper.clearPref();
    } catch (e) {
      logger.w('Clearing preferences failed: $e');
    }
    try {
      await signOut();
    } catch (e) {
      logger.w('Sign-out after session expiry failed: $e');
    }
    final state = navigator.currentState;
    if (state == null || _currentRouteName(state) == signInRoute) return;
    state.pushNamedAndRemoveUntil(signInRoute, (_) => false);
  }

  static String? _currentRouteName(NavigatorState state) {
    String? name;
    // popUntil with an always-true predicate pops nothing; it just lets us
    // read the top route.
    state.popUntil((route) {
      name = route.settings.name;
      return true;
    });
    return name;
  }

  static Future<void> _signOutFirebaseAndGoogle() async {
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      logger.w('Firebase sign-out failed: $e');
    }
    try {
      await GoogleSignIn().signOut();
    } catch (e) {
      logger.w('Google sign-out failed: $e');
    }
  }
}
