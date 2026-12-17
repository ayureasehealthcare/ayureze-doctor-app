#!/usr/bin/env bash
# Builds the doctor app's on-device journeys for Firebase Test Lab and
# prints the gcloud command to run them. Runs gcloud only with --run.
#
#   tools/testlab/doctor.sh            # build + print the command
#   tools/testlab/doctor.sh --run      # build + run on Test Lab
#   tools/testlab/doctor.sh --no-build # print the command only
#
# Environment (all optional; nothing here is stored in the repo):
#   TARGET               Dart entry (default integration_test/app_test.dart)
#   DEVICES              space-separated --device specs (see below)
#   TIMEOUT              Test Lab timeout (default 20m)
#   GCLOUD_PROJECT       passed as --project; otherwise gcloud's own config
#   DOCTOR_TEST_ACCOUNT  "true" with DOCTOR_TEST_TOKEN to run the
#   DOCTOR_TEST_TOKEN    logged-in, read-only journeys with a TEST doctor
#   DOCTOR_TEST_ID       (optional) that test doctor's id
#   DOCTOR_TEST_PATIENT  (optional) a test patient whose care plan is viewed
#   GRADLE_FLAGS         extra Gradle flags, e.g.
#                        "--no-daemon -Dorg.gradle.jvmargs=-Xmx4g"
#
# The token is compiled into the debug APK that is uploaded to Test Lab:
# use a short-lived token of a test account only, never a real doctor's.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

RUN=0
BUILD=1
for arg in "$@"; do
  case "$arg" in
    --run) RUN=1 ;;
    --no-build) BUILD=0 ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

TARGET="${TARGET:-integration_test/app_test.dart}"
TIMEOUT="${TIMEOUT:-20m}"
# Low-end (small ARM virtual phone, Android 13), mid (ARM virtual phone,
# Android 14) and a Pixel 8 (physical, Android 14). Check what your
# project offers with: gcloud firebase test android models list
DEVICES="${DEVICES:-model=SmallPhone.arm,version=33 model=MediumPhone.arm,version=34 model=shiba,version=34}"

# Gradle writes to android/app/build here (build/app with other setups).
apk() {
  local p
  for p in "android/app/build/outputs/apk/$1" "build/app/outputs/apk/$1"; do
    [[ -f "$p" ]] && { echo "$p"; return; }
  done
  echo "android/app/build/outputs/apk/$1"
}

# --dart-define values for the logged-in journeys (only when given).
DEFINES=()
if [[ "${DOCTOR_TEST_ACCOUNT:-}" == "true" && -n "${DOCTOR_TEST_TOKEN:-}" ]]; then
  DEFINES+=("DOCTOR_TEST_ACCOUNT=true" "DOCTOR_TEST_TOKEN=${DOCTOR_TEST_TOKEN}")
  [[ -n "${DOCTOR_TEST_ID:-}" ]] && DEFINES+=("DOCTOR_TEST_ID=${DOCTOR_TEST_ID}")
  [[ -n "${DOCTOR_TEST_PATIENT:-}" ]] && DEFINES+=("DOCTOR_TEST_PATIENT=${DOCTOR_TEST_PATIENT}")
  echo "Logged-in journeys: ON (test account)."
else
  echo "Logged-in journeys: skipped (no DOCTOR_TEST_ACCOUNT/DOCTOR_TEST_TOKEN)."
fi

if [[ "$BUILD" == 1 ]]; then
  FLUTTER_DEFINES=()
  GRADLE_DEFINES=()
  if ((${#DEFINES[@]})); then
    encoded=()
    for d in "${DEFINES[@]}"; do
      FLUTTER_DEFINES+=("--dart-define=$d")
      encoded+=("$(printf '%s' "$d" | base64 | tr -d '\n')")
    done
    GRADLE_DEFINES+=("-Pdart-defines=$(IFS=,; echo "${encoded[*]}")")
  fi

  # Generates Flutter's Gradle config; the app APK is rebuilt below with
  # the journey file as its entry point.
  flutter build apk --debug ${FLUTTER_DEFINES[@]+"${FLUTTER_DEFINES[@]}"}
  pushd android >/dev/null
  # shellcheck disable=SC2086
  ./gradlew ${GRADLE_FLAGS:-} app:assembleAndroidTest
  # shellcheck disable=SC2086
  ./gradlew ${GRADLE_FLAGS:-} app:assembleDebug "-Ptarget=$ROOT/$TARGET" \
    ${GRADLE_DEFINES[@]+"${GRADLE_DEFINES[@]}"}
  popd >/dev/null
fi
APP_APK="$(apk debug/app-debug.apk)"
TEST_APK="$(apk androidTest/debug/app-debug-androidTest.apk)"
if [[ "$BUILD" == 1 ]]; then ls -l "$APP_APK" "$TEST_APK"; fi

CMD=(gcloud firebase test android run
  --type instrumentation
  --app "$APP_APK"
  --test "$TEST_APK"
  --use-orchestrator
  --environment-variables clearPackageData=true
  --timeout "$TIMEOUT"
  --results-dir "doctor-journeys-$(date +%Y%m%d-%H%M%S)")
for d in $DEVICES; do
  CMD+=(--device "$d,locale=en,orientation=portrait")
done
if [[ -n "${GCLOUD_PROJECT:-}" ]]; then
  CMD+=(--project "$GCLOUD_PROJECT")
fi

echo
echo "Firebase Test Lab command:"
line="  "
for a in "${CMD[@]}"; do
  if [[ "$a" =~ ^[A-Za-z0-9_./=,:-]+$ ]]; then q="$a"; else q="$(printf '%q' "$a")"; fi
  if [[ "$a" == --* && "$line" != "  " ]]; then echo "$line \\"; line="    "; fi
  line+="$q "
done
echo "$line"
if [[ "$RUN" == 1 ]]; then
  "${CMD[@]}"
else
  echo
  echo "(Not run. Add --run to start it; gcloud must be signed in with a project set.)"
fi
