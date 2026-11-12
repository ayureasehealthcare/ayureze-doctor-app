/// Finds a patient's latest Astra intake (Astra Fill) safely.
///
/// The Laravel appointment's user id is not an Astra patient id, so looking
/// the intake up by it can return another patient's record. Instead the
/// Astra patient is found by phone, and only a result whose phone matches
/// the appointment's phone is used.
library;

/// The last 10 digits of a phone number ("+91 98765-43210" -> "9876543210"),
/// or null when there are fewer than 10 digits.
String? normalizePhone(String? phone) {
  final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return null;
  return digits.substring(digits.length - 10);
}

bool phonesMatch(String? a, String? b) {
  final na = normalizePhone(a);
  return na != null && na == normalizePhone(b);
}

class PatientIntakeResult {
  /// The intake, or null when there is none for this patient.
  final Map<String, dynamic>? intake;

  /// True when Astra couldn't be reached or answered with an error.
  final bool failed;

  const PatientIntakeResult._(this.intake, this.failed);
  const PatientIntakeResult.found(Map<String, dynamic> intake)
      : this._(intake, false);
  const PatientIntakeResult.none() : this._(null, false);
  const PatientIntakeResult.failed() : this._(null, true);
}

/// [searchByPhone] and [latestIntake] should throw on network/server errors
/// and return empty results when there simply is no data.
Future<PatientIntakeResult> resolvePatientIntake({
  required String? phone,
  required Future<List<dynamic>> Function(String phoneDigits) searchByPhone,
  required Future<Map<String, dynamic>> Function(String astraPatientId)
      latestIntake,
}) async {
  final digits = normalizePhone(phone);
  if (digits == null) return const PatientIntakeResult.none();
  try {
    final results = await searchByPhone(digits);
    for (final result in results) {
      if (result is! Map) continue;
      final resultPhone =
          result['phone'] ?? result['phone_number'] ?? result['mobile'];
      if (!phonesMatch(resultPhone?.toString(), digits)) continue;
      // Same id order the screen used before: Astra id, then uid.
      final id = (result['id'] ?? result['uid'])?.toString();
      if (id == null || id.isEmpty) continue;
      final intake = await latestIntake(id);
      return intake.isEmpty
          ? const PatientIntakeResult.none()
          : PatientIntakeResult.found(intake);
    }
    return const PatientIntakeResult.none();
  } catch (_) {
    return const PatientIntakeResult.failed();
  }
}
