import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Localisation keys of the doctor's read-only view of a patient's history
/// (lib/screens/home page/patient_history_screen.dart), with the English
/// fallbacks. Not translated, on purpose: medicine names, doses, diagnoses,
/// document titles and the patient's own words.
abstract class HistoryStrings {
  static const Map<String, String> en = {
    'hist_button': "Patient history",
    'hist_title': "History: {name}",
    'hist_tab_rx': "Prescriptions",
    'hist_tab_docs': "Documents",
    'hist_tab_intake': "Intake",
    'hist_read_only':
        "Read only: what the patient's records show. Nothing here changes them.",
    'hist_no_access': "You can see this patient's history after a visit.",
    'hist_not_found':
        "Nothing to show. If you haven't had a visit with this patient yet, you can see their history after a visit.",
    'hist_failed': "Couldn't load this. Check the connection and retry.",
    'hist_retry': "Retry",
    'hist_rx_none': "No prescriptions yet.",
    'hist_docs_none': "No documents yet.",
    'hist_intake_none': "No intake forms yet.",
    'hist_rx_confirmed': "Confirmed",
    'hist_rx_draft': "Draft: not confirmed, not sent to the patient",
    'hist_rx_ended': "Not in effect ({status})",
    'hist_rx_unconfirmed': "Not confirmed as final ({status})",
    'hist_rx_untitled': "Prescription",
    'hist_rx_by': "By {doctor}",
    'hist_rx_medicines': "Medicines",
    'hist_rx_no_medicines': "No medicines listed.",
    'hist_rx_diagnosis': "Diagnosis",
    'hist_rx_advice': "Advice",
    'hist_rx_follow_up': "Follow-up: {date}",
    'hist_rx_notes': "Notes",
    'hist_doc_open': "Open",
    'hist_doc_unsupported': "This file can't be shown in the app.",
    'hist_intake_patient_words': "Patient reported (their own words)",
    'hist_intake_confirmed': "Confirmed by the patient",
    'hist_intake_unconfirmed': "Not confirmed by the patient",
    'hist_intake_complaint': "Main complaint: {v}",
  };

  /// [key] in the app's language, `{name}` placeholders filled from [args].
  static String t(BuildContext context, String key,
      [Map<String, String> args = const {}]) {
    var s = tr(context, key, en[key] ?? key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }
}
