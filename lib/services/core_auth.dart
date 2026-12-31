import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/logger.dart';
import '../retrofit/apis.dart';
import 'core_flags.dart';

/// G6 sign-in (docs/backend/LARAVEL_MIGRATION.md §7.6): with
/// `core_auth_enabled` on, Firebase is the only sign-in. An old e-mail +
/// password account that has no Firebase sign-in yet is moved once through
/// core's `auth/legacy_login` (a Firebase custom token); the Laravel
/// `doctor_login` / `doctor_register` / OTP / `forgot_password` /
/// `doctor_change_password` calls
/// are never made (CoreApiRouter also refuses them locally).
///
/// Passwords and tokens are never logged or kept on the phone.
abstract class CoreAuth {
  static const configPath = 'api/v1/core/auth/config';
  static const legacyLoginPath = 'api/v1/core/auth/legacy_login';
  static const app = 'doctor';
  static const _kDevice = 'core_auth_device';
  static const _defaultTtl = Duration(minutes: 5);

  static bool? _gate;
  static DateTime? _gateUntil;
  static bool? _debug;

  /// Whether G6 sign-in is on right now, without asking: the gate's last
  /// `auth/config` answer while fresh, else the remote flags
  /// (`core_api_enabled` + `core_auth_enabled`). Off by default.
  static bool isOnNow({DateTime? now}) {
    if (_debug != null) return _debug!;
    final until = _gateUntil;
    if (_gate != null &&
        until != null &&
        (now ?? DateTime.now()).isBefore(until)) {
      return _gate!;
    }
    return CoreFlags.isOn(CoreFlags.auth);
  }

  /// Asks the gate's public `auth/config` (bucketed by this phone's random
  /// id) and answers whether G6 sign-in is on. Any failure keeps
  /// [isOnNow]'s answer.
  static Future<bool> enabled({Dio? dio, DateTime? now}) async {
    if (_debug != null) return _debug!;
    final t = now ?? DateTime.now();
    final until = _gateUntil;
    if (_gate != null && until != null && t.isBefore(until)) return _gate!;
    try {
      final client = dio ??
          Dio(BaseOptions(
              baseUrl: Apis.astraBaseUrl,
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4)));
      final r = await client.get(configPath,
          queryParameters: {'app': app, 'device': await deviceId()});
      final data = r.data is String ? jsonDecode(r.data) : r.data;
      if (data is Map && data['core_auth'] is bool) {
        _gate = data['core_auth'] as bool;
        final ttl = data['ttl'];
        _gateUntil = t.add(ttl is int && ttl > 0 && ttl <= 3600
            ? Duration(seconds: ttl)
            : _defaultTtl);
        return _gate!;
      }
    } catch (e) {
      logger.w('Sign-in settings not read (${e.runtimeType})');
    }
    return isOnNow(now: t);
  }

  /// A random id for this install (the gate buckets a partial rollout by
  /// it); nothing personal.
  static Future<String> deviceId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final kept = prefs.getString(_kDevice);
      if (kept != null && kept.length >= 8) return kept;
      final rnd = Random.secure();
      final id = base64Url
          .encode(List<int>.generate(16, (_) => rnd.nextInt(256)))
          .replaceAll('=', '');
      await prefs.setString(_kDevice, id);
      return id;
    } catch (_) {
      return '';
    }
  }

  /// For tests: force on/off (null: back to the real answer) and forget.
  static void debugSet(bool? on) => _debug = on;
  static void reset() {
    _gate = null;
    _gateUntil = null;
    _debug = null;
  }
}

/// A sign-in that didn't work. [message] is the same for every failed
/// sign-in (no hint whether the e-mail has an account); a rate limit says
/// how long to wait instead.
class CoreAuthException implements Exception {
  final String message;
  final bool rateLimited;
  final Duration? retryAfter;

  CoreAuthException._(this.message,
      {this.rateLimited = false, this.retryAfter});

  factory CoreAuthException.message(String message) =>
      CoreAuthException._(message);

  factory CoreAuthException.generic() => CoreAuthException._(genericMessage());

  factory CoreAuthException.rateLimited([Duration? wait]) =>
      CoreAuthException._(waitMessage(wait),
          rateLimited: true, retryAfter: wait);

  static String genericMessage() =>
      "Couldn't sign you in. Check your email and password and try again.";

  static String waitMessage(Duration? wait) {
    final mins = wait == null ? 0 : (wait.inSeconds / 60).ceil();
    return mins > 1
        ? 'Too many tries. Please wait $mins minutes and try again.'
        : 'Too many tries. Please wait a minute and try again.';
  }

  @override
  String toString() => message;
}

/// The Firebase calls G6 sign-in needs (a fake in tests).
abstract class CoreAuthFirebase {
  Future<void> signInWithPassword(String email, String password);
  Future<void> signInWithCustomToken(String token);

  /// Adds the e-mail + password to the signed-in (custom token) user, so
  /// the next sign-in is plain Firebase.
  Future<void> linkPassword(String email, String password);
  Future<void> sendPasswordReset(String email);
  Future<void> changePassword(String oldPassword, String newPassword);
}

class FirebaseCoreAuth implements CoreAuthFirebase {
  FirebaseAuth get _auth => FirebaseAuth.instance;

  @override
  Future<void> signInWithPassword(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> signInWithCustomToken(String token) =>
      _auth.signInWithCustomToken(token);

  @override
  Future<void> linkPassword(String email, String password) async {
    final user = _auth.currentUser;
    if (user == null) return;
    await user.linkWithCredential(
        EmailAuthProvider.credential(email: email, password: password));
  }

  @override
  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw FirebaseAuthException(code: 'no-current-user');
    }
    await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: oldPassword));
    await user.updatePassword(newPassword);
  }
}

/// G6 e-mail sign-in, password reset and password change.
class CoreAuthService {
  final CoreAuthFirebase _firebase;
  final Dio _gateway;
  final DateTime Function() _now;

  /// After a 429 no further try is sent until this time.
  static DateTime? _waitUntil;

  CoreAuthService(
      {CoreAuthFirebase? firebase, Dio? gateway, DateTime Function()? now})
      : _firebase = firebase ?? FirebaseCoreAuth(),
        _gateway = gateway ??
            Dio(BaseOptions(
                baseUrl: Apis.astraBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20))),
        _now = now ?? DateTime.now;

  /// Firebase error codes that mean "no Firebase sign-in with this e-mail and
  /// password" (with e-mail enumeration protection they are all one code):
  /// the old account may still have a Laravel password to move.
  static const _maybeLegacy = {
    'user-not-found',
    'wrong-password',
    'invalid-credential',
    'invalid-login-credentials',
    'INVALID_LOGIN_CREDENTIALS',
  };

  void _checkWait() {
    final until = _waitUntil;
    if (until != null && _now().isBefore(until)) {
      throw CoreAuthException.rateLimited(until.difference(_now()));
    }
  }

  CoreAuthException _limited(Duration? wait) {
    final w = wait ?? const Duration(minutes: 1);
    _waitUntil = _now().add(w);
    return CoreAuthException.rateLimited(w);
  }

  static Duration? _retryAfter(Response? r) {
    final s = int.tryParse(r?.headers.value('retry-after') ?? '');
    if (s != null && s > 0 && s <= 3600) return Duration(seconds: s);
    final detail = r?.data is Map ? '${(r!.data as Map)['detail'] ?? ''}' : '';
    final m = RegExp(r'(\d+)\s*minute').firstMatch(detail);
    if (m != null) return Duration(minutes: int.parse(m.group(1)!));
    return null;
  }

  /// Signs in to Firebase with [email] and [password]; an old Laravel
  /// password account is moved once (custom token, then the password is
  /// linked in Firebase). Throws [CoreAuthException] on any failure.
  Future<void> signInWithEmail(String email, String password) async {
    _checkWait();
    final e = email.trim();
    if (e.isEmpty || password.isEmpty) throw CoreAuthException.generic();
    try {
      await _firebase.signInWithPassword(e, password);
      return;
    } on FirebaseAuthException catch (err) {
      if (err.code == 'too-many-requests') throw _limited(null);
      if (!_maybeLegacy.contains(err.code)) throw CoreAuthException.generic();
    } catch (_) {
      throw CoreAuthException.generic();
    }

    String token;
    try {
      final r = await _gateway.post(CoreAuth.legacyLoginPath,
          data: {'email': e, 'password': password});
      final data = r.data is String ? jsonDecode(r.data) : r.data;
      token = data is Map ? '${data['custom_token'] ?? ''}' : '';
    } on DioException catch (err) {
      if (err.response?.statusCode == 429)
        throw _limited(_retryAfter(err.response));
      throw CoreAuthException.generic();
    } catch (_) {
      throw CoreAuthException.generic();
    }
    if (token.isEmpty) throw CoreAuthException.generic();
    try {
      await _firebase.signInWithCustomToken(token);
    } catch (_) {
      throw CoreAuthException.generic();
    }
    try {
      await _firebase.linkPassword(e, password);
    } catch (err) {
      // Already linked, or the e-mail is on another Firebase sign-in: the
      // custom-token sign-in still stands.
      logger.w('Password not linked to the sign-in (${err.runtimeType})');
    }
  }

  /// Firebase's password reset e-mail. Same answer whether or not the
  /// e-mail has an account; only a rate limit is reported.
  Future<void> sendPasswordReset(String email) async {
    _checkWait();
    try {
      await _firebase.sendPasswordReset(email.trim());
    } on FirebaseAuthException catch (err) {
      if (err.code == 'too-many-requests') throw _limited(null);
    } catch (_) {}
  }

  static String resetSentMessage() =>
      'If an account uses this email, a link to set a new password is on its way. '
      'You can also sign in with Google.';

  /// Firebase re-authentication with [oldPassword], then the new password.
  Future<void> changePassword(String oldPassword, String newPassword) async {
    _checkWait();
    try {
      await _firebase.changePassword(oldPassword, newPassword);
    } on FirebaseAuthException catch (err) {
      if (err.code == 'too-many-requests') throw _limited(null);
      throw CoreAuthException._(
          "Couldn't change the password. Check the current password and try again.");
    } catch (_) {
      throw CoreAuthException.generic();
    }
  }

  /// For tests.
  static void reset() => _waitUntil = null;
}

/// What core's doctor sign-up answered.
enum DoctorSignUpResult {
  /// The doctor account exists and waits for the console's approval.
  created,

  /// Firebase hasn't verified the e-mail yet: verify, then try again.
  verifyEmail,

  /// A sign-up sent before (a retry, or the app closed mid-way) already
  /// made this doctor account: nothing new is created; it waits for
  /// approval like [created].
  alreadyRegistered,
}

/// Sign-up met an e-mail that already has a Firebase sign-in, or a new one.
enum SignUpFirebaseResult {
  /// A new Firebase sign-in was made.
  created,

  /// The e-mail already had a sign-in and the entered password opened it.
  existing,

  /// The e-mail already has a sign-in and the entered password didn't open
  /// it (wrong password, or a Google-only sign-in). Says nothing more.
  wrongPassword,
  weakPassword,
  badEmail,
  tooManyTries,
  failed,
}

/// Makes (or, for an e-mail that already has one, opens with the entered
/// password) the Firebase sign-in a doctor sign-up needs. An e-mail/password
/// sign-in with no doctor account yet (an earlier sign-up that stopped
/// half-way) can then finish its sign-up instead of being sent back and
/// forth between sign-in and sign-up.
Future<SignUpFirebaseResult> signUpFirebase({
  required Future<void> Function() create,
  required Future<void> Function() signIn,
}) async {
  try {
    await create();
    return SignUpFirebaseResult.created;
  } on FirebaseAuthException catch (e) {
    switch (e.code) {
      case 'email-already-in-use':
        break;
      case 'weak-password':
        return SignUpFirebaseResult.weakPassword;
      case 'invalid-email':
        return SignUpFirebaseResult.badEmail;
      case 'too-many-requests':
        return SignUpFirebaseResult.tooManyTries;
      default:
        return SignUpFirebaseResult.failed;
    }
  }
  try {
    await signIn();
    return SignUpFirebaseResult.existing;
  } on FirebaseAuthException catch (e) {
    switch (e.code) {
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
      case 'INVALID_LOGIN_CREDENTIALS':
        return SignUpFirebaseResult.wrongPassword;
      case 'too-many-requests':
        return SignUpFirebaseResult.tooManyTries;
      default:
        return SignUpFirebaseResult.failed;
    }
  }
}

/// G6 doctor sign-up: core's `auth/doctor_register` with the doctor's own
/// Firebase sign-in (the app mints no token and sends no password).
class CoreDoctorSignUp {
  static const path = 'api/v1/core/auth/doctor_register';

  /// The fields core reads; nothing else is sent. `license_number` and
  /// `id_proof` (the gate's reference to the doctor's own file in the private
  /// document store, never a local path or a public link) are kept by core
  /// once the owner adds their columns; until then core skips them.
  static const fields = {
    'name',
    'phone',
    'dob',
    'gender',
    'treatment_id',
    'category_id',
    'expertise_id',
    'hospital_id',
    'experience',
    'appointment_fees',
    'video_appointment_fees',
    // What the doctor typed beyond the basics: bio, education, languages
    // and the uploaded certificate's link.
    'desc',
    'education',
    'language',
    'certificate',
    'license_number',
    'id_proof',
  };

  final Dio _gateway;
  final Future<String?> Function() _idToken;

  CoreDoctorSignUp({Dio? gateway, Future<String?> Function()? idToken})
      : _gateway = gateway ??
            Dio(BaseOptions(
                baseUrl: Apis.astraBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 20))),
        // Forced, so a just-verified e-mail is in the token.
        _idToken = idToken ??
            (() async => FirebaseAuth.instance.currentUser?.getIdToken(true));

  static Map<String, dynamic> body(Map<String, dynamic> data) => {
        for (final e in data.entries)
          if (fields.contains(e.key) && e.value != null && '${e.value}' != '')
            e.key: e.value,
      };

  Future<DoctorSignUpResult> register(Map<String, dynamic> data) async {
    final token = await _idToken();
    if (token == null || token.isEmpty) {
      throw CoreAuthException.message('Please try signing up again.');
    }
    try {
      final r = await _gateway.post(path,
          data: body(data),
          options: Options(headers: {'Authorization': 'Bearer $token'}));
      final d = r.data is String ? jsonDecode(r.data) : r.data;
      if (d is Map && d['success'] == true) return DoctorSignUpResult.created;
      throw CoreAuthException.message(
          "Couldn't create your account just now. Please try again.");
    } on DioException catch (e) {
      final code = e.response?.statusCode ?? 0;
      final data = e.response?.data;
      final detail = data is Map ? '${data['detail'] ?? ''}' : '';
      switch (code) {
        case 403:
          return DoctorSignUpResult.verifyEmail;
        case 429:
          throw CoreAuthException.rateLimited();
        case 409:
          // Core already has this doctor account (a retried sign-up): don't
          // make another, carry on as created (it waits for approval).
          if (detail.toLowerCase().contains('already have a doctor account')) {
            return DoctorSignUpResult.alreadyRegistered;
          }
          throw CoreAuthException.message(detail.isNotEmpty
              ? detail
              : 'This email already has an account. Sign in instead.');
        case 422:
          throw CoreAuthException.message(detail.isNotEmpty
              ? detail
              : 'Please check the details and try again.');
        default:
          throw CoreAuthException.message(
              "Couldn't create your account just now. Please try again.");
      }
    }
  }
}
