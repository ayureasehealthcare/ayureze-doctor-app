# AyurEze doctor app: design system

The doctor and patient apps share one design system. The full version
(typography, colour, spacing, components, accessibility, Swastu, motion) is
`DESIGN.md` in the patient app repository (ayureasehealthcare/Patientapp).
This file records how the doctor app maps to it, and what differs.

## Tokens in this app

| Shared token | Doctor app | Value |
|---|---|---|
| ink | `AyurezeTheme.oslerGray100`, `Clay.ink` | `#1D2722` |
| muted | `AyurezeTheme.oslerGray50`, `Clay.muted`, `grey`, `AppIcons.iconSecondary` | `#5D6862` (was `#6A756E`; now WCAG AA 4.5:1+ on canvas and surface) |
| forest / green | `healingGreen100` / `healingGreen50` | `#1D4A36` / `#2F7A53` (white on it 5.2:1) |
| raised green face | `Clay.greenFace` (`green1` → `green2`) | `#2E8257` → `#22603F` (top was `#3D9468`, 3.7:1 under white) |
| raised orange face | `ClayButton` tone orange | `#C2581F` → `#A9501A` (top was `#F39A5B`, 2.2:1) |
| warning text / icon | `sunshineYellow50`, `AyurezeTheme.warning` | `#B9531C` (was `#F08A4B`, 2.4:1) |
| brass accent | `caringViolet50`, `Clay.accent` | `#A3531B` (was `#B4602B`, 4.4:1) |
| danger | `remoteRed50`, `Clay.red` | `#C2413A` (white on it 5.1:1); destructive actions only |
| canvas / surface | `lightCanvas` / `lightSurface` | `#F7F2E9` / `#FFFCF7` (dark `#121915` / `#1C2721`) |

`Clay.orange` (`#F08A4B`) stays bright for dots, stars and the "now" marker:
graphics, never text.

Fonts: Manrope (UI) and Lora (titles, 18 px and up), bundled, as in the
patient app. Indian scripts fall back to the phone's Noto Sans families.

## Icons

One family: every icon is an AyurEze icon (`assets/icons/ayureze`, made by
`tools/ayureze_icons/gen_icons.py`, shared with the patient app): 24 px grid,
2 px padding, 1.75 px round strokes. Each has an outline, a `_filled` file
(selected: strokes over a 30 % body) and a `_body` file for two-tone
drawing (`AppIcon(icon, duotone: true, accent: ...)`). Draw `AppIcons` with
`AppIcon`, never `Icon` (no font is behind them).

Icon holders are circles, never squares or squircles. `IconTile` is the
icon on a soft circle in its tone (`IconCircle` in
`lib/widgets/icon_tile.dart`): a light diagonal gradient of the tint
(lighter top left), a thin 1 px ring in the ink at 14 %, the icon
two-tone. Selected: the ring turns solid in the ink (1.6 px). Only raised
buttons (`ClayIconButton`: menu, profile; the modal close) get a soft
shadow (`IconCircle.raisedShadow`). The same circle is used for button
icon discs, Swastu's avatar, empty states, Astra's mic and info icons,
alerts and the profile "add more" button. Use `IconCircle.decoration` for
a custom tint; don't draw a rounded rectangle around an icon. Big cards
keep their rounded rectangles. Bare inline icons (in text rows, banners,
panels) stay bare. In a segmented switch the selected icon is two-tone on
a light circle with a solid ring. Tap targets stay 48 dp.

Tones (`AyurezeTheme.tone*`, light and dark): patients and
appointments blue, prescriptions and medicines green, therapy saffron,
records and reports lavender, chat and calls teal, alerts red, everything
else forest. `IconTone.of` picks one from the icon's meaning. Ink on tile
4.5:1 or more (also on the circle's lighter top left), ink on body 3:1 or
more (`test/icon_tile_test.dart`).

## Doctor-specific rules

- Clinical density is higher than the patient app, but the type floor is the
  same: **nothing under 12 px** (29 places at 10-11 px were raised to 12 on
  5 Dec 2026), and 14 px for anything a doctor acts on.
- Sizes come from the shared scale only: 12, 13, 14, 15, 16, 17, 18, 20,
  22, 24, 26, 28, 32 (display numbers above 32 excepted). Half sizes were
  rounded up on 7 Dec 2026. Weights stop at **700**: the bundled Manrope and
  Lora files are 400-700, so 800/900 were only ever faux-bold.
- Astra output is always marked as a draft for the doctor to review.
- Osler modals: the safe action is the default; red only for the
  destructive one.
- Light and dark: follows the phone, or the Settings Dark Mode switch.
  `AppLook` (`lib/theme/app_look.dart`) holds the look; `AyurezeTheme`,
  `Clay` and the colour constants are light/dark getters, and fills under
  white text use `forestDeepFill`, `forestFill`, `dangerFill`,
  `Clay.deepFill`. Rules and palette: patient DESIGN.md section 7. Check
  with `GALLERY_VARIANT=dark`.

## Checking

`GALLERY_VARIANT=large|huge|small|dark flutter test --concurrency=1
--run-skipped --tags gallery test/gallery` renders the gallery at 1.5x and
2.0x text and on a 360 dp wide phone into `build/gallery-<variant>/`. A
layout overflow fails the test.
