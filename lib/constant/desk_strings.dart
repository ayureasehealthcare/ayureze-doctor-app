import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Localisation keys of the desk screens that still had English written in
/// the code (inbox, password, language, hours, payments, sign-in and
/// sign-up, focus areas, reviews, the drawer, chat, the call screen), with
/// the English they fall back to. `{name}` placeholders are filled with
/// [CopilotStrings.fill]; counts use a `_one` key for 1 and the plain key
/// otherwise ([count]).
///
/// Not translated, on purpose: server messages, patient and doctor names,
/// and anything sent to the server.
abstract class DeskStrings {
  // Shared
  static const String cancel = 'dk_cancel';
  static const String continueLabel = 'dk_continue';
  static const String retry = 'dk_retry';
  static const String doctor = 'dk_doctor';
  static const String doctorName = 'dk_doctor_name';

  // Notifications
  static const String ntChip = 'dk_nt_chip';
  static const String ntHeadline = 'dk_nt_headline';
  static const String ntLead = 'dk_nt_lead';
  static const String ntEmpty = 'dk_nt_empty';
  static const String vaChip = 'dk_va_chip';
  static const String vaHeadline = 'dk_va_headline';

  // Change password
  static const String cpChip = 'dk_cp_chip';
  static const String cpHeadline = 'dk_cp_headline';
  static const String cpLead = 'dk_cp_lead';
  static const String cpChanged = 'dk_cp_changed';

  // Change language
  static const String clChip = 'dk_cl_chip';
  static const String clHeadline = 'dk_cl_headline';
  static const String clLead = 'dk_cl_lead';

  // Schedule timings
  static const String scChip = 'dk_sc_chip';
  static const String scHeadline = 'dk_sc_headline';
  static const String scLead = 'dk_sc_lead';

  // Payments
  static const String payChip = 'dk_pay_chip';
  static const String payHeadline = 'dk_pay_headline';
  static const String payLead = 'dk_pay_lead';
  static const String payCompleted = 'dk_pay_completed';

  // Sign-in
  static const String siChip = 'dk_si_chip';
  static const String siLead = 'dk_si_lead';
  static const String siOr = 'dk_si_or';
  static const String siOffline = 'dk_si_offline';
  static const String siGoogleFailed = 'dk_si_google_failed';
  static const String siGoogleError = 'dk_si_google_error';
  static const String siGoogleCancelled = 'dk_si_google_cancelled';
  static const String siNoAccount = 'dk_si_no_account';
  static const String siCreateAccount = 'dk_si_create_account';

  // Sign-up and its success screen
  static const String suSubtitle = 'dk_su_subtitle';
  static const String rsWelcome = 'dk_rs_welcome';
  static const String rsCreated = 'dk_rs_created';
  static const String rsStep1 = 'dk_rs_step1';
  static const String rsAwaiting = 'dk_rs_awaiting';
  static const String rsDoctorId = 'dk_rs_doctor_id';
  static const String rsFullName = 'dk_rs_full_name';
  static const String rsEmail = 'dk_rs_email';
  static const String rsStatus = 'dk_rs_status';
  static const String rsPending = 'dk_rs_pending';

  // Professional registration
  static const String prEmailUsed = 'dk_pr_email_used';
  static const String prWeakPassword = 'dk_pr_weak_password';
  static const String prExistingWrongPassword = 'dk_pr_existing_wrong_password';
  static const String prResetPassword = 'dk_pr_reset_password';
  static const String prBadEmail = 'dk_pr_bad_email';
  static const String prVerifyTitle = 'dk_pr_verify_title';
  static const String prVerifyBody = 'dk_pr_verify_body';

  // Focus areas and languages (and their row on the profile)
  static const String flTitle = 'dk_fl_title';
  static const String flRowSubtitle = 'dk_fl_row_subtitle';
  static const String flIntro = 'dk_fl_intro';
  static const String flFocus = 'dk_fl_focus';
  static const String flConsultIn = 'dk_fl_consult_in';
  static const String flSave = 'dk_fl_save';
  static const String flSaved = 'dk_fl_saved';
  static const String pfVideoFee = 'dk_pf_video_fee';
  static const String pfAudioFee = 'dk_pf_audio_fee';

  // Reviews
  static const String rrChip = 'dk_rr_chip';
  static const String rrFromOne = 'dk_rr_from_one';
  static const String rrFrom = 'dk_rr_from';
  static const String rrEmpty = 'dk_rr_empty';
  static const String rrPatient = 'dk_rr_patient';

  // Appointment history
  static const String ahChip = 'dk_ah_chip';
  static const String ahYours = 'dk_ah_yours';
  static const String ahTotalOne = 'dk_ah_total_one';
  static const String ahTotal = 'dk_ah_total';
  static const String ahUpcomingOne = 'dk_ah_upcoming_one';
  static const String ahUpcoming = 'dk_ah_upcoming';
  static const String ahPastOne = 'dk_ah_past_one';
  static const String ahPast = 'dk_ah_past';
  static const String ahNoUpcoming = 'dk_ah_no_upcoming';
  static const String ahNoPast = 'dk_ah_no_past';
  static const String ahCancelReason = 'dk_ah_cancel_reason';
  static const String ahCancelAuto = 'dk_ah_cancel_auto';
  static const String ptVisitCancelled = 'dk_pt_visit_cancelled';
  static const String ptRxOffCancelled = 'dk_pt_rx_off_cancelled';

  // Home follow-ups
  static const String moreOne = 'dk_more_one';
  static const String more = 'dk_more';

  // Drawer, call screen, settings
  static const String dwDesk = 'dk_dw_desk';
  static const String dwProfileReg = 'dk_dw_profile_reg';
  static const String vcLive = 'dk_vc_live';
  static const String stVideoFailed = 'dk_st_video_failed';

  // Chat
  static const String chLoadFailed = 'dk_ch_load_failed';
  static const String chListFailed = 'dk_ch_list_failed';
  static const String chNotSent = 'dk_ch_not_sent';
  static const String chSending = 'dk_ch_sending';
  static const String chPhotoFailed = 'dk_ch_photo_failed';
  static const String chBack = 'dk_ch_back';
  static const String chEmpty = 'dk_ch_empty';
  static const String chSearch = 'dk_ch_search';
  static const String chNoMatch = 'dk_ch_no_match';
  static const String chNotReady = 'dk_ch_not_ready';

  static const Map<String, String> en = {
    'dk_cancel': 'Cancel',
    'dk_continue': 'Continue',
    'dk_retry': 'Try again',
    'dk_doctor': 'Doctor',
    'dk_doctor_name': 'Dr. {name}',
    'dk_nt_chip': 'Inbox',
    'dk_nt_headline': 'Your patient alerts',
    'dk_nt_lead': 'Appointment updates and patient messages, newest first.',
    'dk_nt_empty': 'No notifications yet.',
    'dk_va_chip': 'All notifications',
    'dk_va_headline': 'Every notification in one list.',
    'dk_cp_chip': 'Security',
    'dk_cp_headline': 'Keep your account safe.',
    'dk_cp_lead': 'Change your password in a few steps.',
    'dk_cp_changed': 'Your password has been changed.',
    'dk_cl_chip': 'Language',
    'dk_cl_headline': 'Choose your app language.',
    'dk_cl_lead': 'The app switches as soon as you pick one.',
    'dk_sc_chip': 'Weekly hours',
    'dk_sc_headline': 'Set your consultation hours.',
    'dk_sc_lead':
        "Add time slots for each day so patients can book when you're available.",
    'dk_pay_chip': 'Payments',
    'dk_pay_headline': 'Your patient payments.',
    'dk_pay_lead': 'Search payments and see what has come in.',
    'dk_pay_completed': 'Completed payment',
    'dk_si_chip': 'For doctors',
    'dk_si_lead': 'Your visits, patients and follow-ups in one place.',
    'dk_si_or': 'Or continue with',
    'dk_si_offline':
        "Couldn't reach AyurEze. Check the internet and try again.",
    'dk_si_google_failed': "Google sign-in didn't finish. Please try again.",
    'dk_si_google_error':
        'Google sign-in failed. Check your internet connection, that Google Play services are installed, and that your Google account is set up on this phone.',
    'dk_si_google_cancelled': 'Google sign-in was cancelled.',
    'dk_si_no_account':
        'No AyurEze doctor account uses this sign-in yet. Create one first.',
    'dk_si_create_account': 'Create account',
    'dk_su_subtitle':
        'Join AyurEze and run your Ayurveda practice in one place.',
    'dk_rs_welcome': 'Welcome, {name}!',
    'dk_rs_created': 'Your doctor account has been created.',
    'dk_rs_step1':
        'Step 1 done. Now verify your phone number to activate your account.',
    'dk_rs_awaiting':
        "Your doctor account is waiting for approval. You can sign in once it's approved.",
    'dk_rs_doctor_id': 'Your doctor ID',
    'dk_rs_full_name': 'Full name',
    'dk_rs_email': 'Email address',
    'dk_rs_status': 'Status',
    'dk_rs_pending': 'Verification pending',
    'dk_pr_email_used':
        'This email already has an account. Please sign in instead.',
    'dk_pr_weak_password':
        'Choose a stronger password (at least 6 characters).',
    'dk_pr_existing_wrong_password':
        'This email already has a sign-in. Enter its password, or reset it.',
    'dk_pr_reset_password': 'Reset password',
    'dk_pr_bad_email': "That email address doesn't look right.",
    'dk_pr_verify_title': 'Verify your email',
    'dk_pr_verify_body':
        'We sent a link to {email}. Open it, then tap Continue.',
    'dk_fl_title': 'Focus areas and languages',
    'dk_fl_row_subtitle': 'Used when Swastu suggests doctors to a patient',
    'dk_fl_intro':
        'After a patient finishes their intake, Swastu suggests two or three doctors: first by the focus areas you pick here, then by the languages you consult in, then by the earliest free time. The patient always chooses.',
    'dk_fl_focus': 'Focus areas (up to {max})',
    'dk_fl_consult_in': 'I consult in',
    'dk_fl_save': 'Save',
    'dk_fl_saved': 'Saved.',
    'dk_pf_video_fee': 'Video call fee',
    'dk_pf_audio_fee': 'Audio call fee',
    'dk_rr_chip': 'Patient reviews',
    'dk_rr_from_one': 'From {n} patient review',
    'dk_rr_from': 'From {n} patient reviews',
    'dk_rr_empty': 'No reviews yet.',
    'dk_rr_patient': 'Patient',
    'dk_ah_chip': 'Appointments',
    'dk_ah_yours': 'Your appointments',
    'dk_ah_total_one': '{n} total appointment',
    'dk_ah_total': '{n} total appointments',
    'dk_ah_upcoming_one': '{n} upcoming',
    'dk_ah_upcoming': '{n} upcoming',
    'dk_ah_past_one': '{n} past',
    'dk_ah_past': '{n} past',
    'dk_ah_no_upcoming': 'No upcoming appointments.',
    'dk_ah_no_past': 'No past appointments.',
    'dk_ah_cancel_reason': 'Reason: {reason}',
    'dk_ah_cancel_auto': 'Cancelled automatically',
    'dk_pt_visit_cancelled': 'Visit cancelled',
    'dk_pt_rx_off_cancelled':
        'This visit was cancelled, so it can’t be prescribed on.',
    'dk_more_one': '+{n} more',
    'dk_more': '+{n} more',
    'dk_dw_desk': 'AyurEze Doctor Desk',
    'dk_dw_profile_reg': 'Profile & registration',
    'dk_vc_live': 'Live consultation',
    'dk_st_video_failed':
        "Couldn't change patient video calls. Please try again.",
    'dk_ch_load_failed':
        "Couldn't load messages. Check your internet and try again.",
    'dk_ch_list_failed':
        "Couldn't load your chats. Check your internet and try again.",
    'dk_ch_not_sent': 'Not sent — tap to retry',
    'dk_ch_sending': 'Sending…',
    'dk_ch_photo_failed': "Couldn't send the photo. Please try again.",
    'dk_ch_back': 'Back',
    'dk_ch_empty':
        'No patient chats yet. Patients who book a visit with you appear here.',
    'dk_ch_search':
        'Search your patients',
    'dk_ch_no_match':
        'None of your patients match that name.',
    'dk_ch_not_ready':
        "This patient hasn't set up chat yet.",
  };

  static String fallback(String key) => en[key] ?? key;

  /// The app-language text of each key, English where there is none.
  static CopilotTr of(BuildContext context) =>
      (key) => tr(context, key, fallback(key));

  /// [one] for 1, [other] otherwise, with `{n}` filled in.
  static String count(int n, String one, String other,
          [CopilotTr t = fallback]) =>
      CopilotStrings.fill(t(n == 1 ? one : other), {'n': n});

  /// "Dr. Meena Rao" from the stored name, whether or not it already
  /// starts with "Dr"; "Doctor" when there is no name.
  static String doctorDisplayName(String? name, [CopilotTr t = fallback]) {
    final cleaned = (name ?? '')
        .replaceAll(RegExp(r'^\s*dr(\.\s*|\s+|$)', caseSensitive: false), '')
        .trim();
    if (cleaned.isEmpty || cleaned == 'N_A') return t(doctor);
    return CopilotStrings.fill(t(doctorName), {'name': cleaned});
  }
}
