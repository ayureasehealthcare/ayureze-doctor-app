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

## 2026-12-18 — Codemagic CI (iOS TestFlight + Android Play) and iOS release audit
- Added `codemagic.yaml` (`ios-testflight`: Mac mini M2, Flutter 3.35.0 → TestFlight; `android-release`: signed AAB → Play internal as draft + arm/arm64 APKs; manual or `v*` tags only) and `docs/CODEMAGIC.md`. Secrets only by name.
- Android: `build.gradle` signs release builds with a keystore from the environment (`CM_KEYSTORE_*` / `ANDROID_KEYSTORE_*`), debug key otherwise (unchanged for local / GitHub Actions).
- iOS fixes: notification extension pod was OneSignal 3.x while `onesignal_flutter` 5 needs 5.x in the same Pods project (pod install would fail) → `>= 5.0, < 6.0` and `NotificationService.m` moved to `OneSignalExtension`; removed the `$FirebaseSDKVersion = '10.22.0'` pin (FlutterFire 3.15 expects Firebase 11); deployment target 13.0 in project/extension (was 11.0 / 16.4); `PERMISSION_NOTIFICATIONS`; `ITSAppUsesNonExemptEncryption` false; `PrivacyInfo.xcprivacy` added to Runner.
- Verified: YAML/plists parse. Not verified: no macOS here (no pod install / Xcode build); Gradle signing change not built here (no Android SDK). Podfile.lock is stale; CI re-resolves once.

## 2026-12-28 — UI round 2 (localisation sweep, chat, palette, dead code)
- The remaining hard-coded English moved to `lib/constant/desk_strings.dart` (84 `dk_*` keys in en/ta/hi): inbox, password, language, hours, payments, sign-in/up, registration success and email-verify dialog, focus areas (screen moved onto Clay cards and buttons), profile fee labels, reviews, appointment counts, home "+N more", drawer, call screen, chat. Counts use `_one` / plain keys. Hero lines that read like internal notes were rewritten as plain copy. The drawer says "AyurEze Doctor Desk" and the name gets one "Dr." however it is stored.
- **Tamil and Hindi for every `dk_*` key are engineering drafts** and need native-speaker review.
- Dictate notes offers Tamil (ta-IN), the code the patient app already sends to the same transcriber.
- Chat: Clay styling, input grows to five lines inside a SafeArea, labelled 48 dp back, message-stream and chat-list errors show Try again, a failed send stays on the message as "Not sent — tap to retry". A retry reuses the first try's id/timestamp, so a write that did land is overwritten, not doubled. Firestore message fields unchanged.
- Off-palette colours replaced with theme tokens (video call teal and red, Settings icon colours, self-assessed badge blue); the call's "Live consultation" pill sits inside the SafeArea.
- Settings video-call switch goes back with an error when the server refuses or can't be reached.
- Removed unreferenced `doctor_list_screen.dart`, `profile_complete_screen.dart`, `cancel_appointment_backup.dart`, `DataTableWidget`, and Change Language's unused profile load/update (the screen no longer waits on a server call). The drawer now opens Chats (ChatHome) and Call History.
- Profile save and language change go back to the home that is already open, so a second home isn't stacked on top.
- Verified: `flutter analyze` 1685 → 1630, no new issues; `flutter test` 410 → 424 pass, 2 skipped (new: test/desk_strings_test.dart, test/desk_ui_test.dart). Not run on a device.

## 2026-12-29 — Icons: one family, two-tone, tinted tiles
- One family: every icon is an AyurEze icon. `tools/ayureze_icons/gen_icons.py` now matches the patient app's generator (same grid, 1.75 px strokes, `_body` layer per icon) plus a doctor batch (Rx mark, chart, filter, translate, globe, thermometer, graduation, camera flip, cloud upload/off, grid, attach, wifi, menu, list, block, images, app update). 174 icons × outline / `_filled` / `_body`. `phosphor_flutter` removed from the dependencies (0 Phosphor uses left; its fonts no longer ship). The shared `records` icon is now the patient app's page-with-leaf.
- Two-tone: `AppIcon(..., duotone: true, accent:)` draws the body layer in a second colour under the outline.
- `IconTile` (`lib/widgets/icon_tile.dart`): soft squircle tiles by kind (patients/appointments blue, prescriptions/medicines green, therapy saffron, records lavender, chat/calls teal, alerts red, else forest), `tone*` tokens in `AyurezeTheme`, light and dark; ink on tile 5.2:1+ and on body 3.3:1+ (test checks 4.5 and 3). Used on Settings rows, drawer items, Home quick actions, payment rows and the Astra chat title; raised square buttons, Osler alerts/modals draw two-tone.
- Micro-animation: selected icons go outline → two-tone with a light bounce (Today/Patients switch), and a tile bounces on tap. The swap always happens; the bounce is motion polish (flag `doctor_motion_polish_enabled`, off by default) and is dropped under reduce motion.
- Verified: `flutter analyze` 1630 → 1627, no new issues; `flutter test` 424 → 431 pass, 2 skipped (new: test/icon_tile_test.dart, app_icon_test updated). Gallery rendered light, dark and 2.0x text: no overflow (the 2.0x `30b-sign-in-corrected-email` shot fails before and after this change: its Sign In tap lands off screen). Not run on a device.

## 2026-12-29 — Icons: circles instead of square boxes
- `IconCircle` (`lib/widgets/icon_tile.dart`): every icon holder is a soft circle — light diagonal gradient of the tone tint, 1 px ring in the ink at 14 %, solid 1.6 px ring when selected, soft shadow only on raised buttons. `IconTile` always draws it (the `circle:` option is gone).
- Moved to circles: Settings rows, drawer items, Home quick actions, payment rows, Astra title (via `IconTile`); raised menu/profile buttons (`ClayIconButton`), button icon discs (Start visit / Join call), Swastu avatar, empty-state holder, Astra mic, Astra fill-display icons, Osler alert icon, modal close, profile "add more". The Today/Patients switch shows the selected icon two-tone on a light circle with a solid ring. Big cards and bare inline icons unchanged; no text-only tab bars changed. No flow, data or API changes.
- Gallery: new `33-astra-chat` shot (record plugin and Astra health faked in the harness).
- Verified: `flutter analyze` 1627 → 1626, no errors; `flutter test` 431 → 434 pass, 2 skipped (new circle/ring/shadow/48 dp/contrast tests in test/icon_tile_test.dart). Release APK built with a throwaway test key supplied via environment only: build OK, signed with the test cert, all 522 icon SVGs present, MaterialIcons tree-shaken to 4.8 KB; APK deleted afterwards, nothing uploaded. Gallery before/after rendered light and dark (Settings, drawer, Home Today, Astra chat). Not run on a device.
- Open: the release build warns that the `AyurEzeIcons` font family has no font (icons are SVG, drawn by `AppIcon`; harmless, predates this change). Back buttons are bare `IconButton`s and stay bare.

## 2026-12-29 — Lively look (flag `doctor_lively_ui_enabled`, off)
- The owner's Lively design for the patient app, carried to the doctor app behind a new feature switch `doctor_lively_ui_enabled` (read like `doctor_motion_polish_enabled`: off unless the gate says on). A test build can force it: `--dart-define=TEST_BUILD_FLAGS=doctor_lively_ui_enabled` (only this switch can be forced; store builds never set it). The look is fixed at app start from the kept flags (`LivelyUi.lock()`), so it never changes under an open screen. Flag off: the Doctor New Design, unchanged (test checks the theme).
- `lib/theme/lively.dart` (palette, colour blocks with AA inks, sky/hills backdrop, block card, scalloped badge), `lib/theme/lively_theme.dart` (Material theme overlay), `lib/widgets/doctor_home_lively.dart` (home pieces). Headings in Bricolage Grotesque (OFL, Latin subset, `assets/fonts/BricolageGrotesque-OFL.txt`); Tamil/Hindi headings fall back to the system font.
- Branches in shared pieces, no duplicated screens: `AyurezeTheme` tokens and theme, `Clay` tokens, `ClayBackground` (sky + hills behind every page), `GlassCard`, `ClayButton` (flat pills), `ClayIconButton`, `ClaySegmented`, `ClayChip`, `ClaySectionTitle`, `PersonAvatar`, `SwastuAvatar` (same PNG, sunny circle), `IconCircle`/`IconTone` (block tints; alerts stay red), `heroDecoration` (deep green / indigo / blue blocks per screen).
- Per screen: home Today (greeting on a sunny sky, visits on a sun-path arch, next visit on an orange block, stat and quick-action colour tiles, coming-up day blocks), Patients (calm colour-block cards), appointment history and call history (calm blocks down the list), Astra chat (AI-draft banner a solid yellow block, still always on screen), waiting video call (evening sky). Everything else (patient detail, prescription, Ayurveda, schedule, settings, notifications, profile, drawer, sign-in, chat, payments) restyled through the shared pieces. Look only: no flow, API, booking, prescription, video-call or data change.
- Verified: `flutter analyze` 1626 → 1626, 0 errors; `flutter test` 434 → 445 pass, 2 skipped (new `test/lively_test.dart`: off = unchanged theme, on = Lively theme, lock, test-build forcing, AA for every block in light and dark, home at 1.0/1.3/2.0x with no overflow and the tap-target and contrast guidelines). Gallery rendered with `GALLERY_VARIANT=lively`, `lively,mid` (1.3x), `lively,dark`, `lively,huge` (2.0x): all shots render; the only 2.0x failure is `30b-sign-in-corrected-email`, which fails the same way with the flag off. Audit vs flag off: no new tap-target misses; one contrast note on `04-ayurveda` points at a chip that is not painted there (sampling artefact). Release APK built with a throwaway test key from the environment and the test-build define: build OK, heading fonts bundled; APK deleted, nothing uploaded. Not run on a device.
- Open: device check on a real phone; clinician/owner review of the look; the gate needs the `doctor_lively_ui_enabled` key (being added on the patient-repo side).
- Follow-up fixes (same day):
  - `07-prescription-hindi` was black: `rootBundle.loadString` decodes big files (hi.json) on a background isolate, which never finishes in the test's fake async, so the translations never loaded. The shot now reads the files for real first. Gallery harness only; the app was not affected.
  - `30b-sign-in-corrected-email` at 2.0x: not an overflow. The page scrolls and Sign In was below the fold; the shot now scrolls to it. Passes at 1.0x and 2.0x, flag off and on.
  - `04-ayurveda` contrast note: a false alarm. Flutter's contrast guideline placed Agni's "Mild" chip over a paragraph elsewhere on the tall page (3.7:1 reported; 15:1 as drawn). `GALLERY_AUDIT=1` now measures chip labels from the screenshot pixels in their own box and drops the guideline's chip reports; the shot is tall enough to show the whole page. The dark Lively audit then showed a real miss (Reject pill, pine text on a dark soft fill, 2:1): `Lively.pineInk` (pine in light, light green in dark) now draws dark-green text and icons; unit tests check it and chip labels in both looks.
  - Release APK re-built with the throwaway test key and checked independently: apksigner signer `CN=AyurEze phone test only`, SHA-256 `ece0f4e3…a8185e`, the same as the test keystore's certificate. APK deleted, nothing uploaded.
  - Fixed after: "Astra AI Summary" (prescription screen, EN and HI) was a fixed green under 3:1 on the dark card; it now uses the theme green (same colour in light, light green in dark). Section-title actions ("See all" on home) are 48 dp buttons in both looks (were about 19 dp with the flag off). "SAT 28 NOV" on the Patients tab passes as drawn (4.85:1 flag off, 5.97:1 Lively, 7:1+ dark); the guideline sampled the top bar. The gallery audit now re-checks every contrast report on the pixels the text is drawn on and keeps it only if that also fails.
  - Audit after these (light, Lively, dark, Lively dark): no new notes from the Lively look. Notes that predate it and remain in both looks: tap targets on `18-schedule-timings`, `29-chat-conversation`, `33-astra-chat` (44 dp mic/send); contrast on `25/26/27-profile` (stepper labels, 3.5:1), `30/30b-sign-in`, `32-drawer` (phone number, 4.1:1).
  - Verified: `flutter analyze` 1626, 0 errors; `flutter test` 445 pass, 2 skipped; gallery passes in all four looks.
  - Fixed after (look only, both looks): 48 dp targets for the schedule "Edit hours" button (was 44 wide), the chat message field (was 45 tall) and Astra chat mic/send (were 44). Contrast to AA: "Or continue with" on sign-in (half-opacity grey, 2-3:1 → solid secondary text), the drawer phone line (0.74 → 0.92 white), profile step titles and typed values (text colours), and the step circles (AA grey for steps not reached, white number/tick on both; the default drew a black number on the dark active circle). The audit's drawn re-check now measures text-field reports on the field's own text box and matches multi-line labels. Verified: `flutter analyze` 1625 issues, 0 errors; `flutter test` 445 pass, 2 skipped; gallery audit clean (no AUDIT notes) in light, Lively, dark and Lively dark. Not run on a device.
- Lively phone check and "every screen Lively" pass (2026-12-30, branch `fix/doctro-session-login`):
  - Real phone (TestMu, "Oppo A96" slot, a Samsung One UI phone, Android 13): build `91c4661` then `d7f7958`, signed with the throwaway test key (`CN=AyurEze phone test only`), flag forced by `--dart-define=TEST_BUILD_FLAGS=doctor_lively_ui_enabled`. Current TestMu app: `APP10160342321798602945575569` (`d7f7958`). Screenshots kept outside the repository (no screenshots or patient data here).
  - Checked on the phone: sign-in, forgot password and sign-up, in light and dark, at 1.0x and 1.3x text. **Not checked on the phone**: every screen after sign-in, because no verifiable test doctor account exists (the test doctor's email cannot be verified and needs console approval). Those screens are checked in the gallery only.
  - Fixed from the phone (tests in `test/lively_phone_check_test.dart`, 16): the sign-in heading broke "Welco/me" at 1.3x (now whole words; the photo hides when tight); the sign-up phone hint was cut ("10-digit number" now, wider field); the gender hint was bold and cut at 1.3x (normal weight, one line, ellipsis); the country code showed "+9'" in a narrow field (wider, fits "+971" at 360 dp 1.3x — fixed after the phone build, gallery/test only); "Already have an account? Sign In" ran past its pill at 1.3x (now wraps).
  - Every screen Lively: drawer (sunny sky, colour-block rows, avatar a light circle on the green header — was green on green), schedule (working days on colour blocks, days off white), patient detail (mint hero block, colour-block fact tiles; AA inks). Gallery flag off vs Lively: every one of the 33 screens changes by 15% or more (lowest `12-visit-patient-prescription` 18%, `20-settings-language` 15.7%). Gallery passes in Lively, Lively 1.3x and Lively dark with no audit notes.
  - Verified: `flutter analyze` 0 errors (1625 infos/warnings, as before); `flutter test` all pass (457 + 4 new, 2 skipped).
  - Signed-in phone check, attempt (2026-12-30, build `dd949c1`, TestMu app `APP10160381651798644802361499`, "Oppo A96" slot, Android 13): **blocked, signed-in screens still not checked on a phone.** The test doctor's Firebase email is verified now, but sign-in answers "No AyurEze doctor account uses this sign-in yet. Create one first." (astra-payments `doctor-signin` finds no `users` row for that Firebase account or email). Sign-up with the same email, test data only (TEST name, `TEST-0000` licence, `0000000000` phone, test-marked document images), stops at "This email already has an account. Please sign in instead." because the Firebase account already exists. So an email/password Firebase account with no doctor row can neither sign in nor sign up (`_registerWithCore` only creates a new Firebase user; logic gap, not fixed here). Owner action needed: link or create the doctor row for the test email (or have sign-up sign in to an existing Firebase account with the entered password), then approve it.
  - Fixed from this run (look only, `test/registration_summary_test.dart`, 2): sign-up's Clinical Profile summary ran a long email past the card edge; the value now wraps. Section titles ("Professional Credentials") overflowed at 1.3x on a 360 dp phone; they wrap now. Verified: `flutter analyze` 0 errors (1625 infos/warnings, as before); `flutter test` all pass (476, 2 skipped).
  - Release checklist, owner only: turn on `doctor_lively_ui_enabled` at the gate when ready (off by default); build the store APK/AAB with the Play signing key (the test key is only for phones); a verified test doctor so the signed-in screens can be checked on a phone; native review of the Hindi/Tamil lines; doctor/clinician sign-off of the look.

## 2026-12-30 — Settings: Privacy policy and Terms from the server
- Replaced `kShowLegalLinks = false` in `lib/screens/setting/Setting.dart`. The rows now come from `GET setting` (`privacy_policy`, `terms_and_conditions`: the admin panel's HTML, the same fields the patient app shows). Each row shows only when the server sent non-blank HTML for it; nothing sent, blank, or the request failing → the row stays hidden, as before. The app has no policy text or URL of its own.
- Tapping opens `LegalPage` (`lib/screens/setting/legal_page.dart`): title from `settings_privacy_policy` / `settings_terms_conditions`; fetches the text again (spinner), offline/empty → "Couldn't open this page. Check your internet and try again." + Try again (48 dp; new key `scr_st_legal_failed` in en/ta/hi). The HTML shows in `webview_flutter` (`loadHtmlString`) with JavaScript off, a Content-Security-Policy allowing no scripts, frames or fetches (pictures only), app text/surface colours (AA in light and dark), and links opening outside the app (browser, mail, phone). Rows 48 dp+ with the Lively flag off and on.
- `Setting` model (`lib/model/setting.dart`, hand-written): `privacyPolicy`, `termsAndConditions` (nullable; non-strings read as null); other fields unchanged.
- Verified: `flutter analyze` 1625 issues, 0 errors (unchanged); `flutter test` 474 pass, 2 skipped (new `test/settings_legal_test.dart`, 13: model, rows hidden/shown, page renders the server text via a fake view, loading → offline → Retry → text, CSP/contrast). Tests use fake loaders only. The web view itself was not run on a device; whether the server's two fields are filled in was not checked.
- Owner task still open: a public privacy-policy URL for the Play listing (ayureze.in/privacy-policy returns 404); this in-app page does not replace it.
