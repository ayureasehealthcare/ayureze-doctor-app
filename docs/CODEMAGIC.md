# Codemagic: iOS TestFlight and Android Play builds (AyurEze Doctor app)

`codemagic.yaml` at the repo root has two workflows. Both start **only by hand**
(Codemagic → app → Start new build → pick the workflow) or when you push a tag
starting with `v` (`git tag v1.6.3 && git push origin v1.6.3`). Plain pushes build nothing.

| Workflow | Machine | Output |
|---|---|---|
| `ios-testflight` | Mac mini M2, Flutter 3.35.0, latest Xcode | signed `.ipa` → TestFlight (dSYMs kept as build artifacts) |
| `android-release` | Linux | signed `.aab` → Play **internal** track as a **draft**, plus arm/arm64 APKs |

Version name comes from `pubspec.yaml`; the build number is one more than the latest
TestFlight / Play build (never lower than the pubspec build number).

## One-time setup (owner)

1. **Apple Developer Program** (paid, organisation account) for the AyurEze team.
2. **Identifiers** (developer.apple.com → Identifiers): `com.ayureze.ayureze` with
   **Push Notifications** on, and `com.ayureze.ayureze.OneSignalNotificationServiceExtension`.
3. **App Store Connect → My Apps → +**: create "AyurEze Doctor" with bundle id `com.ayureze.ayureze`.
   Note its **Apple ID** (a number on App Information). Make a TestFlight internal group
   called `AyurEze Doctor testers` (or change `beta_groups` in `codemagic.yaml`).
4. **App Store Connect API key**: Users and Access → Integrations → App Store Connect API →
   generate a key with **App Manager** access. In Codemagic: Team settings → Integrations →
   Developer Portal → Manage keys → add it with the name **`AyurEze App Store Connect`**
   (the yaml refers to that name). Codemagic then creates the distribution certificate and
   profiles itself.
5. **Codemagic environment groups** (app → Environment variables; mark keys *Secret*):
   - `ios_appstore`: `APP_STORE_APPLE_ID` (the number from step 3)
   - `google_play`: `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS` (the Play service account JSON)
6. **Android keystore**: Team settings → Code signing identities → Android keystores → upload
   the existing release `.jks` with reference name **`ayureze_doctor_keystore`**. Use the same
   key Play already knows (or your Play App Signing upload key). `android/app/build.gradle`
   signs release builds with it; without a keystore (local / GitHub Actions) it keeps the debug key.
7. **Google Play service account**: Google Cloud → create a service account + JSON key; Play
   Console → Users and permissions → invite it with release rights for `com.ayureze.ayureze`.
   The first AAB for a new app must be uploaded by hand once in Play Console.
8. **Push on iOS**: Apple Developer → Keys → create an **APNs key** (.p8). Upload it to
   **OneSignal** (Settings → Push & In-App → Apple iOS) and to **Firebase** (Project settings →
   Cloud Messaging → Apple app); the doctor app uses both.
9. **Connect the repo** in Codemagic (GitHub app access to this repo) and choose
   "codemagic.yaml" as the configuration.

## Before the first App Store submission

- App Privacy answers in App Store Connect (contact, health/consultation, diagnostics data).
- Guideline 4.8: the app offers Google sign-in, so Apple expects **Sign in with Apple** (or an
  equivalent private login) too, unless the other login shown on iOS is the clinic's own account.
- App Review needs a working **demo doctor account** (in App Review Information), not a real one.
- After the first good iOS build, commit the `ios/Podfile.lock` artifact (the old one is stale).

## Cost

Codemagic's free personal plan gives about **500 macOS M2 build minutes a month**. An iOS
build here takes roughly 20–35 minutes, so ~15 iOS builds a month fit. If the free plan
refuses the Linux machine, change `instance_type` of `android-release` to `mac_mini_m2`
(uses the same minutes). Builds run only by hand or on `v*` tags to save minutes.
