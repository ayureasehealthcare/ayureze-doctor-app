/// Localisation keys of the care plan screens (lib/localization/language/*.json).
abstract class CarePlanStrings {
  static const String button = 'info_care_plan';
  static const String title = 'care_plan_title';
  static const String afterRx = 'care_plan_after_rx';
  static const String draftSaved = 'care_plan_draft_saved';
  static const String approved = 'care_plan_approved';
  static const String withdrawn = 'care_plan_withdrawn';
  static const String writeNew = 'care_plan_new';
  static const String edit = 'care_plan_edit';
  static const String current = 'care_plan_current';
  static const String none = 'care_plan_none';
  static const String version = 'care_plan_version';
  static const String withdraw = 'care_plan_withdraw';
  static const String starts = 'care_plan_starts';
  static const String conflicts = 'care_plan_conflicts';
  static const String conflictsNote = 'care_plan_conflicts_note';
  static const String updatePlan = 'care_plan_update_plan';
  static const String reviewedNotResolved =
      'care_plan_reviewed_not_resolved';
  static const String reviewed = 'care_plan_reviewed';
  static const String conflictsConfirmTitle = 'care_plan_conflicts_confirm_title';
  static const String conflictsConfirmBody = 'care_plan_conflicts_confirm_body';
  static const String conflictsReviewedDone = 'care_plan_conflicts_reviewed_done';
  static const String draft = 'care_plan_draft';
  static const String aiDraft = 'care_plan_ai_draft';
  static const String instructions = 'care_plan_instructions';
  static const String medicines = 'care_plan_medicines';
  static const String addMedicine = 'care_plan_add_medicine';
  static const String pathya = 'care_plan_pathya';
  static const String apathya = 'care_plan_apathya';
  static const String activity = 'care_plan_activity';
  static const String monitoring = 'care_plan_monitoring';
  static const String warning = 'care_plan_warning';
  static const String from = 'care_plan_from';
  static const String until = 'care_plan_until';
  static const String followUp = 'care_plan_follow_up';
  static const String save = 'care_plan_save';
  static const String review = 'care_plan_review';
  static const String medName = 'care_plan_med_name';
  static const String medDose = 'care_plan_med_dose';
  static const String medFrequency = 'care_plan_med_frequency';
  static const String medTiming = 'care_plan_med_timing';
  static const String medAnupana = 'care_plan_med_anupana';
  static const String medDays = 'care_plan_med_days';
  static const String remove = 'care_plan_remove';
  static const String history = 'care_plan_history';
  static const String approveTitle = 'care_plan_approve_title';
  static const String confirmAi = 'care_plan_confirm_ai';
  static const String confirm = 'care_plan_confirm';
  static const String cancel = 'care_plan_cancel';
  static const String approve = 'care_plan_approve';
  static const String withdrawTitle = 'care_plan_withdraw_title';
  static const String withdrawReason = 'care_plan_withdraw_reason';
  static const String conflictLine = 'care_plan_conflict_line';
  static const String lineAnupana = 'care_plan_line_anupana';
  static const String lineDays = 'care_plan_line_days';
  static const String linePathya = 'care_plan_line_pathya';
  static const String lineApathya = 'care_plan_line_apathya';
  static const String lineActivity = 'care_plan_line_activity';
  static const String lineMonitor = 'care_plan_line_monitor';
  static const String lineWarning = 'care_plan_line_warning';

  /// The keys of the care plan's problem() messages (shown as they are
  /// when a message has no key).
  static const Map<String, String> problems = {
    'The plan is empty.': 'care_plan_p_empty',
    'Each medicine needs a name.': 'care_plan_p_med_name',
    'A medicine is in the plan twice.': 'care_plan_p_med_twice',
    'The last day is before the first day.': 'care_plan_p_dates',
    'A plan runs at most 365 days.': 'care_plan_p_too_long',
    'The follow-up date must be on or after the first day.':
        'care_plan_p_follow_up',
  };
}
