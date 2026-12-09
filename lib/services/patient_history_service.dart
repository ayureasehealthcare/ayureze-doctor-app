import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/services/copilot_service.dart';

/// The doctor's read-only view of a patient's history through the gate:
/// past prescriptions (GET api/v1/api/prescriptions/patient/{id}, one by
/// GET api/v1/api/prescriptions/{id}), documents (GET
/// api/v1/documents/patient/{id}, the file by documents/download/{id}) and
/// Astra intake forms (GET api/v1/astra-fill/patient/{id}/records).
///
/// The engine spec gives no response schemas for these, so each answer is
/// read defensively (the same fields the patient app reads). The gate may
/// answer a doctor only for patients they had a visit with: a 403 or 404 is
/// a [HistoryProblem.noAccess] / [HistoryProblem.notFound], never an error
/// screen.

String _s(Object? v) => v == null ? '' : '$v'.trim();

String? _text(Object? v) {
  final s = _s(v);
  return s.isEmpty || s == 'null' ? null : s;
}

List<dynamic> _listIn(Object? data, List<String> keys) {
  if (data is List) return data;
  if (data is Map) {
    for (final k in keys) {
      if (data[k] is List) return data[k] as List;
    }
  }
  return const [];
}

enum HistoryProblem { noAccess, notFound, network, failed }

class HistoryException implements Exception {
  final HistoryProblem problem;
  final String? detail;
  const HistoryException(this.problem, [this.detail]);
  @override
  String toString() => detail ?? problem.name;
}

/// How a prescription may be shown to the doctor. Only [confirmed] is
/// shown as final; everything else carries a clear label.
enum RxState { confirmed, draft, ended, unconfirmed }

const _draftStatuses = {'draft', 'pending_draft'};
const _endedStatuses = {
  'rejected',
  'deleted',
  'cancelled',
  'canceled',
  'withdrawn'
};
const _finalStatuses = {
  'confirmed',
  'approved',
  'active',
  'completed',
  'sent',
  'processed',
  'dispensed'
};

/// The gate marks a prescription the doctor confirmed `confirmed: true` (and
/// one made in Smart Prescribe but never confirmed is a draft); otherwise
/// the engine's status decides. Unknown or empty statuses are not final.
RxState rxStateOf(Map json) {
  final status = _s(json['status']).toLowerCase();
  if (_endedStatuses.contains(status)) return RxState.ended;
  if (json['confirmed'] == false || _draftStatuses.contains(status)) {
    return RxState.draft;
  }
  if (json['confirmed'] == true || _finalStatuses.contains(status)) {
    return RxState.confirmed;
  }
  return RxState.unconfirmed;
}

class HistoryMedicine {
  final String name;
  final String dose;
  final String schedule;
  final String timing;
  final String duration;
  final String anupana;
  final String instructions;
  const HistoryMedicine(this.name,
      {this.dose = '',
      this.schedule = '',
      this.timing = '',
      this.duration = '',
      this.anupana = '',
      this.instructions = ''});

  static HistoryMedicine? fromJson(Object? j) {
    if (j is! Map) return null;
    final name = _s(j['medicine_name'] ?? j['medicine'] ?? j['name']);
    if (name.isEmpty) return null;
    final days = _s(j['duration_days']);
    return HistoryMedicine(name,
        dose: _s(j['dose'] ?? j['dosage']),
        schedule: _s(j['schedule'] ?? j['frequency']).replaceAll('_', ' '),
        timing: _s(j['timing']),
        duration: _s(j['duration']).isNotEmpty
            ? _s(j['duration'])
            : (days.isEmpty ? '' : '$days days'),
        anupana: _s(j['anupana']),
        instructions: _s(j['instructions']));
  }

  /// "1 tsp · twice daily · after food · 15 days" (the parts there are).
  String get line => [dose, schedule, timing, duration, anupana]
      .where((s) => s.isNotEmpty)
      .join(' · ');
}

class HistoryPrescription {
  final String id;
  final String status;
  final RxState state;
  final String? diagnosis;
  final String? doctorName;
  final String? createdAt;
  final String? followUp;
  final String? advice;
  final String? notes;
  final List<HistoryMedicine> medicines;

  const HistoryPrescription({
    required this.id,
    this.status = '',
    required this.state,
    this.diagnosis,
    this.doctorName,
    this.createdAt,
    this.followUp,
    this.advice,
    this.notes,
    this.medicines = const [],
  });

  static HistoryPrescription? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = _s(j['prescription_id'] ?? j['id']);
    if (id.isEmpty) return null;
    final advice = [
      _text(j['lifestyle_advice']),
      _text(j['dietary_recommendations']),
    ].whereType<String>().join('\n\n');
    return HistoryPrescription(
      id: id,
      status: _s(j['status']),
      state: rxStateOf(j),
      diagnosis: _text(j['diagnosis']),
      doctorName: _text(j['doctor_name']),
      createdAt: _text(j['created_at'] ?? j['approved_at']),
      followUp: _text(j['follow_up_date']),
      advice: advice.isEmpty ? null : advice,
      notes: _text(j['notes']),
      medicines: [
        for (final m in _listIn(j['medicines'] ?? j['items'], const []))
          if (HistoryMedicine.fromJson(m) case final HistoryMedicine x) x
      ],
    );
  }
}

class HistoryDocument {
  final String id;
  final String title;
  final String? docType;
  final String? createdAt;
  const HistoryDocument(
      {required this.id, required this.title, this.docType, this.createdAt});

  static HistoryDocument? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = _s(j['document_id'] ?? j['id']);
    if (id.isEmpty) return null;
    return HistoryDocument(
      id: id,
      title: _text(j['description']) ??
          _text(j['title']) ??
          _text(j['file_name']) ??
          _text(j['doc_type']) ??
          'Document',
      docType: _text(j['doc_type']),
      createdAt: _text(j['created_at'] ?? j['uploaded_at'] ?? j['at']),
    );
  }
}

class HistoryIntake {
  final String id;
  final String status;
  final String? createdAt;

  /// What the patient said (their own words) and the complaint Astra found.
  final String said;
  final String? complaint;

  const HistoryIntake(
      {required this.id,
      this.status = '',
      this.createdAt,
      this.said = '',
      this.complaint});

  bool get confirmed => status == 'confirmed' || status == 'completed';

  static HistoryIntake? fromJson(Object? j) {
    if (j is! Map) return null;
    final data = j['data'] is Map ? j['data'] as Map : const {};
    final structured = j['extracted_data'] is Map
        ? j['extracted_data'] as Map
        : (data['structured_data'] is Map ? data['structured_data'] as Map : j);
    final complaint =
        _s(structured['primary_complaint'] ?? structured['chief_complaint']);
    final said = _s(data['raw_transcript'] ??
        data['normalized_text'] ??
        j['raw_transcript'] ??
        j['transcript']);
    if (said.isEmpty && complaint.isEmpty) return null;
    return HistoryIntake(
      id: _s(j['id']),
      status: _s(j['status']).toLowerCase(),
      createdAt: _text(j['created_at'] ?? j['timestamp']),
      said: said,
      complaint:
          complaint.isEmpty || complaint == 'Not specified' ? null : complaint,
    );
  }
}

/// A document's file: the bytes and what they are, or a link Astra gave.
class HistoryFile {
  final Uint8List bytes;
  final String kind; // pdf | image | link | other
  final String? link;
  const HistoryFile(this.bytes, this.kind, {this.link});
}

/// What the bytes are: a PDF, an image, a JSON answer with a link, or other.
HistoryFile historyFileFrom(Uint8List bytes, String? contentType) {
  bool starts(List<int> sig) =>
      bytes.length >= sig.length &&
      List.generate(sig.length, (i) => bytes[i] == sig[i]).every((x) => x);
  if (starts(const [0x25, 0x50, 0x44, 0x46, 0x2D])) {
    return HistoryFile(bytes, 'pdf');
  }
  if (starts(const [0xFF, 0xD8, 0xFF]) ||
      starts(const [0x89, 0x50, 0x4E, 0x47]) ||
      starts(const [0x47, 0x49, 0x46, 0x38]) ||
      (starts(const [0x52, 0x49, 0x46, 0x46]) &&
          bytes.length > 12 &&
          String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP')) {
    return HistoryFile(bytes, 'image');
  }
  if ((contentType ?? '').contains('json')) {
    final m = RegExp(
            r'"(?:url|download_url|presigned_url|file_url)"\s*:\s*"(https://[^"]+)"')
        .firstMatch(String.fromCharCodes(bytes));
    if (m != null) {
      return HistoryFile(bytes, 'link', link: m[1]!.replaceAll(r'\/', '/'));
    }
  }
  return HistoryFile(bytes, 'other');
}

DateTime _when(String? s) => DateTime.tryParse(s ?? '') ?? DateTime(0);

class PatientHistoryService {
  final Dio _dio;
  final Future<String?> Function() _token;

  PatientHistoryService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions(receive: const Duration(seconds: 40))),
        _token = token ?? CopilotService.doctorToken;

  Future<Options> _auth({ResponseType? type}) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const HistoryException(
          HistoryProblem.failed, 'Please sign in again.');
    }
    return Options(
        responseType: type, headers: {'Authorization': 'Bearer $token'});
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 403) throw const HistoryException(HistoryProblem.noAccess);
      if (code == 401) {
        throw const HistoryException(
            HistoryProblem.failed, 'Please sign in again.');
      }
      if (code == 404) throw const HistoryException(HistoryProblem.notFound);
      throw HistoryException(
          e.response == null ? HistoryProblem.network : HistoryProblem.failed);
    }
  }

  static String _id(String id) => Uri.encodeComponent(id.trim());

  /// Newest first; every status, each labelled (see [rxStateOf]).
  Future<List<HistoryPrescription>> prescriptions(String patientId) =>
      _call(() async {
        final r = await _dio.get(
            'api/v1/api/prescriptions/patient/${_id(patientId)}',
            queryParameters: {'limit': 50},
            options: await _auth());
        return [
          for (final j in _listIn(
              r.data, const ['prescriptions', 'data', 'items', 'results']))
            if (HistoryPrescription.fromJson(j)
                case final HistoryPrescription x)
              x
        ]..sort((a, b) => _when(b.createdAt).compareTo(_when(a.createdAt)));
      });

  Future<HistoryPrescription> prescription(String id) => _call(() async {
        final r = await _dio.get('api/v1/api/prescriptions/${_id(id)}',
            options: await _auth());
        var data = r.data;
        if (data is Map && data['prescription'] is Map) {
          data = data['prescription'];
        }
        if (data is Map && data['data'] is Map) data = data['data'];
        final rx = HistoryPrescription.fromJson(data);
        if (rx == null) throw const HistoryException(HistoryProblem.notFound);
        return rx;
      });

  Future<List<HistoryDocument>> documents(String patientId) => _call(() async {
        final r = await _dio.get('api/v1/documents/patient/${_id(patientId)}',
            options: await _auth());
        return [
          for (final j in _listIn(r.data, const ['documents', 'data', 'items']))
            if (HistoryDocument.fromJson(j) case final HistoryDocument x) x
        ]..sort((a, b) => _when(b.createdAt).compareTo(_when(a.createdAt)));
      });

  /// [patientId] is the patient whose documents list was opened: the gate
  /// only lets a doctor open a document that is in that patient's list.
  Future<HistoryFile> download(String documentId, String patientId) =>
      _call(() async {
        final r = await _dio.get<List<int>>(
            'api/v1/documents/download/${_id(documentId)}',
            queryParameters: {'patient_id': patientId.trim()},
            options: await _auth(type: ResponseType.bytes));
        return historyFileFrom(Uint8List.fromList(r.data ?? const <int>[]),
            r.headers.value(Headers.contentTypeHeader));
      });

  Future<List<HistoryIntake>> intakes(String patientId) => _call(() async {
        final r = await _dio.get(
            'api/v1/astra-fill/patient/${_id(patientId)}/records',
            options: await _auth());
        return [
          for (final j
              in _listIn(r.data, const ['records', 'history', 'data', 'items']))
            if (HistoryIntake.fromJson(j) case final HistoryIntake x) x
        ]..sort((a, b) => _when(b.createdAt).compareTo(_when(a.createdAt)));
      });
}
