import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Looks up the text of an `rx_` key: the app language in the screens,
/// [RxStrings.fallback] (English) elsewhere and in tests.
typedef RxTr = String Function(String key);

/// Localisation keys of Smart Prescribe (lib/localization/language/*.json),
/// with the English the screens fall back to. Texts with `{name}`
/// placeholders are filled with [RxStrings.fill] after translation.
///
/// Not translated, on purpose: what goes to Astra and onto the PDF (the
/// "Route: … Anupana: …" medicine instructions, "Instructions / Pathya
/// (follow) / Apathya (avoid) / Follow-up" advice, the stored frequency,
/// food timing and route values) and Astra's own error texts.
abstract class RxStrings {
  // Screen
  static const String title = 'rx_title';
  static const String loadPatientFailed = 'rx_load_patient_failed';
  static const String editDosageTitle = 'rx_edit_dosage_title';
  static const String dosageLabel = 'rx_dosage_label';
  static const String frequencyHint = 'rx_frequency_hint';
  static const String foodHint = 'rx_food_hint';
  static const String durationLabel = 'rx_duration_label';
  static const String routeHint = 'rx_route_hint';
  static const String anupanaLabel = 'rx_anupana_label';
  static const String medInstructionsLabel = 'rx_med_instructions_label';
  static const String cancel = 'rx_cancel';
  static const String save = 'rx_save';
  static const String needOneMedicine = 'rx_need_one_medicine';
  static const String checkAiMedicine = 'rx_check_ai_medicine';
  static const String fillInFor = 'rx_fill_in_for';
  static const String aMedicine = 'rx_a_medicine';
  static const String fillIn = 'rx_fill_in';
  static const String needSignature = 'rx_need_signature';
  static const String notConfirmed = 'rx_not_confirmed';
  static const String unknownTitle = 'rx_unknown_title';
  static const String unknownBody = 'rx_unknown_body';
  static const String checkStatus = 'rx_check_status';
  static const String sendAgain = 'rx_send_again';
  static const String openSendTitle = 'rx_open_send_title';
  static const String openSendBody = 'rx_open_send_body';
  static const String statusButton = 'rx_status_button';
  static const String diagnosis = 'rx_diagnosis';
  static const String aiDiagnosisHelper = 'rx_ai_diagnosis_helper';
  static const String medicines = 'rx_medicines';
  static const String notInShop = 'rx_not_in_shop';
  static const String unknownMedicine = 'rx_unknown_medicine';
  static const String medSummary = 'rx_med_summary';
  static const String medRoute = 'rx_med_route';
  static const String aiRow = 'rx_ai_row';
  static const String needed = 'rx_needed';
  static const String editDosage = 'rx_edit_dosage';
  static const String qty = 'rx_qty';
  static const String addMedicine = 'rx_add_medicine';
  static const String clearSignature = 'rx_clear_signature';
  static const String submit = 'rx_submit';
  static const String instructionsLabel = 'rx_instructions_label';
  static const String pathyaLabel = 'rx_pathya_label';
  static const String apathyaLabel = 'rx_apathya_label';
  static const String followUpNotNeeded = 'rx_follow_up_not_needed';
  static const String followUpNotSet = 'rx_follow_up_not_set';
  static const String followUpOn = 'rx_follow_up_on';
  static const String pickDate = 'rx_pick_date';
  static const String noFollowUp = 'rx_no_follow_up';
  static const String signatureTitle = 'rx_signature_title';

  // Choices: the stored value stays English, only the label is translated.
  static const String routeOral = 'rx_route_oral';
  static const String routeExternal = 'rx_route_external';
  static const String routeNasal = 'rx_route_nasal';
  static const String routeEye = 'rx_route_eye';
  static const String routeEar = 'rx_route_ear';
  static const String routeRectal = 'rx_route_rectal';
  static const String routeGargle = 'rx_route_gargle';
  static const String freqOnce = 'rx_freq_once_daily';
  static const String freqTwice = 'rx_freq_twice_daily';
  static const String freqThrice = 'rx_freq_thrice_daily';
  static const String foodBefore = 'rx_food_before';
  static const String foodAfter = 'rx_food_after';
  static const String foodWith = 'rx_food_with';

  // What is still missing
  static const String missMedicine = 'rx_miss_medicine';
  static const String missDose = 'rx_miss_dose';
  static const String missHowOften = 'rx_miss_how_often';
  static const String missDuration = 'rx_miss_duration';
  static const String missFood = 'rx_miss_food';
  static const String missRoute = 'rx_miss_route';
  static const String missAnupana = 'rx_miss_anupana';
  static const String missDiagnosis = 'rx_miss_diagnosis';
  static const String missInstructions = 'rx_miss_instructions';
  static const String missPathya = 'rx_miss_pathya';
  static const String missApathya = 'rx_miss_apathya';
  static const String missFollowUp = 'rx_miss_follow_up';
  static const String neededNote = 'rx_needed_note';
  static const String sectionAdvice = 'rx_section_advice';
  static const String sectionFollowUp = 'rx_section_follow_up';

  // Review and confirm
  static const String reviewPatient = 'rx_review_patient';
  static const String reviewDiagnosis = 'rx_review_diagnosis';
  static const String reviewDiagnosisAi = 'rx_review_diagnosis_ai';
  static const String reviewMedicine = 'rx_review_medicine';
  static const String reviewTitle = 'rx_review_title';
  static const String reviewTick = 'rx_review_tick';
  static const String reviewTickAi = 'rx_review_tick_ai';
  static const String reviewNote = 'rx_review_note';
  static const String reviewBack = 'rx_review_back';
  static const String reviewConfirm = 'rx_review_confirm';

  // Medicine search
  static const String searchTitle = 'rx_search_title';
  static const String syncShopify = 'rx_sync_shopify';
  static const String searchHint = 'rx_search_hint';
  static const String loadMedicinesFailed = 'rx_load_medicines_failed';
  static const String syncDone = 'rx_sync_done';
  static const String syncFailed = 'rx_sync_failed';
  static const String searchFailed = 'rx_search_failed';

  // Sending errors (the app's own; Astra's texts pass through as they are)
  static const String errNotEnabled = 'rx_err_not_enabled';
  static const String errSession = 'rx_err_session';
  static const String errUnreachable = 'rx_err_unreachable';
  static const String errFailed = 'rx_err_failed';
  static const String errBusy = 'rx_err_busy';
  static const String errNoId = 'rx_err_no_id';

  // Delivery status
  static const String stCreated = 'rx_st_created';
  static const String stConfirmed = 'rx_st_confirmed';
  static const String stProcessed = 'rx_st_processed';
  static const String stProcessedWith = 'rx_st_processed_with';
  static const String stReminders = 'rx_st_reminders';
  static const String stOrder = 'rx_st_order';
  static const String stReported = 'rx_st_reported';
  static const String stFailed = 'rx_st_failed';
  static const String stFailedDetail = 'rx_st_failed_detail';
  static const String stUnknown = 'rx_st_unknown';
  static const String stChecking = 'rx_st_checking';
  static const String stPdfNotQueued = 'rx_st_pdf_not_queued';
  static const String stPdfQueued = 'rx_st_pdf_queued';
  static const String stWaDelivered = 'rx_st_wa_delivered';
  static const String stWaRead = 'rx_st_wa_read';
  static const String stWaSent = 'rx_st_wa_sent';
  static const String stWaFailed = 'rx_st_wa_failed';
  static const String stWaFailedDetail = 'rx_st_wa_failed_detail';
  static const String stWaOff = 'rx_st_wa_off';
  static const String stWaNotSetUp = 'rx_st_wa_not_set_up';
  static const String stWaNoNumber = 'rx_st_wa_no_number';
  static const String stWaChecking = 'rx_st_wa_checking';
  static const String stAppOpened = 'rx_st_app_opened';
  static const String stAppReceived = 'rx_st_app_received';
  static const String stAppNotSeen = 'rx_st_app_not_seen';
  static const String sumUnknown = 'rx_sum_unknown';
  static const String sumChecking = 'rx_sum_checking';
  static const String sumSent = 'rx_sum_sent';
  static const String sumWaDelivered = 'rx_sum_wa_delivered';
  static const String sumWaSent = 'rx_sum_wa_sent';
  static const String sumWaFailed = 'rx_sum_wa_failed';
  static const String sumWaNone = 'rx_sum_wa_none';
  static const String sheetTitle = 'rx_sheet_title';
  static const String sheetNoRecord = 'rx_sheet_no_record';
  static const String sheetCheckFailed = 'rx_sheet_check_failed';
  static const String sheetCheckAgain = 'rx_sheet_check_again';
  static const String sheetRetryWa = 'rx_sheet_retry_wa';
  static const String sheetDone = 'rx_sheet_done';

  /// English fallbacks of every key above.
  static const Map<String, String> en = {
    title: 'Prescription for {name}',
    loadPatientFailed: 'Failed to load patient AI view',
    editDosageTitle: 'Edit Dosage',
    dosageLabel: 'Dosage (e.g. 1 tablet)',
    frequencyHint: 'Select frequency',
    foodHint: 'Before or after food',
    durationLabel: 'Duration (days)',
    routeHint: 'Route (how it is taken)',
    anupanaLabel: 'Anupana (e.g. warm water, honey; or None)',
    medInstructionsLabel: 'Instructions for this medicine (optional)',
    cancel: 'Cancel',
    save: 'Save',
    needOneMedicine: 'Please add at least one medicine',
    checkAiMedicine:
        'Check the AI-drafted medicine {name} (tap the pencil, then Save).',
    fillInFor: 'Fill in {list} for {name} (tap the pencil).',
    aMedicine: 'a medicine',
    fillIn: 'Fill in {list}.',
    needSignature: 'Please provide your signature',
    notConfirmed:
        'Review the prescription and confirm it again: it changed since you confirmed it.',
    unknownTitle: 'Was it sent?',
    unknownBody:
        "We couldn't confirm whether the last send finished. Sending again may make a second medicine order and second reminders for the patient. Check its status first, or send again anyway.",
    checkStatus: 'Check status',
    sendAgain: 'Send again',
    openSendTitle: 'A prescription ({id}) is still being checked',
    openSendBody:
        'It may have been sent before the app closed. Check its status before sending it again.',
    statusButton: 'Status',
    diagnosis: 'Diagnosis',
    aiDiagnosisHelper:
        "AI suggestion from the patient's intake: check and edit",
    medicines: 'Medicines',
    notInShop: 'Not available for Auto-Cart',
    unknownMedicine: 'Unknown',
    medSummary: '{dosage} | {frequency} | {days} days',
    medRoute: 'Route: {route} | Anupana: {anupana}',
    aiRow: 'AI draft from your dictation: check it (tap the pencil, then Save)',
    needed: 'Needed: {list}',
    editDosage: 'Edit dosage',
    qty: 'Qty: ',
    addMedicine: 'Add medicine',
    clearSignature: 'Clear signature',
    submit: 'Send prescription (PDF + WhatsApp)',
    instructionsLabel: 'Instructions for the patient',
    pathyaLabel: 'Pathya (diet and habits to follow)',
    apathyaLabel: 'Apathya (what to avoid)',
    followUpNotNeeded: 'Follow-up: not needed',
    followUpNotSet: 'Follow-up date: not set',
    followUpOn: 'Follow-up: {date}',
    pickDate: 'Pick date',
    noFollowUp: 'No follow-up needed',
    signatureTitle: 'Doctor Digital Signature',
    routeOral: 'Oral',
    routeExternal: 'External (on the skin)',
    routeNasal: 'Nasal (Nasya)',
    routeEye: 'Eye (Netra)',
    routeEar: 'Ear (Karna)',
    routeRectal: 'Rectal (Basti)',
    routeGargle: 'Gargle / mouth (Gandusha)',
    freqOnce: 'once daily',
    freqTwice: 'twice daily',
    freqThrice: 'thrice daily',
    foodBefore: 'Before Food',
    foodAfter: 'After Food',
    foodWith: 'With Food',
    missMedicine: 'medicine',
    missDose: 'dose',
    missHowOften: 'how often',
    missDuration: 'duration',
    missFood: 'before/after food',
    missRoute: 'route',
    missAnupana: 'Anupana',
    missDiagnosis: 'diagnosis',
    missInstructions: 'instructions',
    missPathya: 'Pathya (what to follow)',
    missApathya: 'Apathya (what to avoid)',
    missFollowUp: 'follow-up date',
    neededNote:
        "To send, fill in the diagnosis, each medicine's route and Anupana, the instructions, Pathya, Apathya and the follow-up.",
    sectionAdvice: 'Advice for the patient',
    sectionFollowUp: 'Follow-up',
    reviewPatient: 'Patient: {name}',
    reviewDiagnosis: 'Diagnosis: {diagnosis}',
    reviewDiagnosisAi: 'Diagnosis (AI suggestion, unchanged): {diagnosis}',
    reviewMedicine:
        '{n}. {name}: {dosage}, {frequency}, {timing}, {days} days. {instructions}',
    reviewTitle: 'Review and confirm',
    reviewTick:
        'I have reviewed this prescription for {name} and it is correct.',
    reviewTickAi:
        'I have reviewed this prescription for {name} and it is correct, including the AI-suggested diagnosis.',
    reviewNote:
        'It goes to Astra for the PDF, reminders and order, and the patient is told on WhatsApp. Any change after this needs a new confirmation.',
    reviewBack: 'Back to edit',
    reviewConfirm: 'Confirm and send',
    searchTitle: 'Search Medicines',
    syncShopify: 'Sync Shopify',
    searchHint: 'Type medicine name',
    loadMedicinesFailed: 'Failed to load medicines',
    syncDone: 'Shopify Sync Complete',
    syncFailed: 'Sync failed',
    searchFailed: 'Search failed',
    errNotEnabled:
        "Your account isn't enabled for prescribing yet. Ask the AyurEze admin to enable prescribing for you, then send this again.",
    errSession: 'Doctor session missing. Please login again.',
    errUnreachable: 'Astra server unreachable. Check internet/VPN and retry.',
    errFailed: 'Submission failed. Please try again.',
    errBusy: 'This prescription is already being sent.',
    errNoId: 'Astra did not return a prescription id. Please try again.',
    stCreated: 'Prescription created in Astra ({id})',
    stConfirmed: 'You confirmed it{when}',
    stProcessed: 'Astra processed it{when}',
    stProcessedWith: 'Astra processed it{when}: {list}',
    stReminders: 'reminders set up',
    stOrder: 'medicine order ready for the patient',
    stReported: 'Astra reported: {error}',
    stFailed: "Astra couldn't process it. Send it again.",
    stFailedDetail: "Astra couldn't process it: {detail}. Send it again.",
    stUnknown:
        "No answer from Astra in time. Checking whether it finished; it isn't marked sent.",
    stChecking: 'Checking with Astra…',
    stPdfNotQueued: 'PDF was not queued',
    stPdfQueued:
        'PDF queued for making and e-mail (not proof the patient got it)',
    stWaDelivered: 'Delivered on WhatsApp',
    stWaRead: 'Read on WhatsApp',
    stWaSent: 'Sent to WhatsApp, delivery not confirmed',
    stWaFailed: 'WhatsApp message failed',
    stWaFailedDetail: 'WhatsApp message failed: {detail}',
    stWaOff: 'Patient has WhatsApp messages turned off',
    stWaNotSetUp: "WhatsApp isn't set up on the server",
    stWaNoNumber: 'No phone number to WhatsApp',
    stWaChecking: 'Checking WhatsApp…',
    stAppOpened: 'Patient opened it in the app{when}',
    stAppReceived: "Patient's app received it{when}",
    stAppNotSeen: "Not yet seen in the patient's app",
    sumUnknown:
        "We couldn't confirm the prescription was sent. Check its status before sending again.",
    sumChecking:
        'Prescription confirmed. Checking whether Astra finished sending it.',
    sumSent: 'Prescription sent to Astra. PDF queued; {whatsapp}.',
    sumWaDelivered: 'delivered on WhatsApp',
    sumWaSent: 'sent to WhatsApp, delivery not confirmed',
    sumWaFailed: 'WhatsApp failed (retry in status)',
    sumWaNone: 'WhatsApp not sent',
    sheetTitle: 'Prescription status',
    sheetNoRecord: 'No record of this send yet. Checking again shortly.',
    sheetCheckFailed: "Couldn't check just now. Try again.",
    sheetCheckAgain: 'Check again',
    sheetRetryWa: 'Retry WhatsApp',
    sheetDone: 'Done',
  };

  static String fallback(String key) => en[key] ?? key;

  /// The app-language text of each key, English where there is none.
  static RxTr of(BuildContext context) =>
      (key) => tr(context, key, fallback(key));

  static final RegExp _placeholder = RegExp(r'\{(\w+)\}');

  /// [text] with each `{name}` replaced by `values[name]` in one pass (a
  /// value containing braces is never filled in again).
  static String fill(String text, Map<String, Object?> values) =>
      text.replaceAllMapped(_placeholder, (m) {
        final name = m[1]!;
        return values.containsKey(name) ? '${values[name] ?? ''}' : m[0]!;
      });

  /// The `{placeholders}` in [text], for checking translations.
  static Set<String> placeholders(String text) =>
      {for (final m in _placeholder.allMatches(text)) m[1]!};

  static const Map<String, String> _routes = {
    'Oral': routeOral,
    'External (on the skin)': routeExternal,
    'Nasal (Nasya)': routeNasal,
    'Eye (Netra)': routeEye,
    'Ear (Karna)': routeEar,
    'Rectal (Basti)': routeRectal,
    'Gargle / mouth (Gandusha)': routeGargle,
  };

  static const Map<String, String> _frequencies = {
    'once_daily': freqOnce,
    'twice_daily': freqTwice,
    'thrice_daily': freqThrice,
  };

  static const Map<String, String> _foods = {
    'Before Food': foodBefore,
    'After Food': foodAfter,
    'With Food': foodWith,
  };

  /// The label of a stored route value ('Oral', ...); others as they are.
  static String route(String value, [RxTr t = fallback]) =>
      _routes[value] == null ? value : t(_routes[value]!);

  /// The label of a stored frequency value ('once_daily' → "once daily").
  static String frequency(String value, [RxTr t = fallback]) =>
      _frequencies[value] == null
          ? value.replaceAll('_', ' ')
          : t(_frequencies[value]!);

  /// The label of a stored food timing value ('After Food', ...).
  static String food(String value, [RxTr t = fallback]) =>
      _foods[value] == null ? value : t(_foods[value]!);
}
