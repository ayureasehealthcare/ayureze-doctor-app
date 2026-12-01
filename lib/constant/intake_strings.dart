import 'package:doctro/localization/localization_constant.dart';
import 'package:flutter/widgets.dart';

/// Localisation keys of the patient's Astra intake card
/// (lib/widgets/astra_fill_display.dart), with the English fallbacks.
abstract class IntakeStrings {
  static const Map<String, String> en = {
    'intake_loading': "Loading patient's health intake...",
    'intake_none':
        "No health intake data available. Patient hasn't filled Astra form yet.",
    'intake_title': "Astra AI Health Intake",
    'intake_submitted': "Submitted by patient",
    'intake_severity_score': "Severity: {n}/10",
    'intake_primary': "Primary Complaint",
    'intake_pattern': "Pattern & Severity",
    'intake_severity': "Severity: {v}",
    'intake_timing': "Timing: {v}",
    'intake_duration': "Duration",
    'intake_lifestyle': "Lifestyle & Ashtavidha Pariksha",
    'intake_sleep': "Sleep: {v}",
    'intake_appetite': "Appetite: {v}",
    'intake_bowel': "Bowel: {v}",
    'intake_urine': "Urine: {v}",
    'intake_history': "Medical History",
    'intake_diabetes': "Diabetes",
    'intake_thyroid': "Thyroid",
    'intake_bp': "Blood Pressure",
    'intake_details': "Details: {v}",
    'intake_previous': "Previous Treatment",
    'intake_current_meds': "Current Medications",
    'intake_vitals': "Vitals",
    'intake_surgery': "Surgery: {v}",
    'intake_summary': "Astra AI Summary",
    'intake_symptoms': "Symptoms: {v}",
  };

  /// [key] in the app's language, `{name}` placeholders filled from [args].
  static String t(BuildContext context, String key,
      [Map<String, String> args = const {}]) {
    var s = tr(context, key, en[key] ?? key);
    args.forEach((k, v) => s = s.replaceAll('{$k}', v));
    return s;
  }
}
