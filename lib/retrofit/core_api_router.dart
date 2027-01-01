import 'package:dio/dio.dart';

import '../helpers/logger.dart';
import '../services/core_auth.dart';
import '../services/core_flags.dart';
import 'apis.dart';

/// Groups of Laravel endpoints that move to ayureze-core together
/// (docs/backend/LARAVEL_MIGRATION.md §6.2 in the patient repository).
/// Each has its own remote flag.
enum CoreGroup { catalog, profile, bookings, video, prescriptions, money }

/// One Laravel endpoint that ayureze-core can answer.
class CoreRoute {
  final String method;
  final RegExp path;
  final CoreGroup group;

  /// Only read-only requests may be repeated against Laravel after a core
  /// failure (a write might have happened before the failure).
  final bool readOnly;

  const CoreRoute(this.method, this.path, this.group, {this.readOnly = true});
}

/// Sends the endpoints whose group is switched on to ayureze-core
/// (`https://astra.ayureze.in/api/v1/core/<laravel path>`, through the gate)
/// instead of the Laravel server, with the same path, query and body, so the
/// generated API code and the models stay as they are.
///
/// When core fails (a 5xx, a timeout or no connection) a read-only request is
/// asked of Laravel once instead, and after [failuresBeforePause] failures in
/// a row core is left alone for [pause]. A 4xx from core is its answer and is
/// never retried elsewhere: a refusal must not be bypassed.
class CoreApiRouter extends Interceptor {
  static const String coreBase = '${Apis.astraBaseUrl}api/v1/core/';
  static const failuresBeforePause = 3;
  static const pause = Duration(minutes: 2);

  static const _original = 'coreOriginalUrl';
  static const _fellBack = 'coreFellBack';
  static const _originalType = 'coreOriginalContentType';

  /// The Laravel endpoints answered by core, by group.
  static final List<CoreRoute> routes = [
    CoreRoute('GET', RegExp(r'^setting$'), CoreGroup.catalog),
    CoreRoute('GET', RegExp(r'^treatment$'), CoreGroup.catalog),
    CoreRoute('GET', RegExp(r'^categories/\d+$'), CoreGroup.catalog),
    CoreRoute('GET', RegExp(r'^expertise/\d+$'), CoreGroup.catalog),
    CoreRoute('GET', RegExp(r'^hospitals$'), CoreGroup.catalog),
    // G2/D2: the doctor's own profile, photo, video switch, hours and
    // notifications. Writes fall back only when the request never reached core.
    CoreRoute('GET', RegExp(r'^doctor_profile$'), CoreGroup.profile),
    CoreRoute('POST', RegExp(r'^update_doctor$'), CoreGroup.profile,
        readOnly: false),
    CoreRoute('POST', RegExp(r'^doctor_update_image$'), CoreGroup.profile,
        readOnly: false),
    CoreRoute('POST', RegExp(r'^updatePatientVcall$'), CoreGroup.profile,
        readOnly: false),
    CoreRoute('GET', RegExp(r'^working_hours$'), CoreGroup.profile),
    CoreRoute('POST', RegExp(r'^update_time$'), CoreGroup.profile,
        readOnly: false),
    CoreRoute('GET', RegExp(r'^notification$'), CoreGroup.profile),
    // G3/D3: the doctor's own visits only (core answers 404 for any other
    // doctor's). Status changes are validated there and never mark a visit
    // paid.
    CoreRoute('GET', RegExp(r'^doctor_appointment$'), CoreGroup.bookings),
    CoreRoute('GET', RegExp(r'^appointment_details/\d+$'), CoreGroup.bookings),
    CoreRoute('GET', RegExp(r'^appointment_history$'), CoreGroup.bookings),
    CoreRoute('POST', RegExp(r'^status_change$'), CoreGroup.bookings,
        readOnly: false),
    CoreRoute('GET', RegExp(r'^cancel_appointment$'), CoreGroup.bookings),
    CoreRoute('GET', RegExp(r'^doctor_review$'), CoreGroup.bookings),
    // Video: a call token only for the patient of an open visit; the call
    // history of the doctor's own patients.
    CoreRoute('POST', RegExp(r'^generateDoctorAgoraToken$'), CoreGroup.video,
        readOnly: false),
    CoreRoute('POST', RegExp(r'^add_call_history$'), CoreGroup.video,
        readOnly: false),
    CoreRoute('GET', RegExp(r'^video_call_history$'), CoreGroup.video),
    // D5: the medicine list (prescriptions are written in Astra's Smart
    // Prescribe, not here).
    CoreRoute('GET', RegExp(r'^allMedicines$'), CoreGroup.prescriptions),
    // D4: the doctor's own consultation earnings, read only. Plans,
    // subscriptions and commission settlements were retired (owner,
    // 2026-12-08): doctors no longer buy plans.
    CoreRoute('GET', RegExp(r'^payment$'), CoreGroup.money),
  ];

  static int _failures = 0;
  static DateTime? _pausedUntil;

  final Dio _dio;
  final bool Function(CoreGroup group) _enabled;
  final DateTime Function() _now;

  final bool Function() _authEnabled;

  CoreApiRouter(this._dio,
      {bool Function(CoreGroup group)? enabled,
      DateTime Function()? now,
      bool Function()? authEnabled})
      : _enabled = enabled ?? groupEnabled,
        _now = now ?? DateTime.now,
        _authEnabled = authEnabled ?? CoreAuth.isOnNow;

  /// G6: Laravel's sign-in, sign-up, OTP and password paths. With
  /// `core_auth_enabled` on they are refused here, before any network call.
  static final RegExp _laravelAuth = RegExp(
      r'/(doctor_login|doctor_register|login|register|check_otp|'
      r'forgot_password|doctor_change_password|resendOtp/\d+|'
      r'google_sign_in/[^/]*)$');

  static bool isLaravelAuth(Uri uri) =>
      uri.host == Uri.parse(Apis.baseUrl).host &&
      _laravelAuth.hasMatch(uri.path);

  /// The remote flags: the master switch and the group's own flag.
  static bool groupEnabled(CoreGroup group) => switch (group) {
        CoreGroup.catalog => CoreFlags.isOn(CoreFlags.catalog),
        CoreGroup.profile => CoreFlags.isOn(CoreFlags.profile),
        CoreGroup.bookings => CoreFlags.isOn(CoreFlags.bookings),
        CoreGroup.video => CoreFlags.isOn(CoreFlags.video),
        CoreGroup.prescriptions => CoreFlags.isOn(CoreFlags.prescriptions),
        CoreGroup.money => CoreFlags.isOn(CoreFlags.money),
      };

  /// The Laravel path of [uri] (no query), or null when it isn't a Laravel
  /// API address.
  static String? laravelPath(Uri uri) {
    final base = Uri.parse(Apis.baseUrl);
    if (uri.host != base.host || !uri.path.startsWith(base.path)) return null;
    return uri.path.substring(base.path.length).replaceFirst(RegExp('^/+'), '');
  }

  static CoreRoute? routeFor(String method, Uri uri) {
    final path = laravelPath(uri);
    if (path == null) return null;
    for (final r in routes) {
      if (r.method == method.toUpperCase() && r.path.hasMatch(path)) return r;
    }
    return null;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (options.extra[_fellBack] == true) return handler.next(options);
    if (isLaravelAuth(options.uri) && _authEnabled()) {
      return handler.reject(DioException(
          requestOptions: options,
          type: DioExceptionType.cancel,
          error: 'Laravel sign-in is off (core_auth_enabled)'));
    }
    final route = routeFor(options.method, options.uri);
    final paused = _pausedUntil;
    if (route == null ||
        (paused != null && _now().isBefore(paused)) ||
        !_enabled(route.group)) {
      return handler.next(options);
    }
    final original = options.uri;
    final path = laravelPath(original)!;
    options.extra[_original] =
        '${original.scheme}://${original.authority}${original.path}';
    options.extra['coreReadOnly'] = route.readOnly;
    // Core reads JSON; the app's default is Laravel's form encoding, which
    // core refused before it read anything (TestMu 2027-01-01: hours never
    // saved). A Map body goes to core as JSON; a Laravel retry gets the
    // original encoding back.
    if (options.data is Map) {
      options.extra[_originalType] = options.contentType;
      options.contentType = Headers.jsonContentType;
    }
    // An absolute path replaces the base URL; the query parameters stay.
    options.path = '$coreBase$path';
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final extra = response.requestOptions.extra;
    if (extra[_original] != null && extra[_fellBack] != true) _failures = 0;
    handler.next(response);
  }

  static bool _coreFailed(DioException e) {
    final status = e.response?.statusCode;
    if (status != null) return status >= 500;
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.unknown;
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final e = err;
    final options = e.requestOptions;
    final original = options.extra[_original];
    if (original is! String || options.extra[_fellBack] == true) {
      return handler.next(e);
    }
    if (!_coreFailed(e)) return handler.next(e);
    if (++_failures >= failuresBeforePause) {
      _pausedUntil = _now().add(pause);
      _failures = 0;
    }
    final readOnly = options.extra['coreReadOnly'] == true;
    final neverSent = e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout;
    if (!readOnly && !neverSent) return handler.next(e);
    logger.w('AyurEze core failed (${e.response?.statusCode ?? e.type.name}); '
        'asking the Laravel server');
    try {
      final retried = await _dio.fetch(options.copyWith(
        path: original,
        contentType: options.extra.containsKey(_originalType)
            ? options.extra[_originalType] as String?
            : options.contentType,
        extra: {...options.extra, _fellBack: true},
      ));
      return handler.resolve(retried);
    } on DioException catch (err) {
      return handler.next(err);
    }
  }

  /// For tests: forget failures and pauses.
  static void reset() {
    _failures = 0;
    _pausedUntil = null;
  }
}
