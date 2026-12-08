import 'package:dio/dio.dart';

import 'copilot_service.dart';
import 'core_flags.dart';

/// Phase J, the doctor co-pilot loop: the doctor's notes and plan for Swastu
/// (`/api/v1/doctor/patients/{patient}/swastu-plan` at the gate). Swastu's
/// summary is an AI draft; only the text the doctor approves, with its last
/// valid day, reaches Swastu, and a new approval replaces the old one. The
/// gate checks that this doctor treats the patient; behind the remote flag
/// [CoreFlags.copilotLoop] (off unless the gate says on).
class SwastuPlan {
  final int id;
  final String status;
  final String text;
  final String validUntil;
  final bool aiDraft;
  final List<String> sources;
  final String fingerprint;
  final int? version;
  final String doctorName;
  final String? approvedOn;

  /// sent / failed / no_app / off / pending (approved plans only).
  final String? sync;

  const SwastuPlan(
      {required this.id,
      required this.status,
      required this.text,
      required this.validUntil,
      this.aiDraft = false,
      this.sources = const [],
      this.fingerprint = '',
      this.version,
      this.doctorName = '',
      this.approvedOn,
      this.sync});

  static SwastuPlan? fromJson(Object? data) {
    if (data is! Map || data['id'] is! int) return null;
    final sources = data['sources'];
    return SwastuPlan(
      id: data['id'] as int,
      status: '${data['status'] ?? ''}',
      text: '${data['text'] ?? ''}',
      validUntil: '${data['valid_until'] ?? ''}',
      aiDraft: data['ai_draft'] == true,
      sources: [for (final s in (sources is List ? sources : const [])) '$s'],
      fingerprint: '${data['fingerprint'] ?? ''}',
      version: data['version'] is int ? data['version'] as int : null,
      doctorName: '${data['doctor_name'] ?? ''}',
      approvedOn: data['approved_on'] is String ? data['approved_on'] as String : null,
      sync: data['sync'] is String ? data['sync'] as String : null,
    );
  }
}

class SwastuPlanView {
  /// The approved plan Swastu follows now (null when none in effect).
  final SwastuPlan? current;

  /// This doctor's open draft (never shown to the patient or Swastu).
  final SwastuPlan? draft;
  final bool already;

  const SwastuPlanView({this.current, this.draft, this.already = false});

  static SwastuPlanView fromJson(Object? data) {
    final map = data is Map ? data : const {};
    return SwastuPlanView(
        current: SwastuPlan.fromJson(map['current']),
        draft: SwastuPlan.fromJson(map['draft']),
        already: map['already'] == true);
  }
}

/// What the patient told Swastu since the last visit (only with their memory
/// consent): each item with its date and source.
class SwastuMemoryItem {
  final String text;
  final String date;
  final String source;
  const SwastuMemoryItem(this.text, this.date, this.source);
}

class SwastuMemory {
  /// null: unknown (no app sign-in); false: the patient has memory off.
  final bool? consent;
  final List<SwastuMemoryItem> items;
  const SwastuMemory({this.consent, this.items = const []});

  static SwastuMemory? fromJson(Object? data) {
    if (data is! Map) return null;
    final items = data['items'];
    return SwastuMemory(
      consent: data['consent'] is bool ? data['consent'] as bool : null,
      items: [
        for (final i in (items is List ? items : const []))
          if (i is Map && '${i['text'] ?? ''}'.trim().isNotEmpty)
            SwastuMemoryItem('${i['text']}'.trim(), '${i['date'] ?? ''}', '${i['source'] ?? ''}')
      ],
    );
  }
}

class SwastuPlanException implements Exception {
  final int? status;
  final String message;
  const SwastuPlanException(this.status, this.message);

  @override
  String toString() => message;
}

class SwastuPlanService {
  final Dio _dio;
  final Future<String?> Function() _token;

  SwastuPlanService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions(receive: const Duration(seconds: 30))),
        _token = token ?? CopilotService.doctorToken;

  /// Whether the doctor app shows the co-pilot loop (remote flag, off by
  /// default).
  static bool get enabled => CoreFlags.isFeatureOn(CoreFlags.copilotLoop);

  String _url(String patient, [String action = '']) =>
      'api/v1/doctor/patients/$patient/swastu-plan${action.isEmpty ? '' : '/$action'}';

  Future<SwastuPlanView> _send(String method, String patient, {String action = '', Object? data}) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const SwastuPlanException(401, 'Please sign in again.');
    }
    try {
      final r = await _dio.request(_url(patient, action),
          data: data, options: Options(method: method, headers: {'Authorization': 'Bearer $token'}));
      return SwastuPlanView.fromJson(r.data);
    } on DioException catch (e) {
      final detail = e.response?.data is Map ? (e.response!.data as Map)['detail'] : null;
      throw SwastuPlanException(e.response?.statusCode, detail is String && detail.isNotEmpty ? detail : '$e');
    }
  }

  Future<SwastuPlanView> load(String patient) => _send('GET', patient);

  /// Saves the doctor's draft (the gate keeps one per doctor and patient).
  Future<SwastuPlanView> saveDraft(String patient,
          {required String text, required String validUntil, bool aiDraft = false, List<String> sources = const []}) =>
      _send('POST', patient,
          data: {'text': text, 'valid_until': validUntil, 'ai_draft': aiDraft, 'sources': sources.take(12).toList()});

  /// Approves exactly the draft with [fingerprint] (the text the doctor saw).
  Future<SwastuPlanView> approve(String patient, String fingerprint) =>
      _send('POST', patient, action: 'approve', data: {'confirm': 'approve', 'fingerprint': fingerprint});

  /// Discards the draft; the gate keeps no text of it.
  Future<SwastuPlanView> reject(String patient) =>
      _send('POST', patient, action: 'reject', data: {'confirm': 'reject'});

  Future<SwastuPlanView> resend(String patient) =>
      _send('POST', patient, action: 'resend', data: {'confirm': 'resend'});
}
