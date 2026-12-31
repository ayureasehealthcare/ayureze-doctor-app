// Look fixes from the signed-in phone check (TestMu, 31 Dec, Lively look):
// the home stat block cut "Today's Appointments" to "Today's Appointme…" on
// a 360 dp phone; the Today/Patients switch cut Tamil "நோயாளிகள்" to
// "நோயா…"; the Tamil and Hindi settings headline spelled the brand
// "Ayureze".
import 'dart:convert';
import 'dart:io';

import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home_lively.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'gallery/gallery_harness.dart' show loadFonts;

Iterable<RenderParagraph> _paras(WidgetTester t, String text) => t
    .renderObjectList<RenderParagraph>(find.text(text))
    .whereType<RenderParagraph>();

Future<void> _pump(WidgetTester t, Widget child, double width, double scale) async {
  t.view.physicalSize = const Size(400, 800);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: Center(child: SizedBox(width: width, child: child)))));
  await t.pump();
}

void main() {
  setUp(() {
    LivelyUi.reset();
    LivelyUi.debugOverride = true;
  });
  tearDown(LivelyUi.reset);

  test('a short label stays beside the icon; a long word does not', () {
    const style = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700);
    expect(
        statLabelFitsBesideIcon('Feedbacks', style, 200, TextScaler.noScaling),
        isTrue);
    expect(
        statLabelFitsBesideIcon(
            "Today's Appointments", style, 60, TextScaler.noScaling),
        isFalse);
  });

  // A stat block in the home grid on a 360 dp phone is about 150 dp wide.
  for (final scale in [1.0, 1.3]) {
    testWidgets('"Today\'s Appointments" is never cut (${scale}x)', (t) async {
      await t.runAsync(loadFonts);
      await _pump(
          t,
          const LivelyStatBlock(
              block: LivelyBlock.lime,
              icon: AppIcons.appointment,
              value: '0',
              label: "Today's Appointments"),
          150,
          scale);
      final p = _paras(t, "Today's Appointments").single;
      expect(p.didExceedMaxLines, isFalse);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('Tamil "Patients" fits the Today/Patients switch', (t) async {
    await t.runAsync(loadFonts);
    await _pump(
        t,
        ClaySegmented(
            labels: const ['இன்று', 'நோயாளிகள்'],
            icons: const [AppIcons.eventAvailable, AppIcons.peopleAlt],
            index: 0,
            onChanged: (_) {}),
        200,
        1.1);
    final p = _paras(t, 'நோயாளிகள்').single;
    expect(p.didExceedMaxLines, isFalse);
    expect(find.ancestor(of: find.text('நோயாளிகள்'), matching: find.byType(FittedBox)),
        findsOneWidget);
    expect(t.takeException(), isNull);
  });

  test('the brand is spelled AyurEze in Tamil and Hindi', () {
    for (final l in ['ta', 'hi']) {
      final text = File('lib/localization/language/$l.json')
          .readAsStringSync()
          .replaceFirst('\uFEFF', '');
      jsonDecode(text);
      expect(text.contains('Ayureze'), isFalse, reason: l);
    }
  });
}
