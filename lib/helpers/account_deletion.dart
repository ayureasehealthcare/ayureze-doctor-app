import 'package:dio/dio.dart';

import '../retrofit/apis.dart';

/// What happened to a deletion request sent to the gate.
enum DeletionRequestResult { filed, unavailable }

/// Doctor account deletion is a request the AyurEze team handles.
///
/// The server's `delete-account` endpoint closes a *patient* account, and a
/// doctor account cannot simply be anonymised: patients' consultations,
/// prescriptions and payouts must be handed over first. So the doctor app
/// never calls `delete-account`. After an exact typed confirmation it files
/// an erasure request with the gate (`POST api/v1/account/erasure`, kind
/// doctor), which staff see and run in the admin console (Privacy and
/// erasure) once the handover is done. When the gate can't take it (no
/// sign-in, offline, switched off) the app opens an email to support instead.
class DoctorAccountDeletion {
  DoctorAccountDeletion._();

  /// What the doctor must type, exactly, before the request can be sent.
  static const String confirmWord = 'DELETE';

  static const String supportEmail = 'support@ayureze.in';

  /// True only for the exact word (surrounding spaces ignored, case kept).
  static bool confirmed(String typed) => typed.trim() == confirmWord;

  /// The email that carries the request. Only the doctor's own account
  /// details go in it; no patient information.
  static Uri requestEmail({String? name, String? email, String? phone}) {
    String line(String label, String? v) =>
        (v == null || v.trim().isEmpty) ? '' : '$label: ${v.trim()}\n';
    final body = 'Please delete my AyurEze doctor account.\n\n'
        '${line('Name', name)}${line('Registered email', email)}'
        '${line('Registered phone', phone)}\n'
        'I typed $confirmWord in the app to confirm this request. '
        'I understand the team will contact me to hand over my patients '
        'and confirm before the account is closed.\n';
    return Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: _encode({
        'subject': 'Doctor account deletion request',
        'body': body,
      }),
    );
  }

  /// An email to AyurEze support (Settings, Contact Support). Only the
  /// app version goes in; the doctor writes the rest.
  static Uri supportRequest({String? appVersion, String? subject}) => Uri(
        scheme: 'mailto',
        path: DoctorAccountDeletion.supportEmail,
        query: _encode({
          'subject': subject ?? 'AyurEze Doctor app: support',
          if (appVersion != null && appVersion.isNotEmpty)
            'body': '\n\nApp version: $appVersion\n',
        }),
      );

  // Uri(queryParameters:) encodes spaces as '+', which mail apps show as-is.
  static String _encode(Map<String, String> params) => params.entries
      .map((e) =>
          '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');

  static const String requestPath = 'api/v1/account/erasure';

  /// Files the request with the gate. [token] is the doctor's sign-in.
  static Future<DeletionRequestResult> fileWithGate(String? token,
      {Dio? dio}) async {
    if (token == null || token.isEmpty)
      return DeletionRequestResult.unavailable;
    try {
      final client = dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
      final res = await client.post<dynamic>(requestPath,
          data: {'confirm': confirmWord, 'kind': 'doctor'},
          options: Options(
              headers: {'Authorization': 'Bearer $token'},
              validateStatus: (_) => true));
      final code = res.statusCode ?? 0;
      return code == 200 || code == 201
          ? DeletionRequestResult.filed
          : DeletionRequestResult.unavailable;
    } catch (_) {
      return DeletionRequestResult.unavailable;
    }
  }
}
