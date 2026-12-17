# Doctor app tracker notes

The full tracker lives in the patient repository (docs/IMPLEMENTATION_TRACKER.md there). These are
doctor-app items that need someone outside engineering.

## Needs clinician-fluent translation

The app offers English, Tamil and Hindi only (every key present; `test/locale_coverage_test.dart`).
Malayalam, Telugu, Kannada, Marathi, Bengali, Gujarati, Punjabi and Odia each miss the same 17 keys,
and Arabic has 311 of 972. They return to the picker once complete. Missing keys show in English.

The 17 keys missing from the eight Indic catalogs:
`copilot_brief_intake_title`, `copilot_brief_intake_reported`, `copilot_brief_intake_skipped`,
`copilot_brief_intake_notes`, `copilot_brief_intake_ai`, `copilot_brief_intake_meta`,
`copilot_adh_title`, `copilot_adh_doses`, `copilot_adh_missed`, `copilot_adh_whatsapp`,
`copilot_adh_checkins`, `copilot_adh_none`, `copilot_adh_no_record`, `copilot_adh_checked_in`,
`copilot_adh_recent`, `copilot_adh_note`, `copilot_adh_doses_hidden`.

Clinical (L1) keys whose existing Tamil and Hindi need a clinician-fluent review:
`copilot_sp_approve_confirm`, `copilot_sp_changed`, `copilot_sp_memory_off`,
`copilot_adh_doses_hidden`, `copilot_brief_intake_reported`.

## Pending clinician approval

- Prescription vs care-plan conflict rule (C1): when the two disagree, reminders keep following the
  current care plan until the doctor edits the plan or the prescription. "Mark reviewed" records that
  the doctor saw it and changes nothing. The wording and the rule need clinician sign-off.
- The success check after a prescription is sent and a consultation is completed (motion polish,
  flag off).

## Care-plan conflict (C1) follow-ups

- The Tamil and Hindi text for `care_plan_conflicts_note`, `care_plan_conflicts_confirm_body`,
  `care_plan_update_plan` and `care_plan_reviewed_not_resolved` was written in engineering and needs
  clinician-fluent review.
- "Reviewed – not resolved" is kept on the doctor's phone (per patient, for the plan in effect) and
  clears when a new plan version takes effect. The gate's doctor view lists open conflicts only, so
  another phone does not see the reviewed ones, and a prescription edit alone does not clear them. A
  gate change (return reviewed conflicts with a `reviewed` flag; resolve them when either record
  changes) would make this server-side.
