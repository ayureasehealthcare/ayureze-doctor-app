# Motion

All motion polish lives in `lib/theme/motion.dart` (the patient app's tokens and pieces, adapted)
and plays only with the remote feature switch `doctor_motion_polish_enabled` on. It is read through
`CoreFlags.isFeatureOn` from the same gate as the other doctor flags (`api/v1/swastu/flags`), and is
off until the gate serves it. The gate's flag list (Patientapp `tools/astra-guard/app.py`,
`FLAG_DEFS`) needs this key before it can be turned on.

Flag off: every piece returns its child or calls Flutter's own function with the same arguments, so
nothing changes.

## Tokens

Same as the patient app: `easeOutStrong` `Cubic(0.23, 1, 0.32, 1)` for enter and exit, press
120 ms, dialog 200/150 ms, sheet 350/300 ms, page 300 ms, snackbar 300/250 ms, reduced-motion fade
150 ms, stagger 50 ms per item (at most 6), skeleton sweep 1.2 s linear. Nothing uses
`Curves.easeIn` and nothing scales in from 0 (`test/motion_test.dart` scans `lib/`).

## Every animation

| Animation | Where | Tier |
|---|---|---|
| Press scale 0.97, 120 ms | `ClayButton` (so `OslerButton` too) | tens a day |
| Page push: fade + 8% rise, 300 ms | `ClayPageTransitionsBuilder` on Android; iOS keeps its push and back swipe | occasional |
| Dialog: 0.96 to 1 + fade | every `showPolishedDialog` (all former `showDialog` calls) | occasional |
| Bottom sheet: drawer curve, spring on release | every `showPolishedSheet` (all former `showModalBottomSheet` calls) | occasional |
| Snackbar: newer replaces older | every `showPolishedSnackBar` | occasional |
| Skeleton loading | home today, patients tab, appointments (`PolishedLoading`) | while loading |
| First-load stagger, 50 ms | home "Coming up", upcoming appointments; once per app run | once |
| Success check | prescription sent (Astra ran it); consultation completed (server confirmed) | rare |
| Icon bounce 1 → 1.12 → 1, 260 ms; outline → two-tone cross-fade 120 ms | `AnimatedAppIcon` (selected icon of the Today/Patients switch), `IconTile` on tap | tens a day (press feedback) |

## Reduced motion

`MediaQuery.disableAnimations`: short fades stay, every move and scale is dropped, the skeleton is
static.

## Left still on purpose (100+ times a day)

Tabs, the queue and appointment list scrolling, past-tab and search results, typing, chat send and
the video-call controls.
