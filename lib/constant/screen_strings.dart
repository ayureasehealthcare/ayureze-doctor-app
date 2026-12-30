import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Localisation keys of the older screens (Settings, Astra AI chat, Clinical
/// Profile sign-up, Medical Registry) and the programme card, with the
/// English they fall back to. `{name}` placeholders are filled with
/// [CopilotStrings.fill] after translation.
///
/// Not translated, on purpose: Astra's replies, server error messages
/// (`msg`), doctor and programme names, and the values sent to the server
/// (gender stays "Male" etc.; only its labels are translated).
abstract class ScreenStrings {
  // Programme card
  static const String pcScore = 'scr_pc_score';
  static const String pcScoreSince = 'scr_pc_score_since';
  static const String pcReviewDue = 'scr_pc_review_due';
  static const String pcNote = 'scr_pc_note';
  static const String pcWeek = 'scr_pc_week';
  static const String pcMaintain = 'scr_pc_maintain';
  static const String pcFinished = 'scr_pc_finished';

  // Medical Registry
  static const String drTitle = 'scr_dr_title';
  static const String drSearch = 'scr_dr_search';
  static const String drUnknown = 'scr_dr_unknown';
  static const String drGeneral = 'scr_dr_general';

  // Settings
  static const String stDarkOn = 'scr_st_dark_on';
  static const String stDarkOff = 'scr_st_dark_off';
  static const String stContact = 'scr_st_contact';
  static const String stContactNoMail = 'scr_st_contact_no_mail';
  static const String stChip = 'scr_st_chip';
  static const String stHeadline = 'scr_st_headline';
  static const String stLead = 'scr_st_lead';
  static const String stDeleteTitle = 'scr_st_delete_title';
  static const String stDeleteBody = 'scr_st_delete_body';
  static const String stCancel = 'scr_st_cancel';
  static const String stDelete = 'scr_st_delete';
  static const String stDeleteSent = 'scr_st_delete_sent';
  static const String stDeleteDone = 'scr_st_delete_done';
  static const String stDeleteFailed = 'scr_st_delete_failed';
  static const String stDelReqTitle = 'scr_st_delreq_title';
  static const String stDelReqBody = 'scr_st_delreq_body';
  static const String stDelReqHint = 'scr_st_delreq_hint';
  static const String stDelReqSend = 'scr_st_delreq_send';
  static const String stDelReqOpened = 'scr_st_delreq_opened';
  static const String stDelReqNoMail = 'scr_st_delreq_no_mail';
  static const String stDelReqFiled = 'scr_st_delreq_filed';
  static const String stLegalFailed = 'scr_st_legal_failed';

  // Patient page: confirm before changing an appointment's status
  static const String piApproveTitle = 'scr_pi_approve_title';
  static const String piApproveBody = 'scr_pi_approve_body';
  static const String piCancelTitle = 'scr_pi_cancel_title';
  static const String piCancelBody = 'scr_pi_cancel_body';
  static const String piCompleteTitle = 'scr_pi_complete_title';
  static const String piCompleteBody = 'scr_pi_complete_body';
  static const String piBack = 'scr_pi_back';

  // Drawer
  static const String dwProfileDone = 'scr_dw_profile_done';
  static const String dwProfileTodo = 'scr_dw_profile_todo';

  // Astra AI chat
  static const String axActive = 'scr_ax_active';
  static const String axOffline = 'scr_ax_offline';
  static const String axHello = 'scr_ax_hello';
  static const String axProcessingVoice = 'scr_ax_processing_voice';
  static const String axNoReply = 'scr_ax_no_reply';
  static const String axConnection = 'scr_ax_connection';
  static const String axSession = 'scr_ax_session';
  static const String axServer = 'scr_ax_server';
  static const String axSlow = 'scr_ax_slow';
  static const String axRecordError = 'scr_ax_record_error';
  static const String axTitle = 'scr_ax_title';
  static const String axThinking = 'scr_ax_thinking';
  static const String axHint = 'scr_ax_hint';
  static const String axDraftBanner = 'scr_ax_draft_banner';
  static const String axDraftLabel = 'scr_ax_draft_label';
  static const String axFailed = 'scr_ax_failed';
  static const String axNoHear = 'scr_ax_no_hear';

  // Clinical Profile (sign-up and edit)
  static const String rgFillAll = 'scr_rg_fill_all';
  static const String rgBothDocs = 'scr_rg_both_docs';
  static const String rgDob = 'scr_rg_dob';
  static const String rgFailed = 'scr_rg_failed';
  static const String rgUnexpected = 'scr_rg_unexpected';
  static const String rgUpdated = 'scr_rg_updated';
  static const String rgUpdateFailed = 'scr_rg_update_failed';
  static const String rgProfileFailed = 'scr_rg_profile_failed';
  static const String rgError = 'scr_rg_error';
  static const String rgTitle = 'scr_rg_title';
  static const String rgPersonal = 'scr_rg_personal';
  static const String rgFullName = 'scr_rg_full_name';
  static const String rgEmail = 'scr_rg_email';
  static const String rgPhone = 'scr_rg_phone';
  static const String rgGender = 'scr_rg_gender';
  static const String rgDobLabel = 'scr_rg_dob_label';
  static const String rgCredentials = 'scr_rg_credentials';
  static const String rgLicence = 'scr_rg_licence';
  static const String rgEducation = 'scr_rg_education';
  static const String rgExperience = 'scr_rg_experience';
  static const String rgRates = 'scr_rg_rates';
  static const String rgAudioFee = 'scr_rg_audio_fee';
  static const String rgVideoFee = 'scr_rg_video_fee';
  static const String rgPractice = 'scr_rg_practice';
  static const String rgLanguages = 'scr_rg_languages';
  static const String rgBio = 'scr_rg_bio';
  static const String rgDocs = 'scr_rg_docs';
  static const String rgCertificate = 'scr_rg_certificate';
  static const String rgUploadCertificate = 'scr_rg_upload_certificate';
  static const String rgIdProof = 'scr_rg_id_proof';
  static const String rgUploadId = 'scr_rg_upload_id';
  static const String rgComplete = 'scr_rg_complete';
  static const String rgSave = 'scr_rg_save';
  static const String rgTapToSelect = 'scr_rg_tap_to_select';
  static const String rgSelect = 'scr_rg_select';
  static const String rgRequired = 'scr_rg_required';
  static const String rgName = 'scr_rg_name';
  static const String rgEmailShort = 'scr_rg_email_short';
  static const String rgDobShort = 'scr_rg_dob_short';
  static const String rgNotSelected = 'scr_rg_not_selected';
  static const String genderOther = 'gender_other';

  // Home follow-ups, patient page, sign-in
  static const String callName = 'scr_call_name';
  static const String messageName = 'scr_message_name';
  static const String intakeFailed = 'scr_intake_failed';
  static const String callEnded = 'scr_call_ended';
  static const String dictateNotes = 'scr_dictate_notes';
  static const String google = 'scr_google';
  static const String profileNotSaved = 'scr_profile_not_saved';

  static const Map<String, String> en = {
    'scr_pc_score': 'Swastu Score {score}',
    'scr_pc_score_since': 'Swastu Score {score} (week {week}: {first})',
    'scr_pc_review_due': 'Day-{day} review is due.',
    'scr_pc_note':
        "Lifestyle programme in the patient's app (habits, weekly measures). Self-reported; no medicines.",
    'scr_pc_week': 'Week {week} of {total}',
    'scr_pc_maintain': 'Finished · maintain mode',
    'scr_pc_finished': 'Finished',
    'scr_dr_title': 'Medical Registry',
    'scr_dr_search': 'Search Doctors...',
    'scr_dr_unknown': 'Unknown',
    'scr_dr_general': 'General',
    'scr_st_dark_on': 'Dark mode: ON',
    'scr_st_dark_off': 'Dark mode: OFF',
    'scr_st_contact': 'Contact Support',
    'scr_st_contact_no_mail':
        'No email app found. Write to support@ayureze.in for help.',
    'scr_st_chip': 'Workspace controls',
    'scr_st_headline': 'Tune how your AyurEze desk behaves day to day.',
    'scr_st_lead':
        'Appearance, patient call controls, account security, and support live here.',
    'scr_st_delete_title': 'Delete Account?',
    'scr_st_delete_body':
        'This action is permanent and cannot be undone. All your data will be removed from our servers.',
    'scr_st_cancel': 'Cancel',
    'scr_st_delete': 'Delete',
    'scr_st_delete_sent': 'Request submitted to admin',
    'scr_st_delete_done': 'Your account has been deleted.',
    'scr_st_delete_failed': "Couldn't delete your account. Please try again.",
    'scr_st_delreq_title':
        "Request account deletion",
    'scr_st_delreq_body':
        "Doctor accounts are closed by the AyurEze team, so your patients' consultations and records can be handed over safely. Type DELETE below to send the request. The team will confirm by email before anything is removed.",
    'scr_st_delreq_hint':
        "Type DELETE to confirm",
    'scr_st_delreq_send':
        "Send deletion request",
    'scr_st_delreq_opened':
        "Your email app has the request ready. Send it to finish.",
    'scr_st_delreq_no_mail':
        "No email app found. Write to support@ayureze.in to request account deletion.",
    'scr_st_delreq_filed':
        "Your deletion request is with the AyurEze team. They will confirm by email before anything is removed.",
    'scr_pi_approve_title': 'Approve this appointment?',
    'scr_pi_approve_body': 'The patient will see it as confirmed.',
    'scr_pi_cancel_title': 'Cancel this appointment?',
    'scr_pi_cancel_body':
        "The patient will see it as cancelled. This can't be undone.",
    'scr_pi_complete_title': 'Mark this appointment as completed?',
    'scr_pi_complete_body':
        "Do this once the consultation is over. This can't be undone.",
    'scr_pi_back': 'Go back',
    'scr_dw_profile_done': 'Profile complete',
    'scr_dw_profile_todo': 'Profile incomplete',
    'scr_ax_active': 'Always Active',
    'scr_ax_offline': 'Brain Offline',
    'scr_ax_hello':
        "Hello Doctor! I'm Astra, your clinical drafting assistant. How can I help you today?",
    'scr_ax_processing_voice': 'Processing voice recording...',
    'scr_ax_no_reply': "I apologize, I couldn't process that request.",
    'scr_ax_connection': 'Connection failed: {error}. Please check internet.',
    'scr_ax_session': 'Session expired. Please re-login.',
    'scr_ax_server': 'Astra server error. Please try again in a few moments.',
    'scr_ax_slow': 'Astra server taking too long to respond. Please try again.',
    'scr_ax_record_error': 'Recording error: {error}',
    'scr_ax_title': 'Astra AI Assistant',
    'scr_ax_thinking': 'Astra is thinking...',
    'scr_ax_hint': 'Type or hold mic to dictate...',
    'scr_ax_draft_banner': 'AI draft — verify before clinical use',
    'scr_ax_draft_label': 'AI draft',
    'scr_ax_failed': "Couldn't reach Astra. Check your connection and try again.",
    'scr_ax_no_hear': "Couldn't hear that, try again",
    'scr_rg_fill_all': 'Please fill all required fields',
    'scr_rg_both_docs': 'Both Medical Certificate and ID Proof are required',
    'scr_rg_dob': 'DOB must be in dd-MM-yyyy or yyyy-MM-dd format',
    'scr_rg_failed': 'Registration failed',
    'scr_rg_unexpected': 'An unexpected error occurred: {error}',
    'scr_rg_updated': 'Clinical Profile Updated',
    'scr_rg_update_failed': 'Update failed',
    'scr_rg_profile_failed': 'Profile update failed',
    'scr_rg_error': 'An error occurred: {error}',
    'scr_rg_title': 'Clinical Profile',
    'scr_rg_personal': 'Personal Information',
    'scr_rg_full_name': 'Full Name',
    'scr_rg_email': 'Email Address',
    'scr_rg_phone': 'Phone Number',
    'scr_rg_gender': 'Gender',
    'scr_rg_dob_label': 'Date of Birth',
    'scr_rg_credentials': 'Professional Credentials',
    'scr_rg_licence': 'Medical Registration / License Number',
    'scr_rg_education': 'Medical Education (e.g. BAMS, MD)',
    'scr_rg_experience': 'Years of Experience',
    'scr_rg_rates': 'Consultation Rates',
    'scr_rg_audio_fee': 'Audio call fee (₹)',
    'scr_rg_video_fee': 'Video call fee (₹)',
    'scr_rg_practice': 'Practice Details',
    'scr_rg_languages': 'Languages Spoken (e.g. English, Hindi)',
    'scr_rg_bio': 'Professional Bio / Description',
    'scr_rg_docs': 'Verification Documents',
    'scr_rg_certificate': 'Medical Degree / Certificate',
    'scr_rg_upload_certificate': 'Upload Medical Certificate',
    'scr_rg_id_proof': 'Identification Proof (Aadhar / PAN / DL)',
    'scr_rg_upload_id': 'Upload ID Proof',
    'scr_rg_complete': 'Complete Registration',
    'scr_rg_save': 'Save Profile Details',
    'scr_rg_tap_to_select': 'Tap to select image/PDF',
    'scr_rg_select': 'Select',
    'scr_rg_required': 'Required',
    'scr_rg_name': 'Name',
    'scr_rg_email_short': 'Email',
    'scr_rg_dob_short': 'DOB',
    'scr_rg_not_selected': 'Not selected',
    'gender_other': 'Other',
    'scr_call_name': 'Call {name}',
    'scr_message_name': 'Message {name}',
    'scr_intake_failed': "Couldn't load the patient's health intake.",
    'scr_call_ended': 'Call ended. Dictate the visit notes now?',
    'scr_dictate_notes': 'Dictate notes',
    'scr_google': 'Sign in with Google',
    'scr_profile_not_saved': "Your profile wasn't saved. Please try again.",
    'scr_st_legal_failed':
        "Couldn't open this page. Check your internet and try again.",
  };

  static String fallback(String key) => en[key] ?? key;

  /// The app-language text of each key, English where there is none.
  static CopilotTr of(BuildContext context) =>
      (key) => tr(context, key, fallback(key));

  /// "Week 5 of 13", "Finished · maintain mode", "Finished".
  static String programmeProgress(String status, int week, int total,
          [CopilotTr t = fallback]) =>
      switch (status) {
        'active' =>
          CopilotStrings.fill(t(pcWeek), {'week': week, 'total': total}),
        'maintain' => t(pcMaintain),
        _ => t(pcFinished),
      };
}
