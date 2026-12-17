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
- "Reviewed – not resolved" now comes from the gate: each conflict carries `status` (`open` /
  `reviewed_unresolved`), `reviewed_at` and `reviewed_by`, and "Mark reviewed" posts the open
  conflicts' `ids`. The phone-local store was removed. A gate without `status` is read as all open
  (and, without ids, the post sends no body). Covered by test/care_plan_test.dart; not yet checked
  against a live gate.

## On-device journeys (Firebase Test Lab)

- `integration_test/` journeys and `tools/testlab/doctor.sh` (docs/TEST_LAB.md). Verified here:
  `flutter analyze integration_test` clean, `flutter test` passes, debug APK with the journey entry
  and `app:assembleAndroidTest` build, release APK carries no test libraries. Not yet run on a phone
  or on Test Lab (no device or project in the build environment): needs a first run by someone with
  a Test Lab project, and a test doctor account for the logged-in journeys.
- Still manual: video call, two-device clinic, prescription PDF.
