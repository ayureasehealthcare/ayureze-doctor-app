import 'dart:io';

import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every AyurEze icon has an outline and a filled SVG', () {
    for (final i in AyurIcon.values) {
      for (final filled in [false, true]) {
        final f = File(ayurIconAsset(i, filled: filled));
        expect(f.existsSync(), isTrue, reason: f.path);
        final svg = f.readAsStringSync();
        expect(svg, contains('viewBox="0 0 24 24"'), reason: f.path);
        expect(svg, contains('stroke-width="1.75"'), reason: f.path);
      }
    }
  });

  test('file names are snake_case', () {
    expect(AyurIcon.myCare.file, 'my_care');
    expect(AyurIcon.videoCall.file, 'video_call');
    expect(ayurIconAsset(AyurIcon.home, filled: true),
        'assets/icons/ayureze/home_filled.svg');
  });

  testWidgets('AppIcon uses the AyurEze icon when mapped, else Phosphor',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Row(children: [
        AppIcon(AppIcons.spa, filled: true),
        AppIcon(AppIcons.analytics),
        AppIcon(AppIcons.block, filled: true),
      ]),
    ));
    expect(find.byKey(const ValueKey('ayur-therapy-filled')), findsOneWidget);
    expect(find.byIcon(AppIcons.analytics), findsOneWidget);
    expect(find.byIcon(AppIcons.block.fill), findsOneWidget);
    expect(find.byIcon(AppIcons.spa), findsNothing);
  });

  testWidgets('AyurIconView follows the IconTheme size', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
        child: IconTheme(
          data: IconThemeData(size: 30, color: Colors.green),
          child: AyurIconView(AyurIcon.home),
        ),
      ),
    ));
    expect(tester.getSize(find.byKey(const ValueKey('ayur-home'))),
        const Size(30, 30));
  });

  test('the doctor app icons used on Home and in the drawer are mapped', () {
    expect(ayurIconFor(AppIcons.peopleAlt), AyurIcon.family);
    expect(ayurIconFor(AppIcons.eventAvailable), AyurIcon.appointment);
    expect(ayurIconFor(AppIcons.event), AyurIcon.appointment);
    expect(ayurIconFor(AppIcons.person), AyurIcon.profile);
    expect(ayurIconFor(AppIcons.schedule), AyurIcon.clock);
    expect(ayurIconFor(AppIcons.settings), AyurIcon.settings);
    expect(ayurIconFor(AppIcons.home), AyurIcon.home);
    expect(ayurIconFor(AppIcons.menu), isNull);
  });

  test('doctor-critical icons keep their exact meaning', () {
    // The Rx glyph, not a generic document.
    expect(AppIcons.prescription, isNot(AppIcons.description));
    expect(ayurIconFor(AppIcons.prescription), isNull);
    // Call controls: on and off from one family, never swapped.
    for (final (on, off) in [
      (AppIcons.mic, AppIcons.micOff),
      (AppIcons.videoCall, AppIcons.videoCallOff),
    ]) {
      expect(on, isNot(off));
      expect(ayurIconFor(on), isNull);
      expect(ayurIconFor(off), isNull);
    }
    expect(AppIcons.callEnd, isNot(AppIcons.call));
    // Warnings and red flags stay warning shapes.
    expect(ayurIconFor(AppIcons.warningAmber), AyurIcon.warning);
    expect(ayurIconFor(AppIcons.reportProblem), AyurIcon.alert);
    expect(ayurIconFor(AppIcons.error), AyurIcon.alert);
  });

  testWidgets(
      'a button forcing a bigger box keeps the picture at its size, as Icon '
      'does', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
        child: SizedBox.square(
          dimension: 50,
          child: AppIcon(AppIcons.search, size: 23),
        ),
      ),
    ));
    final svg = find.descendant(
        of: find.byKey(const ValueKey('ayur-search')),
        matching: find.byType(SvgPicture));
    expect(tester.getSize(svg), const Size(23, 23));
  });
}
