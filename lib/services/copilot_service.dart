import 'package:doctro/constant/screen_strings.dart';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/services/swastu_plan_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// The doctor co-pilot at the gate: a pre-visit brief, a drafted visit note
/// and the follow-up queue. The gate answers only a verified doctor, and only
/// about a patient who has a visit with them (last 180 days or coming up).
/// The AI drafts; the doctor decides. Nothing here sends anything to a
/// patient.

/// The patient as the gate knows them: the phone on the visit (last 10
/// digits), else the Doctro user id. Null when neither is usable.
String? copilotPatientRef({String? phone, int? userId}) {
  final digits = (phone ?? '').replaceAll(RegExp(r'\D'), '');
  if (digits.length >= 10) return digits.substring(digits.length - 10);
  if (userId != null && userId > 0) return '$userId';
  return null;
}

/// One pair the patient's medicine safety check flagged (from the curated,
/// doctor-reviewed rules in the patient app; never from a model).
class MedicineFlag {
  final String a;
  final String b;

  /// duplicate | interaction
  final String kind;

  /// high | moderate
  final String severity;
  final String reason;
  final String day;
  final bool reviewed;

  const MedicineFlag(this.a, this.b,
      {this.kind = 'interaction', this.severity = 'moderate', this.reason = '', this.day = '', this.reviewed = false});

  bool get high => severity == 'high';
}

/// The patient's other medicines (not prescribed by AyurEze) and the pairs
/// their app flagged, with whether a doctor has reviewed them.
class PatientMedicines {
  final List<String> other;
  final List<MedicineFlag> flags;
  final int pending;

  const PatientMedicines({this.other = const [], this.flags = const [], this.pending = 0});

  bool get isEmpty => other.isEmpty && flags.isEmpty;

  static PatientMedicines fromJson(Object? data) {
    final map = data is Map ? data : const {};
    final other = map['other'];
    final flags = map['flags'];
    return PatientMedicines(
      other: [
        for (final o in (other is List ? other : const []))
          if (o is String && o.trim().isNotEmpty) o.trim()
      ],
      flags: [
        for (final f in (flags is List ? flags : const []))
          if (f is Map && f['a'] is String && f['b'] is String)
            MedicineFlag('${f['a']}', '${f['b']}',
                kind: '${f['kind'] ?? 'interaction'}',
                severity: f['severity'] == 'high' ? 'high' : 'moderate',
                reason: '${f['reason'] ?? ''}',
                day: '${f['day'] ?? ''}',
                reviewed: f['reviewed'] == true)
      ],
      pending: map['pending'] is num ? (map['pending'] as num).toInt() : 0,
    );
  }
}

/// One note the patient wrote for their doctor before a visit ("Tell my
/// doctor" in the patient app), as written; the gate has taken out phone
/// numbers, emails and links.
class VisitNote {
  final String text;
  final String day;
  final String? appointmentId;
  final bool seen;

  const VisitNote(this.text, {this.day = '', this.appointmentId, this.seen = false});

  static List<VisitNote> listFrom(Object? data) => [
        for (final n in (data is List ? data : const []))
          if (n is Map && n['text'] is String && (n['text'] as String).trim().isNotEmpty)
            VisitNote((n['text'] as String).trim(),
                day: '${n['day'] ?? ''}',
                appointmentId: n['appointment_id'] == null ? null : '${n['appointment_id']}',
                seen: n['seen'] == true)
      ];
}

/// One answer of the patient's Swastu intake, as they gave it.
class IntakeAnswerRow {
  final String question;
  final String answer;
  final bool skipped;
  const IntakeAnswerRow(this.question, this.answer, {this.skipped = false});
}

/// Phase C1: the patient's Swastu intake attached to this doctor's booking
/// (the gate sends it only to that booking's doctor, with the intake and
/// co-pilot flags on). [reported] is the patient's own words, shown as they
/// are; [swastuNotes] are Swastu's AI-prepared notes, kept apart and to be
/// checked with the patient.
class PatientIntake {
  final String day;
  final String? appointmentId;
  final List<IntakeAnswerRow> reported;
  final List<String> swastuNotes;

  const PatientIntake(
      {this.day = '', this.appointmentId, this.reported = const [], this.swastuNotes = const []});

  static final RegExp _control = RegExp(r'[\u0000-\u001f\u007f-\u009f]');

  static String _plain(Object? v, int max) {
    final s = (v is String ? v : '').replaceAll(_control, ' ').trim();
    return s.length > max ? s.substring(0, max) : s;
  }

  /// The gate's `intake`, or null when there is none (or it is broken).
  static PatientIntake? fromJson(Object? data) {
    if (data is! Map || data['patient_reported'] is! List) return null;
    final rows = <IntakeAnswerRow>[
      for (final a in data['patient_reported'] as List)
        if (a is Map && _plain(a['question'], 300).isNotEmpty)
          IntakeAnswerRow(_plain(a['question'], 300), _plain(a['answer'], 300),
              skipped: a['skipped'] == true || _plain(a['answer'], 300).isEmpty)
    ];
    if (rows.isEmpty) return null;
    final notes = data['swastu_notes'];
    return PatientIntake(
      day: _plain(data['day'], 20),
      appointmentId: data['appointment_id'] == null ? null : '${data['appointment_id']}',
      reported: rows,
      swastuNotes: [
        for (final n in (notes is List ? notes : const []))
          if (_plain(n, 240).isNotEmpty) _plain(n, 240)
      ].take(8).toList(),
    );
  }
}

/// The pre-visit brief: 5-8 plain, factual bullets.
class CopilotBrief {
  final List<String> bullets;

  /// "model" (condensed by Swastu) or "rules" (the facts as gathered).
  final String source;
  final String? since;
  final List<String> flagged;
  final bool cached;

  /// Other medicines and flagged pairs (always fresh from the gate).
  final PatientMedicines medicines;

  /// The patient's notes for this visit, newest first (always fresh).
  final List<VisitNote> visitNotes;

  /// The newest clinician-confirmed Ayurveda findings (labelled; null when
  /// none).
  final AyurvedaBrief? ayurveda;

  /// Phase J: what the patient told Swastu since the last visit, only with
  /// their memory consent (null when the gate didn't send it).
  final SwastuMemory? swastuMemory;

  /// Phase C1: the patient's intake for this booking (null when none).
  final PatientIntake? intake;

  const CopilotBrief(this.bullets,
      {this.source = 'rules',
      this.since,
      this.flagged = const [],
      this.cached = false,
      this.medicines = const PatientMedicines(),
      this.visitNotes = const [],
      this.ayurveda,
      this.swastuMemory,
      this.intake});

  bool get isEmpty => bullets.isEmpty;

  static CopilotBrief fromJson(Object? data) {
    final map = data is Map ? data : const {};
    final bullets = map['bullets'];
    final flagged = map['flagged'];
    return CopilotBrief(
      [
        for (final b in (bullets is List ? bullets : const []))
          if (b is String && b.trim().isNotEmpty) b.trim()
      ].take(8).toList(),
      source: '${map['source'] ?? 'rules'}',
      since: map['since'] is String ? map['since'] as String : null,
      flagged: [for (final f in (flagged is List ? flagged : const [])) '$f'],
      cached: map['cached'] == true,
      medicines: PatientMedicines.fromJson(map['medicines']),
      visitNotes: VisitNote.listFrom(map['visit_notes']),
      ayurveda: AyurvedaBrief.fromJson(map['ayurveda']),
      swastuMemory: SwastuMemory.fromJson(map['swastu_memory']),
      intake: PatientIntake.fromJson(map['intake']),
    );
  }
}

/// The patient's 90-day lifestyle programme from Swastu: name, week, the
/// weekly Swastu Score and the key measures at the start against the latest.
class ProgrammeMeasureRow {
  final String label;
  final String unit;
  final String? baseline;
  final String? latest;

  /// better | worse | same | "" (not both known).
  final String trend;

  const ProgrammeMeasureRow(this.label, this.unit, this.baseline, this.latest, this.trend);
}

class PatientProgramme {
  final String name;

  /// active | maintain | done
  final String status;
  final int week;
  final int weeksTotal;
  final int day;
  final String? started;

  /// (week, score), oldest first.
  final List<(int, int)> scores;
  final List<ProgrammeMeasureRow> measures;

  /// Review days (30, 60, 90) already due.
  final List<int> reviewsDue;

  const PatientProgramme({
    required this.name,
    this.status = 'active',
    this.week = 1,
    this.weeksTotal = 13,
    this.day = 1,
    this.started,
    this.scores = const [],
    this.measures = const [],
    this.reviewsDue = const [],
  });

  int? get latestScore => scores.isEmpty ? null : scores.last.$2;
  int? get firstScore => scores.isEmpty ? null : scores.first.$2;

  /// "Week 5 of 13", "Finished, maintain mode", "Finished".
  String get progress =>
      ScreenStrings.programmeProgress(status, week, weeksTotal);

  /// Null when the patient has no programme.
  static PatientProgramme? fromJson(Object? data) {
    final map = data is Map ? data['programme'] : null;
    if (map is! Map || map['name'] is! String) return null;
    int n(Object? v, int d) => v is int ? v : d;
    final scores = <(int, int)>[];
    for (final s in (map['scores'] is List ? map['scores'] as List : const [])) {
      if (s is Map && s['week'] is int && s['score'] is int) scores.add((s['week'] as int, s['score'] as int));
    }
    final measures = <ProgrammeMeasureRow>[];
    for (final m in (map['measures'] is List ? map['measures'] as List : const [])) {
      if (m is! Map || m['label'] is! String) continue;
      measures.add(ProgrammeMeasureRow('${m['label']}', '${m['unit'] ?? ''}',
          m['baseline'] == null ? null : '${m['baseline']}', m['latest'] == null ? null : '${m['latest']}',
          '${m['trend'] ?? ''}'));
    }
    return PatientProgramme(
      name: map['name'] as String,
      status: '${map['status'] ?? 'active'}',
      week: n(map['week'], 1),
      weeksTotal: n(map['weeks_total'], 13),
      day: n(map['day'], 1),
      started: map['started'] is String ? map['started'] as String : null,
      scores: scores,
      measures: measures,
      reviewsDue: [
        for (final r in (map['reviews'] is List ? map['reviews'] as List : const []))
          if (r is Map && r['due'] == true && r['day'] is int) r['day'] as int
      ],
    );
  }
}

/// One prescription item Swastu drafted from the doctor's words.
class DraftMedicine {
  /// The name as the doctor said it.
  final String spoken;

  /// The formulary item it matched, or null (not in the formulary, or two
  /// items equally close: the doctor picks).
  String? formularyName;
  final double confidence;
  final List<String> candidates;
  String dose;
  String timing;

  /// once_daily | twice_daily | thrice_daily | "".
  String frequency;

  /// before | after | with | "".
  String food;
  int? durationDays;
  final List<String> flags;

  /// The doctor's choice to carry it into the prescription.
  bool include;

  DraftMedicine({
    required this.spoken,
    this.formularyName,
    this.confidence = 0,
    this.candidates = const [],
    this.dose = '',
    this.timing = '',
    this.frequency = '',
    this.food = '',
    this.durationDays,
    this.flags = const [],
    bool? include,
  }) : include = include ?? (formularyName != null);

  bool get inFormulary => formularyName != null;

  static DraftMedicine? fromJson(Object? data) {
    if (data is! Map) return null;
    final spoken = '${data['spoken'] ?? data['name'] ?? ''}'.trim();
    if (spoken.isEmpty) return null;
    final formulary = data['formulary_name'];
    final candidates = data['candidates'];
    final flags = data['flags'];
    final days = data['duration_days'];
    return DraftMedicine(
      spoken: spoken,
      formularyName: formulary is String && formulary.isNotEmpty ? formulary : null,
      confidence: (data['confidence'] is num) ? (data['confidence'] as num).toDouble() : 0,
      candidates: [
        for (final c in (candidates is List ? candidates : const []))
          if (c is Map && c['name'] is String) c['name'] as String
      ],
      dose: '${data['dose'] ?? ''}',
      timing: '${data['timing'] ?? ''}',
      frequency: '${data['frequency'] ?? ''}',
      food: '${data['food'] ?? ''}',
      durationDays: days is num ? days.toInt() : null,
      flags: [for (final f in (flags is List ? flags : const [])) '$f'],
    );
  }

  /// What the doctor should check, in plain words.
  List<String> get warnings => [
        if (!inFormulary && candidates.isEmpty) 'Not in formulary',
        if (!inFormulary && candidates.isNotEmpty) 'Pick the formulary item',
        if (flags.contains('dose_not_heard')) 'Dose not heard: please fill in',
        if (flags.contains('duration_not_heard')) 'Duration not heard',
        if (flags.contains('timing_not_heard')) 'Timing not heard',
        if (flags.contains('details_not_extracted')) 'Found by name only: add details',
      ];
}

/// The drafted visit note: SOAP, prescription items and the transcript.
class NoteDraft {
  final bool structured;
  final Map<String, String> soap;
  final List<DraftMedicine> medicines;

  /// Names the model offered that the doctor never said: left out.
  final int dropped;
  final String transcript;
  final String note;

  const NoteDraft({
    required this.structured,
    required this.soap,
    required this.medicines,
    this.dropped = 0,
    this.transcript = '',
    this.note = '',
  });

  static const soapKeys = ['subjective', 'objective', 'assessment', 'plan'];

  static NoteDraft fromJson(Object? data, {String transcript = ''}) {
    final map = data is Map ? data : const {};
    final soap = map['soap'] is Map ? map['soap'] as Map : const {};
    final meds = map['medicines'];
    return NoteDraft(
      structured: map['structured'] == true,
      soap: {for (final k in soapKeys) k: '${soap[k] ?? ''}'.trim()},
      medicines: [
        for (final m in (meds is List ? meds : const []))
          if (DraftMedicine.fromJson(m) != null) DraftMedicine.fromJson(m)!
      ],
      dropped: map['dropped'] is num ? (map['dropped'] as num).toInt() : 0,
      transcript: '${map['transcript'] ?? transcript}',
      note: '${map['note'] ?? ''}',
    );
  }

  /// The diagnosis line for the prescription: the doctor's own assessment.
  String get diagnosis => soap['assessment'] ?? '';
}

/// A patient on the follow-up queue, with why.
class FollowupPatient {
  final String patient;
  final int? appointmentId;
  final String name;
  final String phone;
  final String? lastVisit;
  final String? nextVisit;
  final List<String> reasons;
  final List<String> reasonKinds;

  const FollowupPatient({
    required this.patient,
    required this.name,
    this.appointmentId,
    this.phone = '',
    this.lastVisit,
    this.nextVisit,
    this.reasons = const [],
    this.reasonKinds = const [],
  });

  bool get urgent => reasonKinds.contains('emergency');

  static List<FollowupPatient> listFrom(Object? data) {
    final rows = data is Map ? data['patients'] : null;
    return [
      for (final r in (rows is List ? rows : const []))
        if (r is Map && r['name'] != null)
          FollowupPatient(
            patient: '${r['patient'] ?? ''}',
            appointmentId: r['appointment_id'] is num ? (r['appointment_id'] as num).toInt() : null,
            name: '${r['name']}',
            phone: '${r['phone'] ?? ''}',
            lastVisit: r['last_visit'] is String ? r['last_visit'] as String : null,
            nextVisit: r['next_visit'] is String ? r['next_visit'] as String : null,
            reasons: [
              for (final x in (r['reasons'] is List ? r['reasons'] as List : const []))
                if (x is Map && x['label'] != null) '${x['label']}'
            ],
            reasonKinds: [
              for (final x in (r['reasons'] is List ? r['reasons'] as List : const []))
                if (x is Map && x['kind'] != null) '${x['kind']}'
            ],
          )
    ];
  }
}

/// The name a formulary item goes by (Astra's medicine list or Shopify).
String formularyItemName(Object? item) {
  if (item is! Map) return '';
  return '${item['medicine_name'] ?? item['title'] ?? item['name'] ?? ''}'.trim();
}

/// Prescription rows (the PrescriptionScreen's own shape) for the items the
/// doctor kept: only formulary items, with the variant from the formulary.
/// Unknown names are never carried over.
List<Map<String, dynamic>> prescriptionItemsFromDraft(List<DraftMedicine> medicines, List<dynamic> formulary) {
  final byName = <String, Map>{};
  for (final item in formulary) {
    final name = formularyItemName(item);
    if (name.isNotEmpty && item is Map) byName.putIfAbsent(name.toLowerCase(), () => item);
  }
  final out = <Map<String, dynamic>>[];
  for (final m in medicines) {
    final name = m.formularyName;
    if (!m.include || name == null) continue;
    final item = byName[name.toLowerCase()];
    if (item == null) continue;
    final variants = item['variants'] is List ? item['variants'] as List : const [];
    final first = variants.isNotEmpty && variants.first is Map ? variants.first as Map : null;
    // What the doctor didn't say stays empty: the prescription screen asks
    // for it before anything can be sent.
    out.add({
      'medicine_name': name,
      'shopify_variant_id': item['shopify_variant_id'] ?? item['variant_id'] ?? item['id'] ?? first?['id'],
      'price': item['price'] ?? first?['price'],
      'dosage': m.dose.trim(),
      'frequency': m.frequency,
      'timing': switch (m.food) {
        'before' => 'Before Food',
        'after' => 'After Food',
        'with' => 'With Food',
        _ => '',
      },
      'duration_days': (m.durationDays ?? 0) > 0 ? m.durationDays : null,
      'quantity': 1,
      'instructions': m.timing.trim(),
      'from_dictation': true,
    });
  }
  return out;
}

/// A slow network shouldn't leave a card spinning forever.
BaseOptions copilotOptions({Duration receive = const Duration(seconds: 70)}) => BaseOptions(
      baseUrl: Apis.astraBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: receive,
    );

class CopilotService {
  final Dio _dio;
  final Future<String?> Function() _token;

  CopilotService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions()),
        _token = token ?? doctorToken;

  /// The doctor's sign-in for the gate: the AyurEze doctor login (the gate
  /// checks it with the AyurEze server), else the Firebase sign-in.
  static Future<String?> doctorToken() async {
    final app = SharedPreferenceHelper.getString(Preferences.auth_token);
    if (app.isNotEmpty && app != 'N_A') return app;
    try {
      return await FirebaseAuth.instance.currentUser?.getIdToken();
    } catch (_) {
      return null;
    }
  }

  Future<Options> _auth() async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const CopilotException('Please sign in again.');
    }
    return Options(headers: {'Authorization': 'Bearer $token'});
  }

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on DioException catch (e) {
      final detail = e.response?.data is Map ? (e.response!.data as Map)['detail'] : null;
      throw CopilotException(detail is String && detail.isNotEmpty
          ? detail
          : (e.response == null
              ? "Couldn't reach Swastu. Check the connection and retry."
              : 'Something went wrong. Try again.'));
    }
  }

  Future<CopilotBrief> brief(String patient, {bool refresh = false}) => _call(() async {
        final r = await _dio.get('api/v1/doctor/patients/$patient/brief',
            queryParameters: refresh ? {'refresh': '1'} : null, options: await _auth());
        return CopilotBrief.fromJson(r.data);
      });

  Future<NoteDraft> draftNote(String patient, String transcript, List<String> formulary, {String language = 'en'}) =>
      _call(() async {
        final r = await _dio.post('api/v1/doctor/patients/$patient/note',
            data: {'transcript': transcript, 'formulary': formulary.take(3000).toList(), 'language': language},
            options: await _auth());
        return NoteDraft.fromJson(r.data, transcript: transcript);
      });

  /// The doctor has looked at the medicine pairs the patient's app flagged:
  /// the patient's app then says "Your doctor reviewed this".
  Future<PatientMedicines> markMedicinesReviewed(String patient) => _call(() async {
        final r = await _dio.post('api/v1/doctor/patients/$patient/medicines/reviewed', options: await _auth());
        final data = r.data;
        return PatientMedicines.fromJson(data is Map ? data['medicines'] : null);
      });

  /// The doctor has read the patient's notes for the visit: they show as
  /// seen (to the patient too). Returns the notes as they are now.
  Future<List<VisitNote>> markVisitNotesSeen(String patient) => _call(() async {
        final r = await _dio.post('api/v1/doctor/patients/$patient/visit-notes/seen', options: await _auth());
        final data = r.data;
        return VisitNote.listFrom(data is Map ? data['visit_notes'] : null);
      });

  /// The patient's 90-day programme (null when they have none).
  Future<PatientProgramme?> programme(String patient) => _call(() async {
        final r = await _dio.get('api/v1/doctor/patients/$patient/programme', options: await _auth());
        return PatientProgramme.fromJson(r.data);
      });

  Future<List<FollowupPatient>> followups() => _call(() async {
        final r = await _dio.get('api/v1/doctor/followups', options: await _auth());
        return FollowupPatient.listFrom(r.data);
      });

  /// Astra's speech-to-text (the same path the patient app's chat uses):
  /// the words only, for the doctor to read and correct.
  Future<String> transcribe(File audio, {String languageCode = 'en-IN', String userId = 'doctor'}) => _call(() async {
        final form = FormData.fromMap({
          'audio': await MultipartFile.fromFile(audio.path, filename: 'notes.wav'),
          'user_id': userId,
          'language_code': languageCode,
        });
        final r = await _dio.post('api/v1/astra-fill/transcribe-chat',
            data: form, options: (await _auth()).copyWith(receiveTimeout: const Duration(seconds: 120)));
        final data = r.data;
        final text = data is Map ? (data['raw_transcript'] ?? data['transcript'] ?? data['text']) : null;
        return '${text ?? ''}'.trim();
      });
}

class CopilotException implements Exception {
  final String message;
  const CopilotException(this.message);

  @override
  String toString() => message;
}
