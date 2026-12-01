import 'package:dio/dio.dart';
import 'package:doctro/services/copilot_service.dart';

/// The Ayurveda assessment of a visit (spec §26) at the gate. Every field
/// is optional. Each finding says where it came from: self-assessed (the
/// patient's app: the Prakriti questionnaire, a home reading), AI draft
/// (a Swastu/Astra suggestion), clinician-observed (the doctor entered or
/// accepted it) and, only after the doctor's explicit "Confirm findings"
/// over the exact content reviewed, clinician-confirmed. Drafts are never
/// confirmed on their own: the doctor accepts, edits or rejects each one.
/// Findings the visit can't give (Nadi on a video call) are recorded as
/// "not assessed (video)" and never take a value. The gate keeps the
/// versions (one per confirmation, per visit) and lets only a doctor with
/// a visit with the patient read or write. Sharing with the patient is per
/// finding and off by default: the doctor switches on "Share with patient"
/// for individual findings they confirm, and the confirm request carries
/// that list. AI drafts, self-assessments not yet reviewed, notes and
/// findings not assessed are never shared. The patient's app shows, per
/// visit, only the latest confirmed version's shared findings, each with
/// where it came from.

String _s(Object? v) => v is String ? v.trim() : (v == null ? '' : '$v'.trim());

/// Where a finding came from.
abstract class Provenance {
  static const selfAssessed = 'self_assessed';
  static const aiDraft = 'ai_draft';
  static const observed = 'clinician_observed';
  static const confirmed = 'clinician_confirmed';
}

/// The modalities of a visit.
abstract class Modality {
  static const inPerson = 'in_person';
  static const video = 'video';
  static const phone = 'phone';
  static const all = [inPerson, video, phone];

  /// From the appointment type the server sends ("video" / "clinic").
  static String? fromAppointmentType(String? type) =>
      switch ((type ?? '').trim().toLowerCase()) {
        'video' => video,
        'clinic' || 'in_person' || 'in-person' || 'offline' => inPerson,
        'phone' || 'audio' => phone,
        _ => null,
      };
}

enum FieldKind { choice, multi, text, measure }

/// One field of the assessment, as the gate's catalogue has it.
class AyurvedaField {
  final String key;
  final String group;
  final FieldKind kind;
  final List<String> choices;

  /// "touch" (in person only), "sight" (in person or video) or null.
  final String? needs;

  /// A short hint for a measurement ("120/80", "kg").
  final String unit;

  const AyurvedaField(this.key, this.group, this.kind,
      {this.choices = const [], this.needs, this.unit = ''});

  bool get isMeasure => kind == FieldKind.measure;

  /// The patient's app can self-assess it (questionnaire or home reading).
  bool get selfAssessable => ayurvedaSelf.contains(key);

  /// An AI draft may suggest it (history findings only).
  bool get aiDraftable => ayurvedaAi.contains(key);
}

const _grade = ['pravara', 'madhyama', 'avara'];
const _doshaType = [
  'vata',
  'pitta',
  'kapha',
  'vata_pitta',
  'pitta_kapha',
  'vata_kapha',
  'sama'
];

/// The groups, in the order the screen shows them.
const ayurvedaGroups = [
  'prakriti',
  'agni',
  'bala',
  'ahara',
  'ashtavidha',
  'dashavidha',
  'pariksha',
  'samprapti',
  'vitals',
];

/// The same catalogue as the gate (tools/astra-guard AYURVEDA_FIELDS).
const ayurvedaFields = <AyurvedaField>[
  AyurvedaField('prakriti', 'prakriti', FieldKind.choice, choices: _doshaType),
  AyurvedaField('vikriti', 'prakriti', FieldKind.choice, choices: [
    'vata',
    'pitta',
    'kapha',
    'vata_pitta',
    'pitta_kapha',
    'vata_kapha',
    'tridosha'
  ]),
  AyurvedaField('agni', 'agni', FieldKind.choice,
      choices: ['sama', 'vishama', 'tikshna', 'manda']),
  AyurvedaField('ama', 'agni', FieldKind.choice,
      choices: ['nirama', 'mild', 'marked']),
  AyurvedaField('koshta', 'agni', FieldKind.choice,
      choices: ['mridu', 'madhyama', 'krura']),
  AyurvedaField('nidra', 'bala', FieldKind.choice,
      choices: ['normal', 'alpa', 'ati', 'disturbed']),
  AyurvedaField('bala', 'bala', FieldKind.choice, choices: _grade),
  AyurvedaField('satva', 'bala', FieldKind.choice, choices: _grade),
  AyurvedaField('ahara', 'ahara', FieldKind.choice,
      choices: ['regular', 'irregular', 'excess', 'reduced']),
  AyurvedaField('vihara', 'ahara', FieldKind.choice,
      choices: ['active', 'moderate', 'sedentary', 'irregular']),
  AyurvedaField('nadi', 'ashtavidha', FieldKind.choice,
      choices: _doshaType, needs: 'touch'),
  AyurvedaField('mutra', 'ashtavidha', FieldKind.choice,
      choices: ['normal', 'increased', 'reduced', 'discoloured', 'burning']),
  AyurvedaField('mala', 'ashtavidha', FieldKind.choice,
      choices: ['normal', 'constipated', 'loose', 'irregular', 'mucus']),
  AyurvedaField('jihva', 'ashtavidha', FieldKind.choice,
      choices: ['nirama', 'sama', 'dry', 'red'], needs: 'sight'),
  AyurvedaField('shabda', 'ashtavidha', FieldKind.choice,
      choices: ['normal', 'weak', 'hoarse', 'heavy']),
  AyurvedaField('sparsha', 'ashtavidha', FieldKind.choice,
      choices: ['normal', 'warm', 'cold', 'dry', 'moist'], needs: 'touch'),
  AyurvedaField('drik', 'ashtavidha', FieldKind.choice,
      choices: ['normal', 'pale', 'reddish', 'yellowish', 'dry'],
      needs: 'sight'),
  AyurvedaField('akriti', 'ashtavidha', FieldKind.choice,
      choices: ['krisha', 'madhyama', 'sthula'], needs: 'sight'),
  AyurvedaField('sara', 'dashavidha', FieldKind.choice,
      choices: _grade, needs: 'touch'),
  AyurvedaField('samhanana', 'dashavidha', FieldKind.choice,
      choices: _grade, needs: 'touch'),
  AyurvedaField('pramana', 'dashavidha', FieldKind.choice,
      choices: _grade, needs: 'touch'),
  AyurvedaField('satmya', 'dashavidha', FieldKind.choice, choices: _grade),
  AyurvedaField('ahara_shakti', 'dashavidha', FieldKind.choice,
      choices: _grade),
  AyurvedaField('vyayama_shakti', 'dashavidha', FieldKind.choice,
      choices: _grade),
  AyurvedaField('vaya', 'dashavidha', FieldKind.choice,
      choices: ['bala', 'madhya', 'vriddha']),
  AyurvedaField('roga_pariksha', 'pariksha', FieldKind.text),
  AyurvedaField('rogi_pariksha', 'pariksha', FieldKind.text),
  AyurvedaField('dosha', 'samprapti', FieldKind.multi,
      choices: ['vata', 'pitta', 'kapha']),
  AyurvedaField('dushya', 'samprapti', FieldKind.multi, choices: [
    'rasa',
    'rakta',
    'mamsa',
    'meda',
    'asthi',
    'majja',
    'shukra',
    'mutra',
    'purisha',
    'sweda'
  ]),
  AyurvedaField('srotas', 'samprapti', FieldKind.multi, choices: [
    'pranavaha',
    'udakavaha',
    'annavaha',
    'rasavaha',
    'raktavaha',
    'mamsavaha',
    'medovaha',
    'asthivaha',
    'majjavaha',
    'shukravaha',
    'artavavaha',
    'mutravaha',
    'purishavaha',
    'swedavaha',
    'manovaha'
  ]),
  AyurvedaField('udbhava_sthana', 'samprapti', FieldKind.text),
  AyurvedaField('sanchara_sthana', 'samprapti', FieldKind.text),
  AyurvedaField('vyakti_sthana', 'samprapti', FieldKind.text),
  AyurvedaField('bp', 'vitals', FieldKind.measure, unit: '120/80 mmHg'),
  AyurvedaField('pulse', 'vitals', FieldKind.measure, unit: '/min'),
  AyurvedaField('temperature', 'vitals', FieldKind.measure, unit: '°F'),
  AyurvedaField('spo2', 'vitals', FieldKind.measure, unit: '%'),
  AyurvedaField('resp_rate', 'vitals', FieldKind.measure, unit: '/min'),
  AyurvedaField('weight', 'vitals', FieldKind.measure, unit: 'kg'),
  AyurvedaField('height', 'vitals', FieldKind.measure, unit: 'cm'),
];

const ayurvedaSelf = {'prakriti', 'bp', 'pulse', 'weight', 'spo2'};
const ayurvedaAi = {
  'vikriti',
  'agni',
  'ama',
  'koshta',
  'nidra',
  'ahara',
  'vihara',
  'mutra',
  'mala',
  'roga_pariksha',
  'rogi_pariksha',
  'dosha',
  'dushya',
  'srotas',
  'udbhava_sthana',
  'sanchara_sthana',
  'vyakti_sthana'
};

final Map<String, AyurvedaField> ayurvedaFieldByKey = {
  for (final f in ayurvedaFields) f.key: f
};

/// True when the visit's modality can't give this finding: it is recorded
/// as "not assessed (video/phone)" and takes no value.
bool ayurvedaBlocked(String key, String? modality) {
  final needs = ayurvedaFieldByKey[key]?.needs;
  if (modality == null) return false;
  return (needs == 'touch' && modality != Modality.inPerson) ||
      (needs == 'sight' && modality == Modality.phone);
}

/// Sanskrit term with a short plain gloss, for a choice chip. Kept in the
/// original terms (they are the same in every language).
const ayurvedaChoiceLabels = <String, String>{
  'vata': 'Vata',
  'pitta': 'Pitta',
  'kapha': 'Kapha',
  'vata_pitta': 'Vata-Pitta',
  'pitta_kapha': 'Pitta-Kapha',
  'vata_kapha': 'Vata-Kapha',
  'tridosha': 'Tridosha',
  'sama': 'Sama',
  'vishama': 'Vishama (irregular)',
  'tikshna': 'Tikshna (sharp)',
  'manda': 'Manda (weak)',
  'nirama': 'Nirama (no Ama)',
  'mild': 'Mild',
  'marked': 'Marked',
  'mridu': 'Mridu (soft)',
  'madhyama': 'Madhyama (medium)',
  'krura': 'Krura (hard)',
  'normal': 'Normal',
  'alpa': 'Alpa (too little)',
  'ati': 'Ati (too much)',
  'disturbed': 'Disturbed',
  'pravara': 'Pravara (good)',
  'avara': 'Avara (poor)',
  'regular': 'Regular',
  'irregular': 'Irregular',
  'excess': 'Excess',
  'reduced': 'Reduced',
  'active': 'Active',
  'moderate': 'Moderate',
  'sedentary': 'Sedentary',
  'increased': 'Increased',
  'discoloured': 'Discoloured',
  'burning': 'Burning',
  'constipated': 'Constipated',
  'loose': 'Loose',
  'mucus': 'Mucus',
  'dry': 'Dry',
  'red': 'Red',
  'weak': 'Weak',
  'hoarse': 'Hoarse',
  'heavy': 'Heavy',
  'warm': 'Warm',
  'cold': 'Cold',
  'moist': 'Moist',
  'pale': 'Pale',
  'reddish': 'Reddish',
  'yellowish': 'Yellowish',
  'krisha': 'Krisha (lean)',
  'sthula': 'Sthula (heavy)',
  'bala': 'Bala (young)',
  'madhya': 'Madhya (adult)',
  'vriddha': 'Vriddha (elder)',
};

/// "Sama" for jihva/agni needs context: the tongue's "sama" is coated.
String ayurvedaChoiceLabel(String field, String value) {
  if (field == 'jihva' && value == 'sama') return 'Sama (coated)';
  if (field == 'jihva' && value == 'nirama') return 'Nirama (clean)';
  if (field == 'ama' && value == 'nirama') return 'Nirama (none)';
  if ((field == 'prakriti' || field == 'nadi') && value == 'sama') {
    return 'Sama (Tridosha)';
  }
  if (field == 'agni' && value == 'sama') return 'Sama (balanced)';
  final known = ayurvedaChoiceLabels[value];
  if (known != null) return known;
  return value
      .split('_')
      .map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1))
      .join(' ');
}

/// A finding as written: a value (text or, for multi fields, a list), a
/// note, where it came from, and whether it was not assessed.
class Finding {
  final Object value; // String or List<String>
  final String note;
  final String? provenance;
  final String? source;

  /// "video", "phone" (the visit couldn't give it) or "not_done".
  final String? notAssessed;

  const Finding(
      {this.value = '',
      this.note = '',
      this.provenance,
      this.source,
      this.notAssessed});

  bool get hasValue => value is List ? (value as List).isNotEmpty : _s(value).isNotEmpty;
  bool get isEmpty => !hasValue && note.trim().isEmpty && notAssessed == null;

  /// A self-assessed or AI-drafted finding the doctor has not reviewed.
  bool get pending =>
      provenance == Provenance.selfAssessed || provenance == Provenance.aiDraft;

  List<String> get values =>
      value is List ? [for (final v in value as List) '$v'] : [];
  String get text => value is String ? value as String : '';

  Finding copyWith(
          {Object? value,
          String? note,
          String? provenance,
          String? source,
          String? notAssessed,
          bool clearNotAssessed = false}) =>
      Finding(
          value: value ?? this.value,
          note: note ?? this.note,
          provenance: provenance ?? this.provenance,
          source: source ?? this.source,
          notAssessed: clearNotAssessed ? null : (notAssessed ?? this.notAssessed));

  Map<String, dynamic> toJson() => {
        'value': value is List ? values : text.trim(),
        'note': note.trim(),
        if (notAssessed == null) 'provenance': provenance,
        if (notAssessed == null && source != null) 'source': source,
        if (notAssessed != null) 'not_assessed': notAssessed,
      };

  static Finding fromJson(Object? j) {
    if (j is! Map) return const Finding();
    final v = j['value'];
    return Finding(
      value: v is List ? [for (final x in v) '$x'] : _s(v),
      note: _s(j['note']),
      provenance: j['provenance'] is String ? j['provenance'] as String : null,
      source: j['source'] is String ? j['source'] as String : null,
      notAssessed:
          j['not_assessed'] is String ? j['not_assessed'] as String : null,
    );
  }
}

/// What the patient's app recorded that the doctor may accept.
class Suggestion {
  final String key;
  final Object value;
  final String from;
  final String detail;
  const Suggestion(this.key, this.value, {this.from = '', this.detail = ''});
}

/// The assessment as the doctor edits it.
class AssessmentDraft {
  final String? modality;
  final Map<String, Finding> fields;
  final Set<String> shared;
  final Set<String> dismissed;

  const AssessmentDraft(
      {this.modality,
      this.fields = const {},
      this.shared = const {},
      this.dismissed = const {}});

  /// Findings that may be shared once confirmed: a value the doctor
  /// observed or accepted (not a draft waiting for review, not a note on
  /// its own, not one the visit couldn't give).
  bool shareable(String key) {
    final x = fields[key];
    return x != null &&
        x.hasValue &&
        x.notAssessed == null &&
        x.provenance == Provenance.observed &&
        !ayurvedaBlocked(key, modality);
  }

  /// What the doctor switched on, in catalogue order, shareable ones only.
  List<String> get sharedList => [
        for (final f in ayurvedaFields)
          if (shared.contains(f.key) && shareable(f.key)) f.key
      ];

  List<String> get pending => [
        for (final f in ayurvedaFields)
          if (fields[f.key]?.pending == true) f.key
      ];

  int get recorded => fields.entries
      .where((e) =>
          e.value.notAssessed == null &&
          (e.value.hasValue || e.value.note.trim().isNotEmpty))
      .length;

  /// What the doctor must fix before saving, or null (keys of the strings).
  String? problem() {
    if (modality == null) return 'modality';
    if (recorded == 0) return 'empty';
    return null;
  }

  Map<String, dynamic> toJson() => {
        'modality': modality,
        'fields': {
          for (final f in ayurvedaFields)
            if (fields[f.key] case final Finding x
                when !x.isEmpty && !ayurvedaBlocked(f.key, modality))
              f.key: x.toJson()
        },
        'shared': sharedList,
        'dismissed': dismissed.toList()..sort(),
      };
}

/// One stored assessment (a draft or a version).
class StoredAssessment {
  final int id;
  final int? version;
  final String status;
  final String doctorName;
  final String? appointmentId;
  final String modality;
  final String fingerprint;
  final String? confirmedOn;
  final Map<String, Finding> fields;
  final List<String> shared;
  final List<String> dismissed;
  final String? endReason;
  final List<({String action, String detail, int at})> audit;

  const StoredAssessment({
    required this.id,
    this.version,
    required this.status,
    this.doctorName = '',
    this.appointmentId,
    this.modality = '',
    this.fingerprint = '',
    this.confirmedOn,
    this.fields = const {},
    this.shared = const [],
    this.dismissed = const [],
    this.endReason,
    this.audit = const [],
  });

  static StoredAssessment? fromJson(Object? j) {
    if (j is! Map || j['id'] is! int) return null;
    final f = j['fields'];
    return StoredAssessment(
      id: j['id'] as int,
      version: j['version'] is int ? j['version'] as int : null,
      status: _s(j['status']),
      doctorName: _s(j['doctor_name']),
      appointmentId:
          j['appointment_id'] == null ? null : _s(j['appointment_id']),
      modality: _s(j['modality']),
      fingerprint: _s(j['fingerprint']),
      confirmedOn:
          j['confirmed_on'] is String ? j['confirmed_on'] as String : null,
      fields: {
        if (f is Map)
          for (final e in f.entries)
            if (ayurvedaFieldByKey.containsKey('${e.key}'))
              '${e.key}': Finding.fromJson(e.value)
      },
      shared: [
        for (final s in (j['shared'] is List ? j['shared'] as List : const []))
          '$s'
      ],
      dismissed: [
        for (final s
            in (j['dismissed'] is List ? j['dismissed'] as List : const []))
          '$s'
      ],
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

  /// "Agni: Manda (weak)" lines of the recorded findings.
  List<String> summary({int limit = 12}) => [
        for (final f in ayurvedaFields)
          if (fields[f.key] case final Finding x when x.hasValue)
            '${ayurvedaTerm(f.key)}: ${ayurvedaShow(f.key, x)}'
      ].take(limit).toList();
}

/// The Sanskrit term of a field ("Ahara Shakti").
String ayurvedaTerm(String key) => key
    .split('_')
    .map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1))
    .join(' ')
    .replaceAll('Bp', 'BP')
    .replaceAll('Spo2', 'SpO2');

/// A finding's value as shown.
String ayurvedaShow(String key, Finding f) {
  final field = ayurvedaFieldByKey[key];
  if (field == null) return f.text;
  return switch (field.kind) {
    FieldKind.multi => f.values.map((v) => ayurvedaChoiceLabel(key, v)).join(', '),
    FieldKind.choice => ayurvedaChoiceLabel(key, f.text),
    FieldKind.measure =>
      '${f.text} ${field.unit.replaceAll('120/80 ', '')}'.trim(),
    FieldKind.text => f.text,
  };
}

/// The gate's view for the doctor.
class AyurvedaView {
  final StoredAssessment? draft;
  final StoredAssessment? current;
  final List<StoredAssessment> history;
  final Map<String, Suggestion> suggestions;

  const AyurvedaView(
      {this.draft,
      this.current,
      this.history = const [],
      this.suggestions = const {}});

  /// The newest confirmed assessment of any visit.
  StoredAssessment? get latestConfirmed {
    for (final h in history) {
      if (h.status == 'confirmed') return h;
    }
    return null;
  }

  static AyurvedaView fromJson(Object? data) {
    final j = data is Map ? data : const {};
    final s = j['suggestions'];
    return AyurvedaView(
      draft: StoredAssessment.fromJson(j['draft']),
      current: StoredAssessment.fromJson(j['current']),
      history: [
        for (final h
            in (j['history'] is List ? j['history'] as List : const []))
          if (StoredAssessment.fromJson(h) case final StoredAssessment x) x
      ],
      suggestions: {
        if (s is Map)
          for (final e in s.entries)
            if (e.value is Map &&
                ayurvedaFieldByKey.containsKey('${e.key}') &&
                ayurvedaSelf.contains('${e.key}') &&
                (e.value as Map)['value'] != null)
              '${e.key}': Suggestion('${e.key}', (e.value as Map)['value'],
                  from: _s((e.value as Map)['from']),
                  detail: _s((e.value as Map)['detail'])),
      },
    );
  }
}

/// The draft the doctor starts from: their saved draft for the visit; else
/// the visit's confirmed version (editing it makes a new version: its
/// findings become the doctor's observations again, to confirm anew); else
/// empty. Then the patient's self-assessments and any AI suggestions are
/// added as labelled drafts to accept, edit or reject: never over a
/// finding already there, never one the doctor rejected, never one the
/// visit's modality can't give.
AssessmentDraft assessmentStart({
  String? modality,
  StoredAssessment? draft,
  StoredAssessment? current,
  Map<String, Suggestion> suggestions = const {},
  Map<String, Object> ai = const {},
}) {
  final base = draft ?? current;
  final mode = base != null && Modality.all.contains(base.modality)
      ? base.modality
      : modality;
  final fields = <String, Finding>{};
  for (final e in (base?.fields ?? const <String, Finding>{}).entries) {
    if (e.value.notAssessed == 'video' || e.value.notAssessed == 'phone') {
      continue; // the gate writes these again for the modality
    }
    fields[e.key] = e.value.provenance == Provenance.confirmed
        ? e.value.copyWith(provenance: Provenance.observed)
        : e.value;
  }
  final dismissed = {...?base?.dismissed};
  for (final s in suggestions.values) {
    final f = ayurvedaFieldByKey[s.key];
    if (f == null || !f.selfAssessable) continue;
    if (fields.containsKey(s.key) || dismissed.contains(s.key)) continue;
    if (ayurvedaBlocked(s.key, mode)) continue;
    fields[s.key] = Finding(
        value: s.value is List
            ? [for (final x in s.value as List) '$x']
            : '${s.value}',
        provenance: Provenance.selfAssessed,
        source: 'patient_app');
  }
  _addAiDrafts(fields, dismissed, mode, ai);
  return AssessmentDraft(
      modality: mode,
      fields: fields,
      shared: {...?base?.shared},
      dismissed: dismissed);
}

/// Adds [ai] (field key -> value) to [fields] as labelled AI drafts: only
/// AI-draftable fields with a valid value, never over a finding already
/// there (the doctor's, the patient's or an earlier draft), never one the
/// doctor rejected, never one the visit's [mode] can't give. Returns how
/// many were added.
int _addAiDrafts(Map<String, Finding> fields, Set<String> dismissed,
    String? mode, Map<String, Object> ai) {
  var added = 0;
  for (final e in ai.entries) {
    final f = ayurvedaFieldByKey[e.key];
    if (f == null || !f.aiDraftable) continue;
    if (fields.containsKey(e.key) || dismissed.contains(e.key)) continue;
    if (ayurvedaBlocked(e.key, mode)) continue;
    final v = e.value;
    if (f.kind == FieldKind.multi && v is! List) continue;
    if (f.kind == FieldKind.choice && !f.choices.contains('$v')) continue;
    fields[e.key] = Finding(
        value: v is List ? [for (final x in v) '$x'] : '$v',
        provenance: Provenance.aiDraft,
        source: 'ai');
    added++;
  }
  return added;
}

/// [draft] with Swastu's AI draft of the doctor's dictation added (the same
/// rules as [assessmentStart]); `added` says how many findings it gave.
({AssessmentDraft draft, int added}) withAiDraft(
    AssessmentDraft draft, Map<String, Object> ai) {
  final fields = Map.of(draft.fields);
  final added = _addAiDrafts(fields, draft.dismissed, draft.modality, ai);
  return (
    draft: AssessmentDraft(
        modality: draft.modality,
        fields: fields,
        shared: Set.of(draft.shared),
        dismissed: Set.of(draft.dismissed)),
    added: added
  );
}

/// The gate's `ai-draft` answer as field key -> value (a String, or a list
/// of Strings for a multi-choice field). Anything else is dropped.
Map<String, Object> aiDraftValues(Object? data) {
  final out = <String, Object>{};
  final found = data is Map ? data['ai_suggestions'] : null;
  if (found is! Map) return out;
  for (final e in found.entries) {
    final v = e.value is Map ? (e.value as Map)['value'] : null;
    if (v is String && v.trim().isNotEmpty) {
      out['${e.key}'] = v;
    } else if (v is List && v.isNotEmpty && v.every((x) => x is String)) {
      out['${e.key}'] = [for (final x in v) x as String];
    }
  }
  return out;
}

/// The doctor accepts a drafted finding as their own observation (the
/// source stays, for the record).
Finding acceptFinding(Finding f) => f.copyWith(provenance: Provenance.observed);

/// The doctor writes or changes a finding: it is theirs. On a remote visit
/// a measurement is what the patient read out (patient-reported).
Finding editFinding(String key, Finding? before, Object value,
    {String? modality}) {
  final field = ayurvedaFieldByKey[key];
  final remoteMeasure = field != null &&
      field.isMeasure &&
      modality != null &&
      modality != Modality.inPerson;
  final keepSource = before != null &&
      before.provenance != null &&
      _same(before.value, value);
  return Finding(
    value: value,
    note: before?.note ?? '',
    provenance: Provenance.observed,
    source: keepSource
        ? before.source
        : (remoteMeasure ? 'patient_reported' : 'clinician'),
  );
}

bool _same(Object a, Object b) {
  if (a is List && b is List) {
    return a.length == b.length && a.toSet().containsAll(b);
  }
  return '$a' == '$b';
}

/// Short labelled hints for the care plan draft (context only; the doctor
/// writes Pathya and Apathya).
List<String> ayurvedaCarePlanHints(StoredAssessment? a) {
  if (a == null) return const [];
  return [
    for (final k in const [
      'prakriti',
      'vikriti',
      'agni',
      'ama',
      'koshta',
      'nidra',
      'ahara',
      'vihara'
    ])
      if (a.fields[k] case final Finding x when x.hasValue)
        '${ayurvedaTerm(k)}: ${ayurvedaShow(k, x)}'
  ];
}

class AyurvedaService {
  final Dio _dio;
  final Future<String?> Function() _token;

  AyurvedaService({Dio? dio, Future<String?> Function()? token})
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

  String _base(String patient) => 'api/v1/doctor/patients/$patient/ayurveda';

  static bool _visit(String? id) =>
      id != null && RegExp(r'^\d{1,12}$').hasMatch(id);

  Future<AyurvedaView> view(String patient, {String? appointmentId}) =>
      _call(() async {
        final r = await _dio.get(_base(patient),
            queryParameters:
                _visit(appointmentId) ? {'appointment': appointmentId} : null,
            options: await _auth());
        return AyurvedaView.fromJson(r.data);
      });

  /// Saves this doctor's draft for the visit; returns it with the
  /// fingerprint the confirmation must quote.
  Future<StoredAssessment> saveDraft(
          String patient, String appointmentId, AssessmentDraft draft) =>
      _call(() async {
        if (!_visit(appointmentId)) {
          throw const CopilotException(
              'Open the assessment from a visit to save it.');
        }
        final r = await _dio.post('${_base(patient)}/draft',
            data: {
              'appointment_id': appointmentId,
              'assessment': draft.toJson()
            },
            options: await _auth());
        final saved = StoredAssessment.fromJson(
            r.data is Map ? (r.data as Map)['draft'] : null);
        if (saved == null) {
          throw const CopilotException('The draft was not saved. Try again.');
        }
        return saved;
      });

  /// Confirms exactly the draft the doctor reviewed, with the findings the
  /// doctor chose to share with the patient ([shared]; none by default).
  Future<StoredAssessment> confirm(String patient, StoredAssessment draft,
          {List<String> shared = const []}) =>
      _call(() async {
        final r = await _dio.post('${_base(patient)}/${draft.id}/confirm',
            data: {
              'confirm': 'confirm_findings',
              'fingerprint': draft.fingerprint,
              'shared': [
                for (final f in ayurvedaFields)
                  if (shared.contains(f.key)) f.key
              ],
            },
            options: await _auth());
        final a = StoredAssessment.fromJson(
            r.data is Map ? (r.data as Map)['assessment'] : null);
        if (a == null) {
          throw const CopilotException(
              'The findings were not confirmed. Try again.');
        }
        return a;
      });

  /// Swastu's AI draft of the doctor's dictation for this patient (the
  /// gate's `ai-draft`, the visit-note drafter): history-based findings
  /// only, never an examination or a measurement. Nothing is stored,
  /// confirmed or shared by this call; the screen shows them as AI drafts.
  Future<Map<String, Object>> aiDraft(String patient, String transcript,
          {String? language}) =>
      _call(() async {
        final r = await _dio.post('${_base(patient)}/ai-draft',
            data: {
              'transcript': transcript,
              if (language != null && language.isNotEmpty)
                'language': language,
            },
            options: await _auth());
        return aiDraftValues(r.data);
      });

  Future<void> discard(String patient, StoredAssessment draft) =>
      _call(() async {
        await _dio.post('${_base(patient)}/${draft.id}/discard',
            options: await _auth());
      });
}

/// The newest confirmed assessment, as the brief carries it.
class AyurvedaBrief {
  final String label;
  final String doctorName;
  final String? confirmedOn;
  final String modality;
  final List<String> lines;

  const AyurvedaBrief(this.lines,
      {this.label = 'Clinician-confirmed Ayurveda findings',
      this.doctorName = '',
      this.confirmedOn,
      this.modality = ''});

  static AyurvedaBrief? fromJson(Object? j) {
    if (j is! Map || j['lines'] is! List) return null;
    final lines = [
      for (final l in j['lines'] as List)
        if (l is String && l.trim().isNotEmpty) l.trim()
    ];
    if (lines.isEmpty) return null;
    return AyurvedaBrief(lines,
        label: _s(j['label']).isEmpty
            ? 'Clinician-confirmed Ayurveda findings'
            : _s(j['label']),
        doctorName: _s(j['doctor_name']),
        confirmedOn:
            j['confirmed_on'] is String ? j['confirmed_on'] as String : null,
        modality: _s(j['modality']));
  }
}
