import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Looks up the text of a `copilot_` key: the app language in the screens,
/// [CopilotStrings.fallback] (English) elsewhere and in tests.
typedef CopilotTr = String Function(String key);

/// Localisation keys of the co-pilot screens and cards (Dictate notes,
/// Swastu's brief, the pre-visit summary, the patient's readings and the
/// follow-up queue), with the English the screens fall back to. Texts with
/// `{name}` placeholders are filled with [CopilotStrings.fill] after
/// translation.
///
/// Not translated, on purpose: what comes from the server or the patient
/// (Swastu's brief lines, the patient's notes, medicine names, reasons in the
/// follow-up queue, the Prakriti type and dosha names), units, dates, the
/// copied SOAP note and the notes sent to Swastu for the summary.
abstract class CopilotStrings {
  // Dictate notes
  static const String dnTitle = 'copilot_dn_title';
  static const String dnSpeakingIn = 'copilot_dn_speaking_in';
  static const String dnEnglish = 'copilot_dn_english';
  static const String dnStop = 'copilot_dn_stop';
  static const String dnDictate = 'copilot_dn_dictate';
  static const String dnListening = 'copilot_dn_listening';
  static const String dnAllowMic = 'copilot_dn_allow_mic';
  static const String dnTranscribing = 'copilot_dn_transcribing';
  static const String dnNothingRecorded = 'copilot_dn_nothing_recorded';
  static const String dnNoWords = 'copilot_dn_no_words';
  static const String dnDrafting = 'copilot_dn_drafting';
  static const String dnTranscriptLabel = 'copilot_dn_transcript_label';
  static const String dnDraft = 'copilot_dn_draft';
  static const String dnDraftAgain = 'copilot_dn_draft_again';
  static const String dnSubjective = 'copilot_dn_subjective';
  static const String dnObjective = 'copilot_dn_objective';
  static const String dnAssessment = 'copilot_dn_assessment';
  static const String dnPlan = 'copilot_dn_plan';
  static const String dnCheckEvery = 'copilot_dn_check_every';
  static const String dnMedsSaid = 'copilot_dn_meds_said';
  static const String dnDroppedOne = 'copilot_dn_dropped_one';
  static const String dnDroppedMany = 'copilot_dn_dropped_many';
  static const String dnNoMeds = 'copilot_dn_no_meds';
  static const String dnTranscript = 'copilot_dn_transcript';
  static const String dnCopied = 'copilot_dn_copied';
  static const String dnCopy = 'copilot_dn_copy';
  static const String dnOpenRx = 'copilot_dn_open_rx';
  static const String dnRxNote = 'copilot_dn_rx_note';
  static const String dnYouSaid = 'copilot_dn_you_said';
  static const String dnYouSaidMatch = 'copilot_dn_you_said_match';
  static const String dnPick = 'copilot_dn_pick';
  static const String dnDose = 'copilot_dn_dose';
  static const String dnDays = 'copilot_dn_days';
  static const String dnHowOften = 'copilot_dn_how_often';
  static const String dnOnceDaily = 'copilot_dn_once_daily';
  static const String dnTwiceDaily = 'copilot_dn_twice_daily';
  static const String dnThriceDaily = 'copilot_dn_thrice_daily';
  static const String dnFood = 'copilot_dn_food';
  static const String dnBeforeFood = 'copilot_dn_before_food';
  static const String dnAfterFood = 'copilot_dn_after_food';
  static const String dnWithFood = 'copilot_dn_with_food';
  static const String dnTimingSaid = 'copilot_dn_timing_said';

  // Shared
  static const String retry = 'copilot_retry';
  static const String refresh = 'copilot_refresh';
  static const String open = 'copilot_open';
  static const String menu = 'copilot_menu';
  static const String profile = 'copilot_profile';
  static const String dayOne = 'copilot_day_one';
  static const String days = 'copilot_days';

  // Swastu's brief
  static const String briefTitle = 'copilot_brief_title';
  static const String briefSince = 'copilot_brief_since';
  static const String briefSinceDate = 'copilot_brief_since_date';
  static const String briefSourceModel = 'copilot_brief_source_model';
  static const String briefSourceRecords = 'copilot_brief_source_records';
  static const String briefNotesTitle = 'copilot_brief_notes_title';
  static const String briefNotesNote = 'copilot_brief_notes_note';
  static const String briefSeen = 'copilot_brief_seen';
  static const String briefIntakeTitle = 'copilot_brief_intake_title';
  static const String briefIntakeReported = 'copilot_brief_intake_reported';
  static const String briefIntakeSkipped = 'copilot_brief_intake_skipped';
  static const String briefIntakeNotes = 'copilot_brief_intake_notes';
  static const String briefIntakeAi = 'copilot_brief_intake_ai';
  static const String briefIntakeMeta = 'copilot_brief_intake_meta';
  // Phase C4: doses and check-in days since the last visit
  static const String adhTitle = 'copilot_adh_title';
  static const String adhDoses = 'copilot_adh_doses';
  static const String adhMissed = 'copilot_adh_missed';
  static const String adhWhatsapp = 'copilot_adh_whatsapp';
  static const String adhCheckins = 'copilot_adh_checkins';
  static const String adhNone = 'copilot_adh_none';
  static const String adhNoRecord = 'copilot_adh_no_record';
  static const String adhCheckedIn = 'copilot_adh_checked_in';
  static const String adhRecent = 'copilot_adh_recent';
  static const String adhNote = 'copilot_adh_note';
  static const String adhDosesHidden = 'copilot_adh_doses_hidden';
  static const String briefMarking = 'copilot_brief_marking';
  static const String briefMarkSeen = 'copilot_brief_mark_seen';
  static const String briefMedsTitle = 'copilot_brief_meds_title';
  static const String briefAlsoTakes = 'copilot_brief_also_takes';
  static const String briefHigh = 'copilot_brief_high';
  static const String briefModerate = 'copilot_brief_moderate';
  static const String briefSameIngredient = 'copilot_brief_same_ingredient';
  static const String briefReviewedTag = 'copilot_brief_reviewed_tag';
  static const String briefFlagsNote = 'copilot_brief_flags_note';
  static const String briefMarkReviewed = 'copilot_brief_mark_reviewed';
  static const String briefReviewedNote = 'copilot_brief_reviewed_note';

  // Patients who may need you
  static const String queueTitle = 'copilot_queue_title';
  static const String queueEmpty = 'copilot_queue_empty';
  static const String queueContact = 'copilot_queue_contact';

  // Swastu pre-visit summary
  static const String pvTitle = 'copilot_pv_title';
  static const String pvEmpty = 'copilot_pv_empty';
  static const String pvFrom = 'copilot_pv_from';
  static const String pvSummary = 'copilot_pv_summary';
  static const String pvNothing = 'copilot_pv_nothing';
  static const String pvFailed = 'copilot_pv_failed';
  static const String pvPreparing = 'copilot_pv_preparing';
  static const String pvPrepare = 'copilot_pv_prepare';

  // Readings from Swastu
  static const String rdTitle = 'copilot_rd_title';
  static const String rdNote = 'copilot_rd_note';
  static const String rdFailed = 'copilot_rd_failed';
  static const String rdLabReport = 'copilot_rd_lab_report';
  static const String rdWatchTitle = 'copilot_rd_watch_title';
  static const String rdWatchNote = 'copilot_rd_watch_note';
  static const String rdPerDay = 'copilot_rd_per_day';
  static const String rdTrendFrom = 'copilot_rd_trend_from';
  static const String rdManasTitle = 'copilot_rd_manas_title';
  static const String rdMood = 'copilot_rd_mood';
  static const String rdCutOff = 'copilot_rd_cut_off';
  static const String rdManasNote = 'copilot_rd_manas_note';
  static const String rdLatelyBalance = 'copilot_rd_lately_balance';
  static const String rdLatelyRaised = 'copilot_rd_lately_raised';
  static const String rdQuestionnaire = 'copilot_rd_questionnaire';
  // Phase J: visit notes for Swastu (the doctor co-pilot loop)
  static const String spTitle = 'copilot_sp_title';
  static const String spAiDraft = 'copilot_sp_ai_draft';
  static const String spStart = 'copilot_sp_start';
  static const String spSources = 'copilot_sp_sources';
  static const String spSrcBrief = 'copilot_sp_src_brief';
  static const String spSrcNotes = 'copilot_sp_src_notes';
  static const String spSrcMemory = 'copilot_sp_src_memory';
  static const String spMemoryOff = 'copilot_sp_memory_off';
  static const String spSummaryHead = 'copilot_sp_summary_head';
  static const String spToldHead = 'copilot_sp_told_head';
  static const String spQuestionsHead = 'copilot_sp_questions_head';
  static const String spPlanHead = 'copilot_sp_plan_head';
  static const String spTextLabel = 'copilot_sp_text_label';
  static const String spValidUntil = 'copilot_sp_valid_until';
  static const String spChangeDate = 'copilot_sp_change_date';
  static const String spReviewed = 'copilot_sp_reviewed';
  static const String spSaveDraft = 'copilot_sp_save_draft';
  static const String spApprove = 'copilot_sp_approve';
  static const String spApproveConfirm = 'copilot_sp_approve_confirm';
  static const String spReject = 'copilot_sp_reject';
  static const String spRejectConfirm = 'copilot_sp_reject_confirm';
  static const String spCancel = 'copilot_sp_cancel';
  static const String spConfirm = 'copilot_sp_confirm';
  static const String spCurrent = 'copilot_sp_current';
  static const String spSyncSent = 'copilot_sp_sync_sent';
  static const String spSyncFailed = 'copilot_sp_sync_failed';
  static const String spSyncNoApp = 'copilot_sp_sync_no_app';
  static const String spResend = 'copilot_sp_resend';
  static const String spNotYours = 'copilot_sp_not_yours';
  static const String spChanged = 'copilot_sp_changed';
  static const String spFailed = 'copilot_sp_failed';
  static const String spEmpty = 'copilot_sp_empty';
  static const String spSaved = 'copilot_sp_saved';
  static const String spApproved = 'copilot_sp_approved';
  static const String spRejected = 'copilot_sp_rejected';
  static const String spPatientReported = 'copilot_sp_patient_reported';

  /// The name of a reading kind ("sugar", "bp", "prakriti" ...).
  static String reading(String kind) => 'copilot_r_$kind';

  /// The name of a watch average kind ("steps", "sleep", "resting_hr").
  static String watch(String kind) => 'copilot_w_$kind';

  /// English fallbacks of every key above (and the reading and watch names).
  static const Map<String, String> en = {
    dnTitle: 'Visit notes: {name}',
    dnSpeakingIn: 'Speaking in',
    dnEnglish: 'English / Hinglish',
    dnStop: 'Stop',
    dnDictate: 'Dictate notes',
    dnListening: 'Listening… tap again when you are done.',
    dnAllowMic: 'Allow the microphone to dictate.',
    dnTranscribing: 'Turning your words into text…',
    dnNothingRecorded: 'Nothing was recorded.',
    dnNoWords: "Couldn't hear any words. Try again closer to the phone.",
    dnDrafting: 'Swastu is drafting the note…',
    dnTranscriptLabel: 'Transcript (check it; you can type or correct here)',
    dnDraft: 'Draft the note',
    dnDraftAgain: 'Draft again from the transcript',
    dnSubjective: 'Subjective',
    dnObjective: 'Objective',
    dnAssessment: 'Assessment (your words)',
    dnPlan: 'Plan',
    dnCheckEvery: 'Draft: check every field',
    dnMedsSaid: 'Medicines you said',
    dnDroppedOne:
        '{n} name was not in your dictation (or you said to stop them) and was left out.',
    dnDroppedMany:
        '{n} names were not in your dictation (or you said to stop them) and were left out.',
    dnNoMeds: 'No medicines found in the dictation.',
    dnTranscript: 'Transcript',
    dnCopied: 'Note copied',
    dnCopy: 'Copy note',
    dnOpenRx: 'Open in prescription',
    dnRxNote:
        'The prescription opens pre-filled for you to check, sign and send. Nothing is sent from here.',
    dnYouSaid: 'You said "{spoken}"',
    dnYouSaidMatch: 'You said "{spoken}" · match {percent}%',
    dnPick: 'Pick the formulary item',
    dnDose: 'Dose',
    dnDays: 'Days',
    dnHowOften: 'How often',
    dnOnceDaily: 'Once daily',
    dnTwiceDaily: 'Twice daily',
    dnThriceDaily: 'Thrice daily',
    dnFood: 'Food',
    dnBeforeFood: 'Before food',
    dnAfterFood: 'After food',
    dnWithFood: 'With food',
    dnTimingSaid: 'Timing said: {timing}',
    retry: 'Retry',
    refresh: 'Refresh',
    open: 'Open',
    menu: 'Menu',
    profile: 'Profile',
    dayOne: '{n} day',
    days: '{n} days',
    briefTitle: "SWASTU'S BRIEF",
    briefSince: 'Since last visit',
    briefSinceDate: 'Since last visit ({date})',
    briefSourceModel:
        "Summarised by Swastu from the patient's app. Self-reported; no diagnosis. Confirm in consultation.",
    briefSourceRecords:
        "From the patient's Swastu records. Self-reported; confirm in consultation.",
    briefNotesTitle: "Patient's notes for this visit",
    briefNotesNote:
        "In the patient's own words, from their app. Not checked by anyone.",
    briefSeen: 'seen',
    briefIntakeTitle: 'Before-visit answers (Swastu intake)',
    briefIntakeReported: 'Patient reported (their own words)',
    briefIntakeSkipped: 'Skipped',
    briefIntakeNotes: 'Swastu notes',
    briefIntakeAi: 'AI-prepared, check with the patient. Not a diagnosis.',
    briefIntakeMeta: 'Confirmed by the patient on {day} for this booking',
    adhTitle:
        "Doses and check-ins since the last visit",
    adhDoses:
        "Doses taken: {taken} of {due} on {days} recorded days",
    adhMissed:
        "{missed} missed, {skipped} skipped",
    adhWhatsapp:
        "Marked taken by WhatsApp reply: {n}",
    adhCheckins:
        "Check-in days: {n} of {total}",
    adhNone:
        "No dose record from the patient's app yet",
    adhNoRecord:
        "no record",
    adhCheckedIn:
        "checked in",
    adhRecent:
        "Last 14 days",
    adhDosesHidden:
        "Dose numbers are not shown: the patient has no setting yet to share their dose record with you.",
    adhNote:
        "Numbers the patient's app recorded. A day with no record is not a missed day. For your review with the patient; not a diagnosis.",
    briefMarking: 'Marking…',
    briefMarkSeen: 'Mark seen',
    briefMedsTitle: 'Other medicines and medicine check',
    briefAlsoTakes: 'Also takes: {list}',
    briefHigh: 'High',
    briefModerate: 'Moderate',
    briefSameIngredient: '(same ingredient)',
    briefReviewedTag: 'reviewed',
    briefFlagsNote:
        "Flagged by the patient's app from a curated rules list (draft, under review); not a diagnosis. "
            'The patient was told only to check with you before taking them together.',
    briefMarkReviewed: 'Mark reviewed',
    briefReviewedNote:
        'Reviewed. The patient sees "Your doctor reviewed this".',
    queueTitle: 'Patients who may need you',
    queueEmpty: 'No signals from Swastu for your patients in the last 14 days.',
    queueContact: 'Message/Call',
    pvTitle: 'Swastu pre-visit summary',
    pvEmpty: "The patient hasn't shared any details for this visit yet.",
    pvFrom:
        'From what the patient shared before the visit. AI-written: check it with the patient.',
    pvSummary: 'Summary',
    pvNothing: 'Nothing to summarise yet.',
    pvFailed: "Swastu couldn't prepare the summary. Try again in a minute.",
    pvPreparing: 'Preparing…',
    pvPrepare: 'Prepare summary',
    rdTitle: 'Readings from Swastu',
    rdNote: 'What the patient told Swastu at home, and values Swastu read from a lab report photo '
        'that the patient checked (the report itself is in their documents). Self-reported: '
        'confirm before relying on it.',
    rdFailed: "Couldn't load the readings just now.",
    rdLabReport: 'lab report',
    rdWatchTitle: "From the patient's watch, 7-day average",
    rdWatchNote:
        "Read from Health Connect with the patient's permission (sleep includes check-ins).",
    rdPerDay: '{n}/day',
    rdTrendFrom: '{trend} from {before}',
    rdManasTitle: 'Mood and weekly check (shared by the patient)',
    rdMood: 'Mood {avg} / 5, 7-day average',
    rdCutOff: 'At or above the usual cut-off (3): worth a gentle conversation.',
    rdManasNote:
        "Self-reported in Swastu with the patient's consent. Screening scores, not a diagnosis; "
            'mood is 1 (very low) to 5 (great).',
    rdLatelyBalance: 'Lately: in balance',
    rdLatelyRaised: 'Lately: {dosha} raised',
    rdQuestionnaire:
        'Patient questionnaire, {date}. Please confirm in consultation.',
    spTitle: "Visit notes for Swastu",
    spAiDraft: "AI draft from Swastu. Check and edit it; nothing reaches Swastu until you approve it.",
    spStart: "Start from Swastu's summary",
    spSources: "Sources",
    spSrcBrief: "Swastu brief since {date}",
    spSrcNotes: "Patient's notes for the visit ({dates})",
    spSrcMemory: "What the patient told Swastu ({dates})",
    spMemoryOff: "The patient has Swastu memory off, so nothing from it is used.",
    spSummaryHead: "Summary since {date} (Swastu AI draft, checked by the doctor):",
    spToldHead: "The patient told Swastu:",
    spQuestionsHead: "Questions the patient wants to ask:",
    spPlanHead: "Plan:",
    spTextLabel: "Notes and plan Swastu will follow",
    spValidUntil: "Valid until {date}",
    spChangeDate: "Change date",
    spReviewed: "I have reviewed this text. Swastu will follow only this plan until the date above.",
    spSaveDraft: "Save draft",
    spApprove: "Approve and send to Swastu",
    spApproveConfirm: "Swastu will follow this plan for this patient until {date}. It replaces the previous plan.",
    spReject: "Reject draft",
    spRejectConfirm: "Reject this draft? Its text will not be kept.",
    spCancel: "Cancel",
    spConfirm: "Confirm",
    spCurrent: "Approved plan (version {v}) from {doctor} on {date}, valid until {until}",
    spSyncSent: "Swastu has this plan.",
    spSyncFailed: "Not yet stored in Swastu; Swastu reads it from our server meanwhile.",
    spSyncNoApp: "The patient isn't signed in to the AyurEze app, so Swastu can't use this plan yet.",
    spResend: "Send to Swastu again",
    spNotYours: "Only the patient's own doctor can see this.",
    spChanged: "The draft changed since you reviewed it. Review it again.",
    spFailed: "Couldn't do that just now. Try again.",
    spEmpty: "Write the notes and plan first.",
    spSaved: "Draft saved. Swastu doesn't see it.",
    spApproved: "Approved. Swastu will follow this plan.",
    spRejected: "Draft rejected. Its text was not kept.",
    spPatientReported: "Patient reported (their own words; not part of the plan Swastu follows)",
    'copilot_r_weight': 'Weight',
    'copilot_r_sugar': 'Blood sugar',
    'copilot_r_bp': 'Blood pressure',
    'copilot_r_hba1c': 'HbA1c',
    'copilot_r_cholesterol': 'Cholesterol',
    'copilot_r_sleep': 'Sleep',
    'copilot_r_prakriti': 'Prakriti (self-assessed)',
    'copilot_r_sugar_fasting': 'Fasting blood sugar',
    'copilot_r_ldl': 'LDL cholesterol',
    'copilot_r_hdl': 'HDL cholesterol',
    'copilot_r_triglycerides': 'Triglycerides',
    'copilot_r_tsh': 'TSH',
    'copilot_r_hb': 'Haemoglobin',
    'copilot_r_creatinine': 'Creatinine',
    'copilot_r_vitamin_d': 'Vitamin D',
    'copilot_r_b12': 'Vitamin B12',
    'copilot_r_uric_acid': 'Uric acid',
    'copilot_r_mood': 'Mood (patient, 1-5)',
    'copilot_r_phq2': 'PHQ-2 screen',
    'copilot_r_gad2': 'GAD-2 screen',
    'copilot_w_steps': 'Steps',
    'copilot_w_sleep': 'Sleep',
    'copilot_w_resting_hr': 'Resting HR',
  };

  static String fallback(String key) => en[key] ?? key;

  /// The app-language text of each key, English where there is none.
  static CopilotTr of(BuildContext context) =>
      (key) => tr(context, key, fallback(key));

  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  /// [text] with each `{name}` replaced by `values[name]` in one pass (a
  /// value containing braces is never filled in again).
  static String fill(String text, Map<String, Object?> values) =>
      text.replaceAllMapped(_placeholder, (m) {
        final name = m[1]!;
        return values.containsKey(name) ? '${values[name] ?? ''}' : m[0]!;
      });

  /// "{n} day" / "{n} days".
  static String dayCount(int n, [CopilotTr t = fallback]) =>
      fill(t(n == 1 ? dayOne : days), {'n': n});
}
