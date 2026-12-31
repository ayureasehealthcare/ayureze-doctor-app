import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/retrofit/core_api_router.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/services/core_auth.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/services/doctor_google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackend implements HttpClientAdapter {
  final List<String> calls = [];
  final List<Object?> bodies = [];
  final List<Map<String, dynamic>> headers = [];
  ResponseBody Function(RequestOptions o) answer;
  FakeBackend(this.answer);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add('${options.method} ${options.uri.host}${options.uri.path}');
    bodies.add(options.data);
    headers.add(options.headers);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(Object body, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });

class FakeFirebase implements CoreAuthFirebase {
  final List<String> calls = [];
  String? passwordError;

  @override
  Future<void> signInWithPassword(String email, String password) async {
    calls.add('password');
    if (passwordError != null) {
      throw FirebaseAuthException(code: passwordError!);
    }
  }

  @override
  Future<void> signInWithCustomToken(String token) async =>
      calls.add('custom:$token');

  @override
  Future<void> linkPassword(String email, String password) async =>
      calls.add('link');

  @override
  Future<void> sendPasswordReset(String email) async => calls.add('reset');

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async =>
      calls.add('change');
}

Dio gateway(FakeBackend b) =>
    Dio(BaseOptions(baseUrl: Apis.astraBaseUrl))..httpClientAdapter = b;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CoreAuth.reset();
    CoreAuthService.reset();
    CoreFlags.reset();
  });

  test('core_auth_enabled is one of the core switches, off by default',
      () async {
    expect(CoreFlags.known, contains('core_auth_enabled'));
    expect(CoreAuth.isOnNow(), isFalse);
    await CoreFlags.refresh(
        force: true,
        fetch: () async => {
              'flags': {'core_api_enabled': true, 'core_auth_enabled': true}
            });
    expect(CoreAuth.isOnNow(), isTrue);
  });

  group('router: Laravel sign-in calls', () {
    late FakeBackend backend;
    Dio build(bool authOn) {
      final d = Dio(BaseOptions(baseUrl: Apis.baseUrl));
      d.httpClientAdapter = backend;
      d.interceptors.add(
          CoreApiRouter(d, enabled: (_) => false, authEnabled: () => authOn));
      return d;
    }

    setUp(() => backend = FakeBackend((_) => json({'success': true})));

    test('flag off: doctor_login, forgot_password and OTP go to Laravel',
        () async {
      final api = RestClient(build(false));
      await api.loginRequest({'email': 'd@b.co', 'password': 'x'});
      await api.forgotPasswordScreen({'email': 'd@b.co'});
      await api.otpVerifyRequest({'user_id': 1, 'otp': '1234'});
      expect(backend.calls, [
        'POST ayureze.org/public/api/doctor_login',
        'POST ayureze.org/public/api/forgot_password',
        'POST ayureze.org/public/api/check_otp',
      ]);
    });

    test('flag on: refused locally, nothing sent', () async {
      final api = RestClient(build(true));
      for (final call in [
        () => api.loginRequest({'email': 'd@b.co', 'password': 'x'}),
        () => api.registerRequest({'email': 'd@b.co'}),
        () => api.forgotPasswordScreen({'email': 'd@b.co'}),
        () => api.otpVerifyRequest({'user_id': 1, 'otp': '1234'}),
        () => api.resentOtpRequest(1),
        () => api.changePasswordRequest({'old_password': 'x'}),
      ]) {
        await expectLater(call(), throwsA(isA<DioException>()));
      }
      expect(backend.calls, isEmpty);
    });
  });

  group('e-mail sign-in', () {
    test('old password account: legacy_login custom token, then linked',
        () async {
      final fb = FakeFirebase()..passwordError = 'invalid-credential';
      final core =
          FakeBackend((_) => json({'success': true, 'custom_token': 'ct'}));
      await CoreAuthService(firebase: fb, gateway: gateway(core))
          .signInWithEmail('d@b.co', 'pw');
      expect(
          core.calls, ['POST astra.ayureze.in/api/v1/core/auth/legacy_login']);
      expect(fb.calls, ['password', 'custom:ct', 'link']);
    });

    test('failures are generic; 429 is a wait message', () async {
      final fb = FakeFirebase()..passwordError = 'invalid-credential';
      final core = FakeBackend((_) => json({'detail': 'x'}, 401));
      final s = CoreAuthService(firebase: fb, gateway: gateway(core));
      await expectLater(
          s.signInWithEmail('d@b.co', 'pw'),
          throwsA(isA<CoreAuthException>().having(
              (e) => e.message, 'msg', CoreAuthException.genericMessage())));
      core.answer = (_) => json({'detail': 'Wait a minute'}, 429);
      await expectLater(
          s.signInWithEmail('d@b.co', 'pw'),
          throwsA(isA<CoreAuthException>()
              .having((e) => e.rateLimited, 'rateLimited', isTrue)));
      core.calls.clear();
      await expectLater(
          s.signInWithEmail('d@b.co', 'pw'), throwsA(isA<CoreAuthException>()));
      expect(core.calls, isEmpty);
    });

    test('the doctor account comes from doctor-signin with the Firebase token',
        () async {
      final b = FakeBackend((_) => json({
            'success': true,
            'msg': 'ok',
            'token': 'firebase-id-token',
            'data': {'id': 79, 'name': 'Dr A'}
          }));
      final r = await doctorGoogleSignIn('firebase-id-token',
          dio: gateway(b), path: doctorSignInPath);
      expect(r.token, 'firebase-id-token');
      expect(b.calls.single,
          'POST astra.ayureze.in/api/v1/payments/account/doctor-signin');
      expect(b.headers.single['Authorization'], 'Bearer firebase-id-token');
    });
  });

  group('doctor sign-up through core', () {
    final data = {
      'name': 'Dr A',
      'email': 'd@b.co',
      'password': 'secret-pw',
      'phone': '9876543210',
      'treatment_id': 1,
      'experience': '',
      'certificate': 'https://x',
      'desc': 'Panchakarma',
      'education': 'BAMS',
      'language': 'English, Tamil',
      'license_number': 'TN-1',
      'id_proof':
          'https://astra.ayureze.in/api/v1/registry/doctor/document/fb-u/id_proof_1_a.jpg',
      'id_proof_path': '/local/file.jpg',
    };

    test('sends only core fields, never the password; no token minted',
        () async {
      final b = FakeBackend((_) => json({'success': true, 'data': {}}));
      final r = await CoreDoctorSignUp(
          gateway: gateway(b), idToken: () async => 'idt').register(data);
      expect(r, DoctorSignUpResult.created);
      expect(b.calls.single,
          'POST astra.ayureze.in/api/v1/core/auth/doctor_register');
      expect(b.bodies.single, {
        'name': 'Dr A',
        'phone': '9876543210',
        'treatment_id': 1,
        'desc': 'Panchakarma',
        'education': 'BAMS',
        'language': 'English, Tamil',
        'certificate': 'https://x',
        // kept by core once its columns exist; the local file path never goes
        'license_number': 'TN-1',
        'id_proof':
            'https://astra.ayureze.in/api/v1/registry/doctor/document/fb-u/id_proof_1_a.jpg',
      });
      expect((b.bodies.single as Map).containsKey('id_proof_path'), isFalse);
      expect(b.headers.single['Authorization'], 'Bearer idt');
    });

    test('403 means verify the e-mail; 409 and 429 are reported', () async {
      final b = FakeBackend((_) => json({'detail': 'Verify'}, 403));
      final s = CoreDoctorSignUp(gateway: gateway(b), idToken: () async => 'i');
      expect(await s.register(data), DoctorSignUpResult.verifyEmail);
      b.answer = (_) => json({'detail': 'Sign in instead.'}, 409);
      await expectLater(
          s.register(data),
          throwsA(isA<CoreAuthException>()
              .having((e) => e.message, 'msg', 'Sign in instead.')));
      b.answer = (_) => json({'detail': 'slow'}, 429);
      await expectLater(
          s.register(data),
          throwsA(isA<CoreAuthException>()
              .having((e) => e.rateLimited, 'rateLimited', isTrue)));
    });

    test('a retried sign-up core already made is reconciled, not made twice',
        () async {
      final b = FakeBackend((_) => json(
          {'detail': 'You already have a doctor account. Sign in instead.'},
          409));
      final s = CoreDoctorSignUp(gateway: gateway(b), idToken: () async => 'i');
      expect(await s.register(data), DoctorSignUpResult.alreadyRegistered);
      expect(b.calls, hasLength(1));
      // Another account's e-mail (not linked to this sign-in) still refuses.
      b.answer = (_) =>
          json({'detail': 'Sign in with your existing account instead.'}, 409);
      await expectLater(
          s.register(data),
          throwsA(isA<CoreAuthException>().having((e) => e.message, 'msg',
              'Sign in with your existing account instead.')));
    });
  });
}
