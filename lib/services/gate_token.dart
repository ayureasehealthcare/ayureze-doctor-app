import 'package:firebase_auth/firebase_auth.dart';

import '../constant/prefConstatnt.dart';
import '../constant/preferences.dart';

/// The sign-in the gate (astra.ayureze.in) accepts: the Firebase ID token,
/// else the app's stored login token. Null when the doctor isn't signed in.
Future<String?> gateToken() async {
  String? token;
  try {
    token = await FirebaseAuth.instance.currentUser?.getIdToken();
  } catch (_) {}
  if (token != null && token.isNotEmpty) return token;
  try {
    final app = SharedPreferenceHelper.getString(Preferences.auth_token);
    return app == 'N_A' || app.isEmpty ? null : app;
  } catch (_) {
    return null;
  }
}
