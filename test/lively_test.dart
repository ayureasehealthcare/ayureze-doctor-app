// The Lively look (flag doctor_lively_ui_enabled): off by default and the
// Doctor New Design unchanged; on, the Lively theme. Contrast of every
// colour block, and the home at big text sizes.
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/icon_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'doctor_home_test.dart' as home;

double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

double radiusOf(ButtonStyle? s) {
  final shape = s?.shape?.resolve({});
  if (shape is RoundedRectangleBorder) {
    return (shape.borderRadius as BorderRadius).topLeft.x;
  }
  return -1;
}

void main() {
  setUp(() {
    LivelyUi.reset();
    CoreFlags.setForTest(const {});
  });
  tearDown(() {
    LivelyUi.reset();
    CoreFlags.setForTest(const {});
    AppLook.dark = false;
  });

  test('off by default: the Doctor New Design theme, unchanged', () {
    expect(LivelyUi.on, isFalse);
    final t = AyurezeTheme.theme();
    expect(AyurezeTheme.fontSerif, 'Lora');
    expect(Clay.serif, 'Lora');
    expect(t.textTheme.headlineLarge?.fontFamily, 'Lora');
    expect(t.appBarTheme.titleTextStyle?.fontFamily, 'Lora');
    expect(t.colorScheme.primary, const Color(0xFF2F7A53));
    expect(radiusOf(t.elevatedButtonTheme.style), 18);
    expect(AyurezeTheme.canvas, const Color(0xFFF7F2E9));
    expect(AyurezeTheme.textPrimary, const Color(0xFF1D2722));
    expect(Clay.heading(20).fontFamily, 'Lora');
    expect(IconTone.patients.tile, AyurezeTheme.toneBlueTile);
  });

  test('on from the gate: the Lively theme', () {
    CoreFlags.setForTest({CoreFlags.livelyUi: true});
    expect(LivelyUi.on, isTrue);
    final t = AyurezeTheme.theme();
    expect(t.textTheme.headlineLarge?.fontFamily, Lively.display);
    expect(t.textTheme.headlineLarge?.fontWeight, FontWeight.w800);
    expect(t.appBarTheme.titleTextStyle?.fontFamily, Lively.display);
    expect(t.colorScheme.primary, Lively.pine);
    expect(radiusOf(t.elevatedButtonTheme.style), 999, reason: 'pill');
    expect(AyurezeTheme.canvas, Lively.cream);
    expect(Clay.heading(20).fontFamily, Lively.display);
    expect(IconTone.patients.tile, LivelyBlock.paleBlue.fill);
    // Red keeps its meaning: alerts stay on the red tile.
    expect(IconTone.alerts.tile, AyurezeTheme.toneRedTile);
  });

  test('the look is fixed for the run once locked', () {
    LivelyUi.lock();
    expect(LivelyUi.on, isFalse);
    CoreFlags.setForTest({CoreFlags.livelyUi: true});
    expect(LivelyUi.on, isFalse, reason: 'applies from the next start');
  });

  test('test builds can force only the Lively switch', () {
    expect(CoreFlags.forcedByTestBuild(CoreFlags.livelyUi, ''), isFalse);
    expect(
        CoreFlags.forcedByTestBuild(
            CoreFlags.livelyUi, 'x, doctor_lively_ui_enabled'),
        isTrue);
    expect(
        CoreFlags.forcedByTestBuild(
            CoreFlags.motionPolish, 'doctor_motion_polish_enabled'),
        isFalse);
    expect(CoreFlags.known, contains(CoreFlags.livelyUi));
  });

  for (final dark in [false, true]) {
    test('every block passes AA, ${dark ? 'dark' : 'light'}', () {
      AppLook.dark = dark;
      LivelyUi.debugOverride = true;
      for (final b in LivelyBlock.values) {
        expect(contrast(b.ink, b.fill), greaterThanOrEqualTo(4.5),
            reason: '$b ink');
        expect(contrast(b.buttonInk, b.buttonFill), greaterThanOrEqualTo(4.5),
            reason: '$b button');
        // Secondary text on calm blocks uses the muted ink.
        if (!b.isDark && !dark && b != LivelyBlock.orange) {
          expect(contrast(Lively.muted, b.fill), greaterThanOrEqualTo(4.5),
              reason: '$b muted');
        }
      }
      expect(contrast(Lively.ink, Lively.cream), greaterThanOrEqualTo(7));
      expect(contrast(Lively.muted, Lively.cream), greaterThanOrEqualTo(4.5));
      expect(contrast(Lively.muted, Lively.card), greaterThanOrEqualTo(4.5));
      expect(contrast(Colors.white, Lively.pine), greaterThanOrEqualTo(4.5));
      // Dark green as text or icon on white cards and soft pills.
      expect(contrast(Lively.pineInk, Lively.card), greaterThanOrEqualTo(4.5));
      expect(contrast(Lively.pineInk, Lively.soft), greaterThanOrEqualTo(4.5));
      expect(contrast(Lively.ink, Lively.soft), greaterThanOrEqualTo(4.5));
      // Chips: ink labels on the unselected (card) and selected (mint)
      // fills (the Ayurveda screen draws chip labels in the ink colour).
      final chips = AyurezeTheme.theme().chipTheme;
      for (final fill in [chips.backgroundColor!, chips.selectedColor!]) {
        expect(contrast(Lively.ink, fill), greaterThanOrEqualTo(4.5));
      }
      expect(contrast(chips.checkmarkColor!, chips.selectedColor!),
          greaterThanOrEqualTo(3));
      expect(contrast(Lively.urgent, Lively.card), greaterThanOrEqualTo(4.5));
      expect(contrast(Lively.eyebrow, Lively.card), greaterThanOrEqualTo(4.5));
      // Hero panels with white text.
      for (final b in [
        LivelyBlock.deepGreen,
        LivelyBlock.indigo,
        LivelyBlock.blue
      ]) {
        expect(contrast(Colors.white, b.fill), greaterThanOrEqualTo(4.5),
            reason: '$b hero');
      }
    });
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('Lively home at ${scale}x text: no overflow, AA, 48 dp',
        (t) async {
      LivelyUi.debugOverride = true;
      for (final tab in [0, 1]) {
        await home.pumpHome(t, tab: tab, scale: scale);
        expect(t.takeException(), isNull);
        expect(find.textContaining('Dr\u00A0Meena').evaluate().isNotEmpty || tab == 1,
            isTrue);
        if (scale == 1.0) {
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          await expectLater(t, meetsGuideline(textContrastGuideline));
        }
      }
    });
  }

  testWidgets('Lively home shows the visit blocks and pill buttons',
      (t) async {
    LivelyUi.debugOverride = true;
    await home.pumpHome(t, size: const Size(390, 2200));
    expect(find.text('Meena Iyer'), findsWidgets);
    expect(find.text('Start visit'), findsOneWidget);
    expect(find.text('Join call'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.byType(LivelyBackdrop), findsOneWidget);
  });

  testWidgets('flag off: the home has no Lively pieces', (t) async {
    await home.pumpHome(t);
    expect(find.byType(LivelyBackdrop), findsNothing);
    expect(find.byType(LivelyBlockCard), findsNothing);
  });
}
