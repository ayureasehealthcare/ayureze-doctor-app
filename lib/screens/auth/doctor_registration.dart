import 'package:doctro/model/register.dart';

/// Shown after sign-up: without a clinic, patients can't book the doctor.
const String addClinicAfterSignupMessage =
    "Your account has been created. Before patients can book you, open "
    "Profile and choose your clinic.";

final RegExp _successMessage = RegExp(
  r'(successfully\s+(registered|created|signed\s*up))|'
  r'((registered|created|registration\s+(is\s+)?)\s*successful(ly)?)|'
  r'(registration\s+complete)',
  caseSensitive: false,
);

final RegExp _errorMessage = RegExp(
  r'\b(already|exists?|taken|invalid|fail(ed|ure)?|error|required|unable|'
  r'not\s+(registered|created)|unsuccessful(ly)?)\b',
  caseSensitive: false,
);

/// Whether doctor_register actually created the account.
///
/// The server has answered `success: false` with msg "Successfully
/// registered" and the new user in `data`, so `success` alone can't be
/// trusted. A message that says it worked, or a created user id, counts as
/// success; a message that reads as an error never does.
bool doctorRegistrationSucceeded(Register response) {
  if (response.success == true) return true;
  final msg = (response.msg ?? '').trim();
  if (msg.isNotEmpty &&
      _errorMessage.hasMatch(msg) &&
      !_successMessage.hasMatch(msg)) {
    return false;
  }
  if (_successMessage.hasMatch(msg)) return true;
  final id = response.data?.id;
  return id != null && id > 0;
}

/// A real clinic id from the server's `hospital_id` (one id, or several
/// separated by commas), or null for anything else - such as a licence
/// number that older sign-ups stored there by mistake.
String? clinicIdOrNull(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) return null;
  final parts =
      value.split(',').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return null;
  for (final p in parts) {
    final n = int.tryParse(p);
    if (n == null || n <= 0) return null;
  }
  return parts.join(',');
}

/// The licence and clinic fields of the sign-up / profile body. The licence
/// goes in `license_number` only; `hospital_id` is sent only for a real
/// clinic, so the licence never lands in the clinic field.
Map<String, dynamic> doctorLicenceAndClinicFields({
  required String licenceNumber,
  String? clinicId,
}) {
  final clinic = clinicIdOrNull(clinicId);
  return {
    'license_number': licenceNumber.trim(),
    if (clinic != null) 'hospital_id': clinic,
  };
}

/// Shown after a legacy sign-up whose certificate or ID proof couldn't be
/// uploaded (no sign-in token in the answer, or the upload failed).
const String addDocumentsAfterSignupMessage =
    "Open Profile to add your certificate and ID proof.";

/// The success-screen line after a legacy sign-up: what the doctor still has
/// to do in Profile (clinic, documents), or null when nothing is left.
String? afterSignupMessage(
    {required bool hasClinic, required bool hasDocuments}) {
  final parts = [
    if (!hasClinic) addClinicAfterSignupMessage,
    if (!hasDocuments) addDocumentsAfterSignupMessage,
  ];
  return parts.isEmpty ? null : parts.join(' ');
}

/// True when both the certificate and the ID proof URLs are in [data].
bool hasBothDocuments(Map<String, dynamic> data) =>
    '${data['certificate'] ?? ''}'.isNotEmpty &&
    '${data['id_proof'] ?? ''}'.isNotEmpty;

/// The profile update that adds the documents uploaded after a legacy
/// sign-up: the same fields Profile sends, never the password, the local
/// file paths or sign-up-only fields.
Map<String, dynamic> documentsUpdateBody(Map<String, dynamic> finalData) {
  const skip = {
    'password',
    'password_confirmation',
    'confirm_password',
    'certificate_path',
    'id_proof_path',
    'unique_id',
    'is_face_verified',
  };
  return {
    for (final e in finalData.entries)
      if (!skip.contains(e.key)) e.key: e.value,
    'is_filled': 1,
  };
}
