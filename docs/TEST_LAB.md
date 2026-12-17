# On-device journeys (USB phone and Firebase Test Lab)

Scripted journeys that boot the real app, built with Flutter's `integration_test` package. They run
against the real servers, so they only read: no real sign-in, no valid login submitted, no
prescription, care-plan change, call or message.

## Run

USB phone (developer mode on, one device attached):

```sh
flutter test integration_test
# with the logged-in journeys (TEST doctor account only):
flutter test integration_test \
  --dart-define=DOCTOR_TEST_ACCOUNT=true --dart-define=DOCTOR_TEST_TOKEN=... \
  [--dart-define=DOCTOR_TEST_ID=...] [--dart-define=DOCTOR_TEST_PATIENT=...]
```

The journeys sign the app out on that phone (locally) and reset the language to English, so use a
test phone or sign in again afterwards.

Firebase Test Lab:

```sh
tools/testlab/doctor.sh          # builds both APKs, prints the gcloud command
tools/testlab/doctor.sh --run    # same, then runs it (gcloud signed in, project set)
```

It builds the debug app APK with `integration_test/app_test.dart` as its entry point and the
instrumentation APK (`app:assembleAndroidTest`, `MainActivityTest`), both under
`android/app/build/outputs/apk/`, then prints (and with `--run` runs)
`gcloud firebase test android run --type instrumentation --use-orchestrator --timeout 20m` for a
small ARM phone (Android 13), a medium ARM phone (Android 14) and a Pixel 8 (Android 14). Override
with `DEVICES`, `TIMEOUT`, `GCLOUD_PROJECT`; the test-account variables above are read from the
environment. No project id or key is kept in the repo. A token given to the script is compiled into
the APK uploaded to Test Lab: use a short-lived token of a test account. Low on memory:
`GRADLE_FLAGS="--no-daemon -Dorg.gradle.jvmargs=-Xmx4g"`.

## Journeys

Always (signed out):

- Cold start opens the sign-in screen (time logged).
- Sign-in refuses an empty form and a malformed email on the phone; the password stays empty, so
  nothing is ever sent.
- Labels and icons render (no missing translation, no zero-size image); Forgot password opens and
  closes.
- English, Tamil and Hindi: heading, button and validation text in each language.
- Dark mode with text at 160% and 200%: no overflow.
- Reduced motion: the app sees it, navigation still works.

With a test account (`DOCTOR_TEST_ACCOUNT=true` + `DOCTOR_TEST_TOKEN`), read-only:

- Home (Today), Patients tab, appointments list.
- Care plan view for `DOCTOR_TEST_PATIENT` (opened without a draft; never edited or approved).

Every journey fails on a Flutter error (layout overflow, build or paint exception); a photo that
could not be downloaded is only logged. Screenshots are taken with `binding.takeScreenshot` and kept
in the test report data (Test Lab also records a video of each run).

## Still needs people

- Video call (Agora): two devices, camera and microphone, call ringing, accept and end.
- Two-device clinic: doctor and patient apps together (booking, chat, live updates, the patient
  seeing a care plan after the doctor approves it).
- Prescription PDF: writing, sending and checking the PDF a patient receives.
- Anything that writes on the server (sign-in with a real account, payments, schedule changes).
