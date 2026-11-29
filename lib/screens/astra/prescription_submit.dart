import 'dart:convert';

import 'package:doctro/services/astra_api_service.dart';

/// Shown when Astra answers 403 "Doctor privileges required": the doctor's
/// Astra account doesn't carry the doctor role yet, which only an admin
/// can grant.
const String prescribingNotEnabledMessage =
    "Your account isn't enabled for prescribing yet. Ask the AyurEze admin "
    "to enable prescribing for you, then send this again.";

/// True for an id Astra actually issued. The app used to put the
/// appointment id or a made-up `draft_...` id here, and Astra answered
/// 404 "Prescription not found" every time.
bool isAstraPrescriptionId(String? id) {
  final value = id?.trim() ?? '';
  return value.isNotEmpty && !value.startsWith('draft_');
}

/// One medicine as POST api/v1/api/prescriptions/create expects it
/// (Astra's MedicineItem: name, dosage, frequency, timing, duration_days,
/// shopify_variant_id as a string, instructions).
Map<String, dynamic> createPrescriptionMedicine(Map medicine) {
  String text(String key) => '${medicine[key] ?? ''}'.trim();
  final variant = text('shopify_variant_id');
  final days = int.tryParse(text('duration_days'));
  final instructions = text('instructions');
  final name =
      text('medicine_name').isNotEmpty ? text('medicine_name') : text('name');
  return {
    'name': name,
    if (variant.isNotEmpty) 'shopify_variant_id': variant,
    'dosage': text('dosage'),
    'frequency': text('frequency'),
    if (text('timing').isNotEmpty) 'timing': text('timing'),
    if (days != null) 'duration_days': days,
    if (instructions.isNotEmpty) 'instructions': instructions,
  };
}

/// Body for POST api/v1/api/prescriptions/create. The appointment goes in
/// `consultation_id`, Astra's field for it. `auto_process` is off because
/// the workflow call that follows does the PDF, reminders and order;
/// leaving it on would make reminders and a cart twice.
Map<String, dynamic> buildCreatePrescriptionBody({
  required String patientId,
  required String patientName,
  String? patientPhone,
  required String doctorId,
  String? appointmentId,
  required String diagnosis,
  required List<Map<String, dynamic>> medicines,
  String? lifestyleAdvice,
}) {
  final phone = patientPhone?.trim() ?? '';
  final appointment = appointmentId?.trim() ?? '';
  final advice = lifestyleAdvice?.trim() ?? '';
  return {
    'patient_id': patientId,
    'patient_name': patientName,
    if (phone.isNotEmpty) 'patient_phone': phone,
    'doctor_id': doctorId,
    if (appointment.isNotEmpty) 'consultation_id': appointment,
    'diagnosis': diagnosis,
    'medicines': [for (final m in medicines) createPrescriptionMedicine(m)],
    if (advice.isNotEmpty) 'lifestyle_advice': advice,
    'auto_process': false,
  };
}

/// The id from a prescriptions/create answer
/// (`{"success": true, "prescription_id": "PRES-...", "data": {...}}`).
String? createdPrescriptionId(Map<String, dynamic>? response) {
  if (response == null) return null;
  dynamic id = response['prescription_id'];
  final data = response['data'];
  if ((id == null || '$id'.trim().isEmpty) && data is Map) {
    id = data['prescription_id'];
  }
  final value = id == null ? '' : '$id'.trim();
  return isAstraPrescriptionId(value) ? value : null;
}

typedef AstraCall = Future<Map<String, dynamic>> Function(
    Map<String, dynamic> body);

/// Creates the prescription in Astra, then runs the workflow on the id Astra
/// returned. Keeps that id, so a retry after a failed workflow call reuses
/// it instead of creating a second prescription. If the doctor changes the
/// prescription before retrying, a new one is created for the new content.
class PrescriptionSubmitter {
  PrescriptionSubmitter({
    required this.create,
    required this.execute,
    String? existingPrescriptionId,
  })  : _prescriptionId = isAstraPrescriptionId(existingPrescriptionId)
            ? existingPrescriptionId!.trim()
            : null,
        _existing = isAstraPrescriptionId(existingPrescriptionId);

  final AstraCall create;
  final AstraCall execute;

  String? _prescriptionId;
  String? _createdFor;
  final bool _existing;

  /// The Astra prescription id in use, once there is one.
  String? get prescriptionId => _prescriptionId;

  Future<Map<String, dynamic>> submit({
    required Map<String, dynamic> createBody,
    required Map<String, dynamic> workflowBody,
  }) async {
    final fingerprint = jsonEncode(createBody);
    String? id = _prescriptionId;
    if (id == null || (!_existing && _createdFor != fingerprint)) {
      final response = await create(createBody);
      id = createdPrescriptionId(response);
      if (id == null) {
        throw AstraApiException(
            'Astra did not return a prescription id. Please try again.', null);
      }
      _prescriptionId = id;
      _createdFor = fingerprint;
    }
    return execute({...workflowBody, 'prescription_id': id});
  }
}

/// What to tell the doctor when sending a prescription fails.
String prescriptionSubmitErrorMessage(Object error) {
  final String err = error.toString();
  if (error is AstraApiException &&
      (error.statusCode == 403 ||
          error.message.contains('Doctor privileges required'))) {
    return prescribingNotEnabledMessage;
  }
  if (err.contains('Doctor privileges required'))
    return prescribingNotEnabledMessage;
  if (err.contains('Doctor ID missing')) {
    return 'Doctor session missing. Please login again.';
  }
  if (err.contains('unreachable') ||
      err.contains('Network error') ||
      err.contains('connection') ||
      err.contains('timeout')) {
    return 'Astra server unreachable. Check internet/VPN and retry.';
  }
  final String message = error is AstraApiException
      ? error.message.trim()
      : err
          .replaceFirst('Exception: ', '')
          .replaceFirst('AstraApiException: ', '')
          .trim();
  return message.isEmpty ? 'Submission failed. Please try again.' : message;
}

/// What Smart Prescribe returns when the prescription was sent: the id
/// Astra issued and the rows sent, for a care plan drafted from them.
class PrescriptionSent {
  final String? prescriptionId;
  final List<Map<String, dynamic>> medicines;

  /// Swastu's drafted plan from the visit note, when the prescription came
  /// from a dictation (an AI draft for the doctor to check).
  final String aiPlanNote;

  const PrescriptionSent(
      {this.prescriptionId, this.medicines = const [], this.aiPlanNote = ''});
}
