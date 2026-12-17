import 'package:dio/dio.dart';
import 'package:doctro/services/copilot_service.dart';

/// Doctor-approved care plans at the gate (spec §25). The gate keeps the
/// plans and answers only a verified doctor with a visit with the patient
/// (the same check as the brief). A plan starts as this doctor's draft
/// (from the prescription and, when there is one, Swastu's drafted visit
/// note, labelled as an AI draft); the doctor approves exactly the content
/// they reviewed (the draft's fingerprint) with an explicit confirmation;
/// approving makes a new version and supersedes the one before. The patient
/// sees only the current approved plan. Swastu never changes it.

String _s(Object? v) => v is String ? v.trim() : (v == null ? '' : '$v'.trim());

List<String> _lines(Object? v) => [
      for (final x in (v is List ? v : const []))
        if (x is String && x.trim().isNotEmpty) x.trim()
    ];

/// One medicine line of a plan.
class PlanMedicine {
  final String name;
  final String dose;
  final String frequency;
  final String timing;
  final String anupana;
  final int? durationDays;
  final String notes;

  const PlanMedicine(this.name,
      {this.dose = '',
      this.frequency = '',
      this.timing = '',
      this.anupana = '',
      this.durationDays,
      this.notes = ''});

  static PlanMedicine? fromJson(Object? j) {
    if (j is! Map || _s(j['name']).isEmpty) return null;
    final d = j['duration_days'];
    return PlanMedicine(_s(j['name']),
        dose: _s(j['dose']),
        frequency: _s(j['frequency']),
        timing: _s(j['timing']),
        anupana: _s(j['anupana']),
        durationDays: d is int && d > 0 ? d : null,
        notes: _s(j['notes']));
  }

  Map<String, dynamic> toJson() => {
        'name': name.trim(),
        'dose': dose.trim(),
        'frequency': frequency.trim(),
        'timing': timing.trim(),
        'anupana': anupana.trim(),
        'duration_days': durationDays,
        'notes': notes.trim(),
      };
}

/// What to log and how often.
class PlanMonitor {
  final String what;
  final String howOften;
  final String? kind;
  const PlanMonitor(this.what, this.howOften, {this.kind});

  Map<String, dynamic> toJson() =>
      {'what': what, 'how_often': howOften, if (kind != null) 'kind': kind};
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// The content of a plan, as the doctor edits it.
class CarePlanContent {
  final String instructions;
  final List<PlanMedicine> medicines;
  final List<String> pathya;
  final List<String> apathya;
  final List<String> activity;
  final List<String> warningSigns;
  final List<PlanMonitor> monitoring;
  final DateTime effectiveFrom;
  final DateTime effectiveTo;
  final DateTime? followUp;

  const CarePlanContent({
    this.instructions = '',
    this.medicines = const [],
    this.pathya = const [],
    this.apathya = const [],
    this.activity = const [],
    this.warningSigns = const [],
    this.monitoring = const [],
    required this.effectiveFrom,
    required this.effectiveTo,
    this.followUp,
  });

  bool get isEmpty =>
      instructions.trim().isEmpty &&
      medicines.isEmpty &&
      pathya.isEmpty &&
      apathya.isEmpty &&
      activity.isEmpty &&
      warningSigns.isEmpty &&
      monitoring.isEmpty;

  /// What the doctor must fix before saving, or null.
  String? problem() {
    if (isEmpty) return 'The plan is empty.';
    if (medicines.any((m) => m.name.trim().isEmpty)) {
      return 'Each medicine needs a name.';
    }
    final names = medicines.map((m) => m.name.trim().toLowerCase()).toList();
    if (names.toSet().length != names.length) {
      return 'A medicine is in the plan twice.';
    }
    if (effectiveTo.isBefore(effectiveFrom)) {
      return 'The last day is before the first day.';
    }
    if (effectiveTo.difference(effectiveFrom).inDays > 365) {
      return 'A plan runs at most 365 days.';
    }
    if (followUp != null && followUp!.isBefore(effectiveFrom)) {
      return 'The follow-up date must be on or after the first day.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'instructions': instructions.trim(),
        'medicines': [for (final m in medicines) m.toJson()],
        'pathya': pathya,
        'apathya': apathya,
        'activity': activity,
        'warning_signs': warningSigns,
        'monitoring': [for (final m in monitoring) m.toJson()],
        'effective_from': _day(effectiveFrom),
        'effective_to': _day(effectiveTo),
        'follow_up': followUp == null ? null : _day(followUp!),
      };

  static CarePlanContent fromJson(Map j, {DateTime? today}) {
    final t = today ?? DateTime.now();
    DateTime? day(Object? v) => DateTime.tryParse(_s(v));
    return CarePlanContent(
      instructions: _s(j['instructions']),
      medicines: [
        for (final m
            in (j['medicines'] is List ? j['medicines'] as List : const []))
          if (PlanMedicine.fromJson(m) case final PlanMedicine x) x
      ],
      pathya: _lines(j['pathya']),
      apathya: _lines(j['apathya']),
      activity: _lines(j['activity']),
      warningSigns: _lines(j['warning_signs']),
      monitoring: [
        for (final m
            in (j['monitoring'] is List ? j['monitoring'] as List : const []))
          if (m is Map && _s(m['what']).isNotEmpty)
            PlanMonitor(_s(m['what']), _s(m['how_often']),
                kind: m['kind'] is String ? m['kind'] as String : null)
      ],
      effectiveFrom:
          day(j['effective_from']) ?? DateTime(t.year, t.month, t.day),
      effectiveTo:
          day(j['effective_to']) ?? DateTime(t.year, t.month, t.day + 30),
      followUp: day(j['follow_up']),
    );
  }
}

/// One stored plan (a draft or a version).
class StoredCarePlan {
  final int id;
  final int? version;
  final String status;
  final String doctorName;
  final String? approvedOn;
  final String fingerprint;
  final bool aiDraft;
  final String? appointmentId;
  final String? prescriptionId;
  final CarePlanContent? content;
  final String? endReason;
  final List<({String action, String detail, int at})> audit;

  const StoredCarePlan({
    required this.id,
    this.version,
    required this.status,
    this.doctorName = '',
    this.approvedOn,
    this.fingerprint = '',
    this.aiDraft = false,
    this.appointmentId,
    this.prescriptionId,
    this.content,
    this.endReason,
    this.audit = const [],
  });

  String get effectiveTo => content == null ? '' : _day(content!.effectiveTo);

  static StoredCarePlan? fromJson(Object? j) {
    if (j is! Map || j['id'] is! int) return null;
    return StoredCarePlan(
      id: j['id'] as int,
      version: j['version'] is int ? j['version'] as int : null,
      status: _s(j['status']),
      doctorName: _s(j['doctor_name']),
      approvedOn:
          j['approved_on'] is String ? j['approved_on'] as String : null,
      fingerprint: _s(j['fingerprint']),
      aiDraft: j['ai_draft'] == true,
      appointmentId:
          j['appointment_id'] == null ? null : _s(j['appointment_id']),
      prescriptionId:
          j['prescription_id'] == null ? null : _s(j['prescription_id']),
      content:
          j.containsKey('effective_to') ? CarePlanContent.fromJson(j) : null,
      endReason: j['end_reason'] is String ? j['end_reason'] as String : null,
      audit: [
        for (final a in (j['audit'] is List ? j['audit'] as List : const []))
          if (a is Map)
            (
              action: _s(a['action']),
              detail: _s(a['detail']),
              at: a['at'] is int ? a['at'] as int : 0
            )
      ],
    );
  }
}

/// A medicine the patient's app found different between the plan and a
/// prescription; open until the doctor reviews it.
/// A difference the patient's app found between the care plan and a
/// prescription. [status] comes from the gate: "open", or
/// "reviewed_unresolved" once a doctor has looked (reviewing changes
/// nothing for the patient); an older gate sends none, read as "open".
/// Resolved ones come separately ([CarePlanView.resolvedConflicts]).
class PlanConflict {
  static const open = 'open';
  static const reviewedUnresolved = 'reviewed_unresolved';
  static const resolved = 'resolved';

  final String medicine;
  final String planSays;
  final String prescriptionSays;
  final int? id;
  final String status;
  final String? reviewedAt;
  final String? reviewedBy;
  const PlanConflict(this.medicine, this.planSays, this.prescriptionSays,
      {this.id, this.status = open, this.reviewedAt, this.reviewedBy});

  bool get isOpen => status == open;
  bool get isReviewedUnresolved => status == reviewedUnresolved;

  static PlanConflict? fromJson(Object? c, {String fallback = open}) {
    if (c is! Map || _s(c['medicine']).isEmpty) return null;
    final st = _s(c['status']);
    final at = c['reviewed_at'];
    return PlanConflict(
        _s(c['medicine']), _s(c['plan_says']), _s(c['prescription_says']),
        id: c['id'] is int ? c['id'] as int : null,
        status: const {open, reviewedUnresolved, resolved}.contains(st)
            ? st
            : fallback,
        reviewedAt: at == null || _s(at).isEmpty ? null : _s(at),
        reviewedBy: _s(c['reviewed_by']).isEmpty ? null : _s(c['reviewed_by']));
  }
}

/// The gate's view for the doctor.
class CarePlanView {
  final StoredCarePlan? current;
  final StoredCarePlan? upcoming;
  final StoredCarePlan? draft;
  final List<StoredCarePlan> history;
  /// Unresolved differences: open, or reviewed but not resolved.
  final List<PlanConflict> conflicts;

  /// Recently resolved ones (a newer gate only), for the record.
  final List<PlanConflict> resolvedConflicts;

  const CarePlanView(
      {this.current,
      this.upcoming,
      this.draft,
      this.history = const [],
      this.conflicts = const [],
      this.resolvedConflicts = const []});

  List<PlanConflict> get openConflicts =>
      [for (final c in conflicts) if (c.isOpen) c];
  List<PlanConflict> get reviewedConflicts =>
      [for (final c in conflicts) if (c.isReviewedUnresolved) c];

  static CarePlanView fromJson(Object? data) {
    final j = data is Map ? data : const {};
    return CarePlanView(
      current: StoredCarePlan.fromJson(j['current']),
      upcoming: StoredCarePlan.fromJson(j['upcoming']),
      draft: StoredCarePlan.fromJson(j['draft']),
      history: [
        for (final h
            in (j['history'] is List ? j['history'] as List : const []))
          if (StoredCarePlan.fromJson(h) case final StoredCarePlan x) x
      ],
      conflicts: [
        for (final c
            in (j['conflicts'] is List ? j['conflicts'] as List : const []))
          if (PlanConflict.fromJson(c) case final PlanConflict x)
            if (!x.isOpen && !x.isReviewedUnresolved)
              // Anything else listed as unresolved: treat it as open.
              PlanConflict(x.medicine, x.planSays, x.prescriptionSays,
                  id: x.id)
            else
              x
      ],
      resolvedConflicts: [
        for (final c in (j['resolved_conflicts'] is List
            ? j['resolved_conflicts'] as List
            : const []))
          if (PlanConflict.fromJson(c, fallback: PlanConflict.resolved)
              case final PlanConflict x)
            x
      ],
    );
  }
}

/// A prefilled draft from the prescription the doctor just sent (Smart
/// Prescribe's rows: medicine_name, dosage, frequency, timing,
/// duration_days, instructions) and, when there is one, Swastu's drafted
/// visit-note plan as AI-drafted instructions. Everything else is kept
/// from [base] (the current plan), so editing makes a new version of it.
CarePlanContent carePlanPrefill({
  List<Map<String, dynamic>> prescription = const [],
  String aiNote = '',
  CarePlanContent? base,
  DateTime? today,
}) {
  final t = today ?? DateTime.now();
  final d0 = DateTime(t.year, t.month, t.day);
  final meds = <PlanMedicine>[];
  final seen = <String>{};
  for (final m in prescription) {
    final name = _s(m['medicine_name'] ?? m['name']);
    if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
    final days = int.tryParse(_s(m['duration_days']));
    meds.add(PlanMedicine(name,
        dose: _s(m['dosage'] ?? m['dose']),
        frequency: _s(m['frequency']).replaceAll('_', ' '),
        timing: _s(m['timing']),
        durationDays: days != null && days > 0 && days <= 365 ? days : null,
        notes: _s(m['instructions'])));
  }
  final longest = meds
      .map((m) => m.durationDays ?? 0)
      .fold<int>(0, (a, b) => a > b ? a : b);
  final instructions = [
    if (base != null && base.instructions.isNotEmpty) base.instructions,
    if (aiNote.trim().isNotEmpty) aiNote.trim(),
  ].join('\n\n');
  return CarePlanContent(
    instructions: instructions.length > 2000
        ? instructions.substring(0, 2000)
        : instructions,
    medicines: meds.isNotEmpty ? meds : (base?.medicines ?? const []),
    pathya: base?.pathya ?? const [],
    apathya: base?.apathya ?? const [],
    activity: base?.activity ?? const [],
    warningSigns: base?.warningSigns ?? const [],
    monitoring: base?.monitoring ?? const [],
    effectiveFrom: d0,
    effectiveTo: d0.add(Duration(days: longest > 0 ? longest - 1 : 29)),
    followUp: base?.followUp,
  );
}

class CarePlanService {
  final Dio _dio;
  final Future<String?> Function() _token;

  CarePlanService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions(receive: const Duration(seconds: 30))),
        _token = token ?? CopilotService.doctorToken;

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
      final detail =
          e.response?.data is Map ? (e.response!.data as Map)['detail'] : null;
      throw CopilotException(detail is String && detail.isNotEmpty
          ? detail
          : (e.response == null
              ? "Couldn't reach the server. Check the connection and retry."
              : 'Something went wrong. Try again.'));
    }
  }

  String _base(String patient) => 'api/v1/doctor/patients/$patient/care-plan';

  Future<CarePlanView> view(String patient) => _call(() async {
        final r = await _dio.get(_base(patient), options: await _auth());
        return CarePlanView.fromJson(r.data);
      });

  /// Saves this doctor's draft (one per patient); returns it with the
  /// fingerprint the approval must quote.
  Future<StoredCarePlan> saveDraft(String patient, CarePlanContent content,
          {String? appointmentId,
          String? prescriptionId,
          bool aiDraft = false,
          String? doctorName}) =>
      _call(() async {
        final r = await _dio.post('${_base(patient)}/draft',
            data: {
              'plan': content.toJson(),
              if (appointmentId != null &&
                  RegExp(r'^\d{1,12}$').hasMatch(appointmentId))
                'appointment_id': appointmentId,
              if (prescriptionId != null && prescriptionId.isNotEmpty)
                'prescription_id': prescriptionId,
              'ai_draft': aiDraft,
              if (doctorName != null && doctorName.trim().isNotEmpty)
                'doctor_name': doctorName.trim(),
            },
            options: await _auth());
        final draft = StoredCarePlan.fromJson(
            r.data is Map ? (r.data as Map)['draft'] : null);
        if (draft == null) {
          throw const CopilotException('The draft was not saved. Try again.');
        }
        return draft;
      });

  /// Approves exactly the draft the doctor reviewed.
  Future<StoredCarePlan> approve(String patient, StoredCarePlan draft) =>
      _call(() async {
        final r = await _dio.post('${_base(patient)}/${draft.id}/approve',
            data: {'confirm': 'approve', 'fingerprint': draft.fingerprint},
            options: await _auth());
        final plan = StoredCarePlan.fromJson(
            r.data is Map ? (r.data as Map)['plan'] : null);
        if (plan == null || plan.status != 'approved') {
          throw const CopilotException(
              'The plan was not approved. Open it again to check.');
        }
        return plan;
      });

  Future<void> withdraw(String patient, StoredCarePlan plan, String reason) =>
      _call(() async {
        await _dio.post('${_base(patient)}/${plan.id}/withdraw',
            data: {'confirm': 'withdraw', 'reason': reason.trim()},
            options: await _auth());
      });

  Future<void> discard(String patient, StoredCarePlan draft) => _call(() async {
        await _dio.post('${_base(patient)}/${draft.id}/discard',
            options: await _auth());
      });

  /// Marks every open conflict reviewed (they stay in the history). The
  /// gate answers how many it marked with the refreshed view.
  /// [ids]: the differences the doctor looked at (all open ones when
  /// none have ids, as from an older gate).
  Future<({int reviewed, CarePlanView view})> conflictsReviewed(
          String patient,
          {List<int> ids = const []}) =>
      _call(() async {
        final r = await _dio.post('${_base(patient)}/conflicts/reviewed',
            data: ids.isEmpty ? null : {'ids': ids}, options: await _auth());
        final n = r.data is Map ? (r.data as Map)['reviewed'] : null;
        return (reviewed: n is int ? n : 0, view: CarePlanView.fromJson(r.data));
      });
}
