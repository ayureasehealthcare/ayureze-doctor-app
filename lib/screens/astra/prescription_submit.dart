import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:doctro/constant/rx_strings.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shown when the doctor's account itself is refused: Astra's 403 "Doctor
/// privileges required" (its doctor role, which only an admin can grant)
/// or the gate's doctor check. Other 403s show the server's reason.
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
///
/// Astra's medicine has no route or Anupana field, so both go first in the
/// instructions ("Route: Oral. Anupana: warm water. ..."), which the PDF
/// prints with the medicine.
Map<String, dynamic> createPrescriptionMedicine(Map medicine) {
  String text(String key) => '${medicine[key] ?? ''}'.trim();
  final variant = text('shopify_variant_id');
  final days = int.tryParse(text('duration_days'));
  final instructions = [
    if (text('route').isNotEmpty) 'Route: ${text('route')}.',
    if (text('anupana').isNotEmpty) 'Anupana: ${text('anupana')}.',
    if (text('instructions').isNotEmpty) text('instructions'),
  ].join(' ');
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

/// Body for POST api/v1/api/prescriptions/create. The Doctro appointment
/// goes in `appointment_id`, which the gate keeps with its record of the
/// prescription and doesn't pass on. Never in Astra's `consultation_id`:
/// that is a link to Astra's own consultations table, which Doctro visits
/// aren't in, and Astra's database refused the prescription (TestMu run
/// 13, foreign key 23503). `auto_process` is off because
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
  String? followUpDate,
}) {
  final phone = patientPhone?.trim() ?? '';
  final appointment = appointmentId?.trim() ?? '';
  final advice = lifestyleAdvice?.trim() ?? '';
  final followUp = followUpDate?.trim() ?? '';
  return {
    'patient_id': patientId,
    'patient_name': patientName,
    if (phone.isNotEmpty) 'patient_phone': phone,
    'doctor_id': doctorId,
    if (appointment.isNotEmpty) 'appointment_id': appointment,
    'diagnosis': diagnosis,
    'medicines': [for (final m in medicines) createPrescriptionMedicine(m)],
    if (advice.isNotEmpty) 'lifestyle_advice': advice,
    if (followUp.isNotEmpty) 'follow_up_date': followUp,
    'auto_process': false,
  };
}

/// The doctor's instructions, Pathya and Apathya as Astra's one
/// `lifestyle_advice` text (Astra has no fields for Pathya/Apathya).
String prescriptionAdvice({
  required String instructions,
  required String pathya,
  required String apathya,
  bool noFollowUp = false,
}) {
  return [
    'Instructions: ${instructions.trim()}',
    'Pathya (follow): ${pathya.trim()}',
    'Apathya (avoid): ${apathya.trim()}',
    if (noFollowUp) 'Follow-up: not needed unless symptoms change.',
  ].join('\n');
}

/// What the prescription as a whole still lacks before the doctor can
/// confirm it (spec §23), named in the language of [t].
List<String> prescriptionFormMissing({
  required String diagnosis,
  required String instructions,
  required String pathya,
  required String apathya,
  required String followUpDate,
  required bool noFollowUp,
  RxTr t = RxStrings.fallback,
}) {
  return [
    if (diagnosis.trim().isEmpty) t(RxStrings.missDiagnosis),
    if (instructions.trim().isEmpty) t(RxStrings.missInstructions),
    if (pathya.trim().isEmpty) t(RxStrings.missPathya),
    if (apathya.trim().isEmpty) t(RxStrings.missApathya),
    if (followUpDate.trim().isEmpty && !noFollowUp) t(RxStrings.missFollowUp),
  ];
}

/// The same content always gives the same text: map keys sorted.
String canonicalJson(Object? value) {
  Object? sort(Object? v) {
    if (v is Map) {
      final keys = v.keys.map((k) => '$k').toList()..sort();
      return {for (final k in keys) k: sort(v[k])};
    }
    if (v is List) return [for (final x in v) sort(x)];
    return v;
  }

  return jsonEncode(sort(value));
}

/// The fingerprint of exactly what the doctor reviewed: sha256 of the
/// create body (patient, doctor, visit, diagnosis, every medicine field,
/// instructions, Pathya/Apathya, follow-up). Any edit changes it, and the
/// gate sends a confirmed prescription only with the fingerprint confirmed.
String prescriptionFingerprint(Map<String, dynamic> createBody) =>
    sha256.convert(utf8.encode(canonicalJson(createBody))).toString();

String _safeKey(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');

/// One key per content: a retried create gives the same prescription.
String createIdempotencyKey(String fingerprint) =>
    'rxc-${fingerprint.substring(0, 48)}';

/// One key per confirmed version of one prescription.
String executeIdempotencyKey(String prescriptionId, String fingerprint) {
  final id = _safeKey(prescriptionId);
  return 'rxe-${id.length > 60 ? id.substring(0, 60) : id}-${fingerprint.substring(0, 32)}';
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

/// An Astra call through the gate with its idempotency key.
typedef AstraCall = Future<Map<String, dynamic>> Function(
    Map<String, dynamic> body, String idempotencyKey);

/// The doctor hasn't confirmed this exact content (never confirmed, or
/// edited since): nothing is sent.
class PrescriptionNotConfirmed implements Exception {
  @override
  String toString() => RxStrings.fallback(RxStrings.notConfirmed);
}

/// Which prescription id Astra issued for which reviewed content, kept on
/// the phone so an app restart mid-send reuses the same prescription (and
/// shows the send still being checked) instead of creating another.
abstract class RxSendLog {
  Future<RxSendEntry?> forFingerprint(String fingerprint);
  Future<List<RxSendEntry>> forPatient(String patientId);
  Future<void> save(RxSendEntry entry);
}

class RxSendEntry {
  final String fingerprint;
  final String prescriptionId;
  final String patientId;
  final String patientName;
  final int at;

  /// created | sending | sent | failed | checking
  final String state;

  const RxSendEntry({
    required this.fingerprint,
    required this.prescriptionId,
    required this.patientId,
    this.patientName = '',
    required this.at,
    required this.state,
  });

  RxSendEntry copyWith({String? state}) => RxSendEntry(
      fingerprint: fingerprint,
      prescriptionId: prescriptionId,
      patientId: patientId,
      patientName: patientName,
      at: at,
      state: state ?? this.state);

  Map<String, dynamic> toJson() => {
        'fp': fingerprint,
        'id': prescriptionId,
        'patient': patientId,
        'name': patientName,
        'at': at,
        'state': state,
      };

  static RxSendEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final fp = '${j['fp'] ?? ''}';
    final id = '${j['id'] ?? ''}';
    if (fp.length < 48 || !isAstraPrescriptionId(id)) return null;
    return RxSendEntry(
        fingerprint: fp,
        prescriptionId: id,
        patientId: '${j['patient'] ?? ''}',
        patientName: '${j['name'] ?? ''}',
        at: j['at'] is int ? j['at'] as int : 0,
        state: '${j['state'] ?? 'created'}');
  }

  /// Still worth showing: not finally sent or failed, within two days.
  bool get open =>
      (state == 'created' || state == 'sending' || state == 'checking') &&
      DateTime.now().millisecondsSinceEpoch - at < 2 * 86400000;
}

/// Kept in memory only (tests, or when the phone's storage isn't there).
class MemoryRxSendLog implements RxSendLog {
  final Map<String, RxSendEntry> entries = {};

  @override
  Future<RxSendEntry?> forFingerprint(String fingerprint) async =>
      entries[fingerprint];

  @override
  Future<List<RxSendEntry>> forPatient(String patientId) async =>
      entries.values.where((e) => e.patientId == patientId).toList()
        ..sort((a, b) => b.at.compareTo(a.at));

  @override
  Future<void> save(RxSendEntry entry) async =>
      entries[entry.fingerprint] = entry;
}

/// Kept in SharedPreferences: the last 30 sends, 14 days at most.
class PrefsRxSendLog implements RxSendLog {
  static const _key = 'astra_rx_send_log_v1';

  Future<List<RxSendEntry>> _all() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return [];
      final list = jsonDecode(raw);
      final cutoff = DateTime.now().millisecondsSinceEpoch - 14 * 86400000;
      return [
        for (final j in list is List ? list : const [])
          if (RxSendEntry.fromJson(j) case final e? when e.at > cutoff) e
      ];
    } catch (_) {
      return [];
    }
  }

  @override
  Future<RxSendEntry?> forFingerprint(String fingerprint) async {
    for (final e in await _all()) {
      if (e.fingerprint == fingerprint) return e;
    }
    return null;
  }

  @override
  Future<List<RxSendEntry>> forPatient(String patientId) async =>
      (await _all()).where((e) => e.patientId == patientId).toList()
        ..sort((a, b) => b.at.compareTo(a.at));

  @override
  Future<void> save(RxSendEntry entry) async {
    try {
      final all = (await _all())
          .where((e) => e.fingerprint != entry.fingerprint)
          .toList()
        ..add(entry)
        ..sort((a, b) => b.at.compareTo(a.at));
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _key, jsonEncode([for (final e in all.take(30)) e.toJson()]));
    } catch (_) {
      // The gate's idempotency keys still prevent a second prescription.
    }
  }
}

/// How a send ended, as far as anyone knows.
enum RxSendResult {
  /// Astra ran the workflow on the confirmed prescription (now or earlier).
  sent,

  /// No answer in time, or still running: being checked, never "sent".
  checking,

  /// The gate couldn't tell whether the last send finished; sending again
  /// may make a second order and reminders, so only on the doctor's say.
  unknown,
}

class RxSendOutcome {
  final RxSendResult result;
  final String prescriptionId;
  final Map<String, dynamic>? delivery;
  final bool duplicate;

  const RxSendOutcome(this.result, this.prescriptionId,
      {this.delivery, this.duplicate = false});
}

/// Creates the prescription in Astra, then runs the workflow on the id Astra
/// returned, only for the content the doctor confirmed. Keeps that id (and
/// the phone's send log keeps it across restarts), so a retry after a failed
/// or timed-out call reuses it instead of creating a second prescription.
/// The gate makes both calls idempotent with the keys sent. If the doctor
/// changes the prescription, its fingerprint changes: a new confirmation and
/// a new prescription.
class PrescriptionSubmitter {
  PrescriptionSubmitter({
    required this.create,
    required this.execute,
    String? existingPrescriptionId,
    RxSendLog? log,
  })  : _prescriptionId = isAstraPrescriptionId(existingPrescriptionId)
            ? existingPrescriptionId!.trim()
            : null,
        _existing = isAstraPrescriptionId(existingPrescriptionId),
        log = log ?? MemoryRxSendLog();

  final AstraCall create;
  final AstraCall execute;
  final RxSendLog log;

  String? _prescriptionId;
  String? _createdFor;
  final bool _existing;
  bool _busy = false;

  /// The Astra prescription id in use, once there is one.
  String? get prescriptionId => _prescriptionId;

  /// A send is in flight (a second tap does nothing).
  bool get busy => _busy;

  Future<RxSendOutcome> submit({
    required Map<String, dynamic> createBody,
    required Map<String, dynamic> workflowBody,
    required String? confirmedFingerprint,
    bool resend = false,
  }) async {
    final fingerprint = prescriptionFingerprint(createBody);
    if (confirmedFingerprint != fingerprint) throw PrescriptionNotConfirmed();
    if (_busy) {
      throw AstraApiException(RxStrings.fallback(RxStrings.errBusy), 409);
    }
    _busy = true;
    try {
      String? id = _prescriptionId;
      if (id == null || (!_existing && _createdFor != fingerprint)) {
        id = (await log.forFingerprint(fingerprint))?.prescriptionId;
        if (id == null) {
          final response =
              await create(createBody, createIdempotencyKey(fingerprint));
          id = createdPrescriptionId(response);
          if (id == null) {
            throw AstraApiException(
                RxStrings.fallback(RxStrings.errNoId), null);
          }
        }
        _prescriptionId = id;
        _createdFor = fingerprint;
      }
      final entry = RxSendEntry(
          fingerprint: fingerprint,
          prescriptionId: id,
          patientId: '${createBody['patient_id'] ?? ''}',
          patientName: '${createBody['patient_name'] ?? ''}',
          at: DateTime.now().millisecondsSinceEpoch,
          state: 'sending');
      await log.save(entry);
      try {
        final answer = await execute({
          ...workflowBody,
          'prescription_id': id,
          'confirmation': {
            'confirm': resend ? 'resend' : 'send',
            'fingerprint': fingerprint
          },
        }, executeIdempotencyKey(id, fingerprint));
        await log.save(entry.copyWith(state: 'sent'));
        final delivery = answer['delivery'];
        return RxSendOutcome(RxSendResult.sent, id,
            delivery:
                delivery is Map ? Map<String, dynamic>.from(delivery) : null,
            duplicate: answer['duplicate'] == true);
      } on AstraApiException catch (e) {
        final kind = rxSendFailureKind(e);
        if (kind == RxSendResult.checking || kind == RxSendResult.unknown) {
          await log.save(entry.copyWith(state: 'checking'));
          return RxSendOutcome(kind!, id);
        }
        await log.save(entry.copyWith(state: 'failed'));
        rethrow;
      }
    } finally {
      _busy = false;
    }
  }
}

/// A timeout or "still running" is being checked; the gate's "couldn't
/// confirm whether it finished" is unknown; anything else is a failure.
RxSendResult? rxSendFailureKind(AstraApiException e) {
  final m = e.message.toLowerCase();
  if (m.contains("couldn't confirm whether") ||
      m.contains('could not confirm whether')) {
    return RxSendResult.unknown;
  }
  if (e.statusCode == 504 ||
      (e.statusCode == 409 &&
          (m.contains('being sent') || m.contains('still being created'))) ||
      (e.statusCode == null &&
          (m.contains('timeout') || m.contains('timed out')))) {
    return RxSendResult.checking;
  }
  return null;
}

/// What to tell the doctor when sending a prescription fails, in the
/// language of [t]. Astra's own error text is shown as Astra sent it; only
/// the app's own messages are translated, and a raw database error is never
/// shown: the doctor gets "Astra couldn't save this prescription" instead.
String prescriptionSubmitErrorMessage(Object error,
    {RxTr t = RxStrings.fallback}) {
  final String err = error.toString();
  final raw = error is AstraApiException ? error.message : err;
  if (raw.contains(astraRawErrorMessage) || isRawServerError(raw)) {
    return t(RxStrings.errNotSaved);
  }
  if (err.contains(astraPrivilegesRefusal)) {
    return t(RxStrings.errNotEnabled);
  }
  if (isPrescribingRefusal(error)) {
    // The gate's doctor check refused the account: the same advice, with
    // the gate's own words so the admin knows which check it was.
    final detail =
        error is AstraApiException ? error.message.trim() : err.trim();
    return '${t(RxStrings.errNotEnabled)}\n$detail';
  }
  if (error is AstraApiException && error.statusCode == 403) {
    // Any other refusal (e.g. no visit with this patient): the server's
    // reason as it sent it, never "not enabled".
    final detail = error.message.trim();
    return detail.isEmpty ? t(RxStrings.errFailed) : detail;
  }
  if (err.contains('Doctor ID missing')) {
    return t(RxStrings.errSession);
  }
  if (err.contains('unreachable') ||
      err.contains('Network error') ||
      err.contains('connection') ||
      err.contains('timeout')) {
    return t(RxStrings.errUnreachable);
  }
  final String message = error is AstraApiException
      ? error.message.trim()
      : err
          .replaceFirst('Exception: ', '')
          .replaceFirst('AstraApiException: ', '')
          .trim();
  if (message.isEmpty) return t(RxStrings.errFailed);
  // The submitter's own messages (not Astra's), and the gate's for a
  // prescription Astra couldn't save (the same words as the app's).
  for (final key in const [
    RxStrings.errBusy,
    RxStrings.errNoId,
    RxStrings.errNotSaved
  ]) {
    if (message == RxStrings.fallback(key)) return t(key);
  }
  return message;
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

/// Whether Astra's answer to its doctor sign-in (GET api/v1/auth/login,
/// `user.role`, the role its prescription endpoints check) lets this
/// sign-in prescribe: true for doctor / admin / superadmin, false for
/// patient (Astra's role when the doctor isn't in its doctors table yet),
/// null when the answer doesn't say.
bool? prescribingAllowedByRole(Object? answer) {
  Object? role;
  if (answer is Map) {
    final user = answer['user'] ??
        (answer['data'] is Map ? (answer['data'] as Map)['user'] : null);
    role = user is Map ? user['role'] : answer['role'];
  }
  final value = '${role ?? ''}'.trim().toLowerCase();
  if (const {'doctor', 'admin', 'superadmin'}.contains(value)) return true;
  if (value == 'patient') return false;
  return null;
}

/// Astra's refusal on create when its role for the sign-in isn't doctor.
const String astraPrivilegesRefusal = 'Doctor privileges required';

/// The gate's refusals of the account itself on the prescription addresses
/// (tools/astra-guard: the doctor-only check, and a doctor whose
/// prescribing staff revoked in the console).
const List<String> gatePrescribingRefusals = [
  'Only doctors can do this',
  'Prescribing was turned off for your account',
];

/// True when [error] refuses the doctor's account itself, whoever the
/// patient is: Astra's 403 "Doctor privileges required" or the gate's
/// doctor check. Other 403s (no visit with this patient, another doctor's
/// prescription) are not: they are said as the server sent them.
bool isPrescribingRefusal(Object error) {
  final text = error is AstraApiException ? error.message : error.toString();
  if (text.contains(astraPrivilegesRefusal)) return true;
  final forbidden = error is! AstraApiException || error.statusCode == 403;
  return forbidden && gatePrescribingRefusals.any(text.contains);
}

/// The gate's GET api/v1/doctor/prescribing answer (`allowed`: the same
/// account checks a send meets): true, false, or null when it can't say.
bool? prescribingAllowedByGate(Object? answer) {
  if (answer is! Map) return null;
  final allowed = answer['allowed'];
  return allowed is bool ? allowed : null;
}

/// The up-front answer for Smart Prescribe's banner. Only the gate's
/// answer ([gate], the send's own checks) can say "allowed". Astra's
/// sign-in role ([loginRole], GET api/v1/auth/login) is only a fallback
/// while the gate doesn't have that address: "patient" means Astra will
/// refuse, but "doctor" doesn't mean the gate's check passes, so it is
/// unknown, not allowed.
bool? prescribingUpFront({Object? gate, bool gateAnswered = false, Object? loginRole}) {
  if (gateAnswered) return prescribingAllowedByGate(gate);
  return prescribingAllowedByRole(loginRole) == false ? false : null;
}

/// Remembers, per doctor, that Astra refused to let them prescribe, so
/// Smart Prescribe says so when it opens next time, not only at Send.
class PrescribingRefusals {
  static const _key = 'astra_rx_not_enabled_v1';

  static Future<Set<String>> _all(SharedPreferences prefs) async =>
      (prefs.getStringList(_key) ?? const <String>[]).toSet();

  static Future<bool> isRefused(String doctorId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (await _all(prefs)).contains(doctorId);
    } catch (_) {
      return false;
    }
  }

  static Future<void> remember(String doctorId, bool refused) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final all = await _all(prefs);
      final changed = refused ? all.add(doctorId) : all.remove(doctorId);
      if (changed) await prefs.setStringList(_key, all.toList());
    } catch (_) {
      // Storage unavailable: the send-time message still says it.
    }
  }
}
