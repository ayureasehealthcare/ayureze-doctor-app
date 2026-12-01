/// Localisation keys of the Ayurveda assessment (lib/localization/language/*.json),
/// with the English the screens fall back to. Field and group names keep the
/// Sanskrit term with a short plain explanation.
abstract class AyurvedaStrings {
  static const String button = 'ayur_button';
  static const String title = 'ayur_title';
  static const String cardNone = 'ayur_card_none';
  static const String cardLast = 'ayur_card_last';
  static const String cardDraft = 'ayur_card_draft';
  static const String open = 'ayur_open';
  static const String modality = 'ayur_modality';
  static const String inPerson = 'ayur_in_person';
  static const String video = 'ayur_video';
  static const String phone = 'ayur_phone';
  static const String modalityNeeded = 'ayur_modality_needed';
  static const String draftsBanner = 'ayur_drafts_banner';
  static const String provSelf = 'ayur_prov_self';
  static const String provAi = 'ayur_prov_ai';
  static const String provObserved = 'ayur_prov_observed';
  static const String provConfirmed = 'ayur_prov_confirmed';
  static const String notAssessed = 'ayur_not_assessed';
  static const String notAssessedVideo = 'ayur_not_assessed_video';
  static const String notAssessedPhone = 'ayur_not_assessed_phone';
  static const String markNotDone = 'ayur_mark_not_done';
  static const String undoNotDone = 'ayur_undo_not_done';
  static const String accept = 'ayur_accept';
  static const String reject = 'ayur_reject';
  static const String note = 'ayur_note';
  static const String addNote = 'ayur_add_note';
  static const String save = 'ayur_save';
  static const String confirm = 'ayur_confirm';
  static const String saved = 'ayur_saved';
  static const String confirmed = 'ayur_confirmed';
  static const String pendingFirst = 'ayur_pending_first';
  static const String confirmTitle = 'ayur_confirm_title';
  static const String confirmTick = 'ayur_confirm_tick';
  static const String confirmTickDrafts = 'ayur_confirm_tick_drafts';
  static const String cancel = 'ayur_cancel';
  static const String shareField = 'ayur_share_field';
  static const String shareNote = 'ayur_share_note';
  static const String shareHint = 'ayur_share_hint';
  static const String history = 'ayur_history';
  static const String visit = 'ayur_visit';
  static const String version = 'ayur_version';
  static const String discard = 'ayur_discard';
  static const String discarded = 'ayur_discarded';
  static const String recorded = 'ayur_recorded';
  static const String remoteMeasure = 'ayur_remote_measure';
  static const String empty = 'ayur_empty';
  static const String fromPatient = 'ayur_from_patient';
  static const String carePlanHint = 'ayur_care_plan_hint';
  static const String briefLabel = 'ayur_brief_label';
  static const String modalityCleared = 'ayur_modality_cleared';
  static const String dashavidhaHint = 'ayur_dashavidha_hint';
  static const String sampraptiHint = 'ayur_samprapti_hint';
  static const String noVisit = 'ayur_no_visit';
  static const String sharedTag = 'ayur_shared_tag';
  static const String sharedNone = 'ayur_shared_none';
  static const String aiButton = 'ayur_ai_button';
  static const String aiTitle = 'ayur_ai_title';
  static const String aiHint = 'ayur_ai_hint';
  static const String aiGo = 'ayur_ai_go';
  static const String aiAdded = 'ayur_ai_added';
  static const String aiNone = 'ayur_ai_none';
  static const String retry = 'ayur_retry';

  static String group(String g) => 'ayur_g_$g';
  static String field(String f) => 'ayur_f_$f';

  /// English fallbacks of every key above (and the group and field names).
  static const Map<String, String> en = {
    button: 'Ayurveda assessment',
    title: 'Ayurveda assessment',
    cardNone: 'No confirmed findings yet. Every field is optional.',
    cardLast: 'Last confirmed',
    cardDraft: 'You have a draft for this visit.',
    open: 'Open assessment',
    modality: 'How is this visit happening?',
    inPerson: 'In person',
    video: 'Video',
    phone: 'Phone',
    modalityNeeded: 'Choose how the visit is happening first.',
    draftsBanner:
        "Drafts from the patient's app and AI are labelled. Accept, edit or reject each; nothing is confirmed until you confirm the findings.",
    provSelf: 'Self-assessed (patient app)',
    provAi: 'AI draft',
    provObserved: 'Observed by you',
    provConfirmed: 'Clinician-confirmed',
    notAssessed: 'Not assessed',
    notAssessedVideo: 'Not assessed (video)',
    notAssessedPhone: 'Not assessed (phone)',
    markNotDone: 'Mark not assessed',
    undoNotDone: 'Assess it',
    accept: 'Accept',
    reject: 'Reject',
    note: 'Note',
    addNote: 'Add note',
    save: 'Save draft',
    confirm: 'Confirm findings',
    saved:
        'Draft saved. Nothing is confirmed until you confirm the findings.',
    confirmed: 'Findings confirmed: version {v} for this visit.',
    pendingFirst: 'Accept, edit or reject the drafted findings first: {list}',
    confirmTitle: 'Confirm findings for',
    confirmTick: 'I assessed these findings and confirm them.',
    confirmTickDrafts:
        'I checked each finding that started as a self-assessment or AI draft and confirm them as my findings.',
    cancel: 'Cancel',
    shareField: 'Share with patient',
    shareNote:
        'Off by default. Once you confirm, the patient sees this finding and that you confirmed it; never your note.',
    shareHint:
        'Sharing is per finding and off by default. Only findings you confirm can be shared; AI drafts and notes never are.',
    history: 'Earlier assessments',
    visit: 'Visit',
    version: 'Version',
    discard: 'Discard draft',
    discarded: 'Draft discarded.',
    recorded: '{n} recorded',
    remoteMeasure: "The patient's own reading only on a {m} visit",
    empty: 'Record at least one finding. Every field is optional.',
    fromPatient: "From the patient's app",
    carePlanHint:
        'From the Ayurveda assessment (context only; write Pathya and Apathya yourself)',
    briefLabel: 'Clinician-confirmed Ayurveda findings',
    modalityCleared: 'Cleared (not assessed on this visit): {list}',
    dashavidhaHint: 'Prakriti, Vikriti and Satva are recorded above.',
    sampraptiHint: 'Agni and Ama are recorded under digestion above.',
    noVisit: 'Open the assessment from a visit to save it.',
    sharedTag: 'Shared with the patient',
    sharedNone: 'Shared with the patient: nothing',
    'ayur_g_prakriti':
        'Prakriti and Vikriti · constitution and current imbalance',
    'ayur_g_agni': 'Agni, Ama, Koshta · digestion',
    'ayur_g_bala': 'Nidra, Bala, Satva · sleep, strength, mind',
    'ayur_g_ahara': 'Ahara and Vihara · diet and lifestyle',
    'ayur_g_ashtavidha': 'Ashtavidha Pariksha · eightfold examination',
    'ayur_g_dashavidha': 'Dashavidha Pariksha · tenfold examination',
    'ayur_g_pariksha': 'Roga and Rogi Pariksha · the disease and the person',
    'ayur_g_samprapti': 'Samprapti Ghataka · factors of the disease process',
    'ayur_g_vitals': 'Observations · BP, pulse, weight',
    'ayur_f_prakriti': 'Prakriti · constitution',
    'ayur_f_vikriti': 'Vikriti · current imbalance',
    'ayur_f_agni': 'Agni · digestive fire',
    'ayur_f_ama': 'Ama · undigested residue',
    'ayur_f_koshta': 'Koshta · bowel nature',
    'ayur_f_nidra': 'Nidra · sleep',
    'ayur_f_bala': 'Bala · strength',
    'ayur_f_satva': 'Satva · mental strength',
    'ayur_f_ahara': 'Ahara · diet',
    'ayur_f_vihara': 'Vihara · lifestyle',
    'ayur_f_nadi': 'Nadi · pulse',
    'ayur_f_mutra': 'Mutra · urine',
    'ayur_f_mala': 'Mala · stool',
    'ayur_f_jihva': 'Jihva · tongue',
    'ayur_f_shabda': 'Shabda · voice',
    'ayur_f_sparsha': 'Sparsha · touch, skin',
    'ayur_f_drik': 'Drik · eyes',
    'ayur_f_akriti': 'Akriti · build',
    'ayur_f_sara': 'Sara · tissue quality',
    'ayur_f_samhanana': 'Samhanana · compactness',
    'ayur_f_pramana': 'Pramana · body measure',
    'ayur_f_satmya': 'Satmya · adaptability',
    'ayur_f_ahara_shakti': 'Ahara Shakti · capacity to digest',
    'ayur_f_vyayama_shakti': 'Vyayama Shakti · capacity for exercise',
    'ayur_f_vaya': 'Vaya · age stage',
    'ayur_f_roga_pariksha': 'Roga Pariksha · the disease',
    'ayur_f_rogi_pariksha': 'Rogi Pariksha · the person',
    'ayur_f_dosha': 'Dosha · doshas involved',
    'ayur_f_dushya': 'Dushya · tissues affected',
    'ayur_f_srotas': 'Srotas · channels involved',
    'ayur_f_udbhava_sthana': 'Udbhava Sthana · site of origin',
    'ayur_f_sanchara_sthana': 'Sanchara Sthana · route of spread',
    'ayur_f_vyakti_sthana': 'Vyakti Sthana · site of manifestation',
    'ayur_f_bp': 'Blood pressure',
    'ayur_f_pulse': 'Pulse rate',
    'ayur_f_temperature': 'Temperature',
    'ayur_f_spo2': 'SpO2',
    'ayur_f_resp_rate': 'Breathing rate',
    'ayur_f_weight': 'Weight',
    'ayur_f_height': 'Height',
    aiButton: 'Draft from my dictation',
    aiTitle: 'Draft findings from your dictation',
    aiHint:
        'Dictate or type what the patient told you. Swastu suggests history-based findings only, never an examination or a measurement. Each one is marked AI draft for you to accept, edit or reject.',
    aiGo: 'Draft findings',
    aiAdded: 'AI drafts added: {n}. Check each one.',
    aiNone: 'No findings to suggest from this dictation.',
    retry: 'Retry',
  };

  static String fallback(String key) => en[key] ?? key;
}
