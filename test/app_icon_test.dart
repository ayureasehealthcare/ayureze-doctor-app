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

  testWidgets('AppIcon uses the AyurEze icon when mapped, else Material',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Row(children: [
        AppIcon(Icons.spa_rounded, filled: true),
        AppIcon(Icons.text_increase_rounded),
      ]),
    ));
    expect(find.byKey(const ValueKey('ayur-therapy-filled')), findsOneWidget);
    expect(find.byIcon(Icons.text_increase_rounded), findsOneWidget);
    expect(find.byIcon(Icons.spa_rounded), findsNothing);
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
    expect(ayurIconFor(Icons.people_alt_rounded), AyurIcon.family);
    expect(ayurIconFor(Icons.event_available_rounded), AyurIcon.appointment);
    expect(ayurIconFor(Icons.event_rounded), AyurIcon.appointment);
    expect(ayurIconFor(Icons.person_rounded), AyurIcon.profile);
    expect(ayurIconFor(Icons.schedule_rounded), AyurIcon.reminder);
    expect(ayurIconFor(Icons.settings_rounded), AyurIcon.settings);
    expect(ayurIconFor(Icons.home_rounded), AyurIcon.home);
    expect(ayurIconFor(Icons.menu_rounded), isNull);
  });

  testWidgets(
      'a button forcing a bigger box keeps the picture at its size, as Icon '
      'does', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Center(
        child: SizedBox.square(
          dimension: 50,
          child: AppIcon(Icons.search_rounded, size: 23),
        ),
      ),
    ));
    final svg = find.descendant(
        of: find.byKey(const ValueKey('ayur-search')),
        matching: find.byType(SvgPicture));
    expect(tester.getSize(svg), const Size(23, 23));
  });
}
