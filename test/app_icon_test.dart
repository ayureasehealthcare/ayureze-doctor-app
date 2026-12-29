import 'dart:io';

import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every AyurEze icon has an outline, a filled and a body SVG', () {
    for (final i in AyurIcon.values) {
      for (final filled in [false, true]) {
        final f = File(ayurIconAsset(i, filled: filled));
        expect(f.existsSync(), isTrue, reason: f.path);
        final svg = f.readAsStringSync();
        expect(svg, contains('viewBox="0 0 24 24"'), reason: f.path);
        expect(svg, contains('stroke-width="1.75"'), reason: f.path);
      }
      final body = File(ayurIconBodyAsset(i));
      expect(body.existsSync(), isTrue, reason: body.path);
      expect(body.readAsStringSync(), contains('viewBox="0 0 24 24"'),
          reason: body.path);
    }
  });

  test('one family: every AppIcons icon is an AyurEze icon', () {
    final src = File('lib/constant/app_icons.dart').readAsStringSync();
    expect(src, isNot(contains('Phosphor' 'Icons')));
    expect(RegExp(r'AppIconData\(0x[0-9a-f]+, AyurIcon\.\w+\)')
            .allMatches(src)
            .length,
        greaterThan(130));
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, isNot(contains('phosphor_flutter')));
  });

  test('file names are snake_case', () {
    expect(AyurIcon.myCare.file, 'my_care');
    expect(AyurIcon.videoCall.file, 'video_call');
    expect(ayurIconAsset(AyurIcon.home, filled: true),
        'assets/icons/ayureze/home_filled.svg');
  });

  testWidgets('AppIcon draws the AyurEze picture: outline, filled, two-tone',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Row(children: [
        AppIcon(AppIcons.spa, filled: true),
        AppIcon(AppIcons.analytics),
        AppIcon(AppIcons.block, duotone: true, accent: Color(0xFFF5BE86)),
        // Any other IconData (a Material icon) still draws as an Icon.
        AppIcon(Icons.ac_unit),
      ]),
    ));
    expect(find.byKey(const ValueKey('ayur-therapy-filled')), findsOneWidget);
    expect(find.byKey(const ValueKey('ayur-chart')), findsOneWidget);
    final duo = find.byKey(const ValueKey('ayur-block-duo'));
    expect(duo, findsOneWidget);
    // Two layers: the body in the accent under the outline.
    expect(find.descendant(of: duo, matching: find.byType(SvgPicture)),
        findsNWidgets(2));
    expect(find.byType(Icon), findsOneWidget);
    expect(find.byIcon(Icons.ac_unit), findsOneWidget);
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
    expect(ayurIconFor(AppIcons.menu), AyurIcon.menu);
  });

  test('doctor-critical icons keep their exact meaning', () {
    // The Rx mark, not a generic document.
    expect(AppIcons.prescription, isNot(AppIcons.description));
    expect(ayurIconFor(AppIcons.prescription), AyurIcon.prescription);
    // Call controls: on and off pairs drawn the same way, never swapped.
    for (final (on, off, onIcon, offIcon) in [
      (AppIcons.mic, AppIcons.micOff, AyurIcon.mic, AyurIcon.micOff),
      (AppIcons.videoCall, AppIcons.videoCallOff, AyurIcon.videoCall,
          AyurIcon.videoOff),
      (AppIcons.call, AppIcons.callEnd, AyurIcon.call, AyurIcon.callEnd),
    ]) {
      expect(on, isNot(off));
      expect(ayurIconFor(on), onIcon);
      expect(ayurIconFor(off), offIcon);
    }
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
