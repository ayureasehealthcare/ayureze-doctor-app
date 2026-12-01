import 'package:dio/dio.dart';
import 'package:doctro/services/doctor_google_sign_in.dart';
import 'package:flutter_test/flutter_test.dart';

/// A Dio whose every request gets [status] and [body] back, recording what was sent.
Dio fakeDio(int status, Map<String, dynamic> body, List<RequestOptions> sent) {
  final dio = Dio(BaseOptions(baseUrl: 'https://astra.example/'));
  dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
    sent.add(options);
    final response = Response<Map<String, dynamic>>(
        requestOptions: options, statusCode: status, data: body);
    if (status >= 400) {
      handler.reject(DioException(
          requestOptions: options,
          response: response,
          type: DioExceptionType.badResponse));
    } else {
      handler.resolve(response);
    }
  }));
  return dio;
}

void main() {
  test('sends the Firebase ID token, never a password, and returns the session',
      () async {
    final sent = <RequestOptions>[];
    final login = await doctorGoogleSignIn('id-token',
        deviceToken: 'fcm',
        dio: fakeDio(
            200,
            {
              'success': true,
              'msg': 'Signed in',
              'token': '901|abc',
              'data': {'id': 4, 'name': 'Dr Asha', 'verify': 1, 'is_filled': 1}
            },
            sent));
    expect(login.token, '901|abc');
    expect(login.data!.id, 4);
    expect(sent.single.path, 'api/v1/payments/account/doctor-google-signin');
    expect(sent.single.headers['Authorization'], 'Bearer id-token');
    expect(sent.single.data.toString(), isNot(contains('password')));
  });

  test('an unknown Google email means sign up; others are refusals', () async {
    Future<DoctorGoogleRefusal> reason(int status) async {
      try {
        await doctorGoogleSignIn('t',
            dio: fakeDio(status, {'detail': 'x'}, <RequestOptions>[]));
      } on DoctorGoogleSignInException catch (e) {
        return e.reason;
      }
      fail('expected a refusal');
    }

    expect(await reason(404), DoctorGoogleRefusal.noAccount);
    expect(await reason(403), DoctorGoogleRefusal.notDoctor);
    expect(await reason(401), DoctorGoogleRefusal.refused);
  });
}
