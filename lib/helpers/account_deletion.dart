/// Doctor account deletion is a request the AyurEze team handles.
///
/// The server's `delete-account` endpoint closes a *patient* account (it
/// anonymises the caller's users row). No doctor deletion endpoint exists on
/// Laravel, ayureze-core or the gate, and a doctor account cannot simply be
/// anonymised: patients' consultations, prescriptions and payouts must be
/// handed over first. So the doctor app never calls `delete-account`; it asks
/// for an exact typed confirmation and then opens an email to support with
/// the request, and the team confirms before anything is removed.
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

  // Uri(queryParameters:) encodes spaces as '+', which mail apps show as-is.
  static String _encode(Map<String, String> params) => params.entries
      .map((e) =>
          '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');
}
