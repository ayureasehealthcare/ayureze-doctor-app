import 'package:dio/dio.dart';
import 'package:doctro/model/login.dart';
import 'package:doctro/retrofit/apis.dart';

/// Why a Google sign-in didn't give a doctor session.
enum DoctorGoogleRefusal {
  /// No AyurEze account uses this Google email yet: offer sign-up.
  noAccount,

  /// The account exists but isn't a doctor.
  notDoctor,

  /// The Google sign-in wasn't accepted (expired, unverified email).
  refused,
}

class DoctorGoogleSignInException implements Exception {
  final DoctorGoogleRefusal reason;
  final String message;
  DoctorGoogleSignInException(this.reason, this.message);

  @override
  String toString() => message;
}

/// Signs a doctor in with Google: the server checks the Firebase ID token
/// (a Google sign-in with a verified email) and returns an AyurEze login
/// token, so the app never sends a shared password for Google accounts.
Future<LoginResponse> doctorGoogleSignIn(String firebaseIdToken,
    {String? deviceToken,
    Dio? dio,
    String path = 'api/v1/payments/account/doctor-google-signin'}) async {
  final client = dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
  try {
    final r = await client.post<Map<String, dynamic>>(
      path,
      data: {'device_token': deviceToken},
      options: Options(headers: {'Authorization': 'Bearer $firebaseIdToken'}),
    );
    final login = LoginResponse.fromJson(r.data ?? const {});
    if (login.success != true || (login.token ?? '').isEmpty) {
      throw DoctorGoogleSignInException(
          DoctorGoogleRefusal.refused, login.msg ?? "Couldn't sign you in.");
    }
    return login;
  } on DioException catch (e) {
    final code = e.response?.statusCode ?? 0;
    final data = e.response?.data;
    final detail = data is Map ? '${data['detail'] ?? ''}' : '';
    switch (code) {
      case 404:
        throw DoctorGoogleSignInException(
            DoctorGoogleRefusal.noAccount, detail);
      case 403:
        throw DoctorGoogleSignInException(
            DoctorGoogleRefusal.notDoctor,
            detail.isEmpty
                ? 'This Google account is not an AyurEze doctor.'
                : detail);
      case 401:
        throw DoctorGoogleSignInException(DoctorGoogleRefusal.refused,
            detail.isEmpty ? "Your Google sign-in wasn't accepted." : detail);
      default:
        rethrow;
    }
  }
}

/// G6: any Firebase sign-in (e-mail/password too) of an approved doctor;
/// the answer's `token` is the caller's own Firebase ID token.
const doctorSignInPath = 'api/v1/payments/account/doctor-signin';
