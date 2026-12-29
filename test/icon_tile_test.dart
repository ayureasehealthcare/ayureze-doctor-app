import 'dart:math' as math;

import 'package:doctro/services/core_flags.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _lum(Color c) {
  double f(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
}

double _contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
      builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: c!),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  tearDown(() {
    AppLook.dark = false;
    CoreFlags.setForTest(const {});
  });

  test('every tone reads in light and dark: ink 4.5:1 on its tile, 3:1 on '
      'its body', () {
    for (final dark in [false, true]) {
      AppLook.dark = dark;
      for (final t in IconTone.values) {
        expect(_contrast(t.ink, t.tile), greaterThanOrEqualTo(4.5),
            reason: '$t ink/tile dark=$dark');
        expect(_contrast(t.ink, t.body), greaterThanOrEqualTo(3.0),
            reason: '$t ink/body dark=$dark');
      }
    }
  });

  test('tones follow what the icon means', () {
    expect(IconTone.of(AppIcons.people), IconTone.patients);
    expect(IconTone.of(AppIcons.event), IconTone.appointments);
    expect(IconTone.of(AppIcons.prescription), IconTone.prescriptions);
    expect(IconTone.of(AppIcons.medication), IconTone.prescriptions);
    expect(IconTone.of(AppIcons.spa), IconTone.therapy);
    expect(IconTone.of(AppIcons.folder), IconTone.records);
    expect(IconTone.of(AppIcons.chatBubble), IconTone.chat);
    expect(IconTone.of(AppIcons.call), IconTone.chat);
    expect(IconTone.of(AppIcons.warningAmber), IconTone.alerts);
    expect(IconTone.of(AppIcons.settings), IconTone.neutral);
  });

  testWidgets('a tile draws its icon two-tone in the tone colours',
      (tester) async {
    await tester.pumpWidget(_app(const IconTile(AppIcons.chatBubble)));
    final view =
        tester.widget<AyurIconView>(find.byType(AyurIconView).first);
    expect(view.icon, AyurIcon.chat);
    expect(view.duotone, isTrue);
    expect(view.color, IconTone.chat.ink);
    expect(view.accent, IconTone.chat.body);
    expect(tester.getSize(find.byType(IconTile)), const Size(42, 42));
  });

  testWidgets('outline until selected, then two-tone', (tester) async {
    Widget tile(bool sel) =>
        _app(IconTile(AppIcons.home, duotone: false, selected: sel));
    await tester.pumpWidget(tile(false));
    expect(find.byKey(const ValueKey('ayur-home')), findsOneWidget);
    await tester.pumpWidget(tile(true));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ayur-home-duo')), findsOneWidget);
    expect(find.byKey(const ValueKey('ayur-home')), findsNothing);
  });

  testWidgets('flag off or reduce motion: no bounce; flag on: a light bounce',
      (tester) async {
    ScaleTransition? scale() {
      final f = find.descendant(
          of: find.byType(AnimatedAppIcon),
          matching: find.byType(ScaleTransition));
      return f.evaluate().isEmpty ? null : tester.widget(f.first);
    }

    // Flag off: nothing moves.
    await tester.pumpWidget(_app(const IconTile(AppIcons.star)));
    expect(scale(), isNull);

    // Flag on, reduce motion: still nothing.
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    await tester.pumpWidget(
        _app(const IconTile(AppIcons.star, key: ValueKey('r')), reduce: true));
    expect(scale(), isNull);

    // Flag on: a tap bounces up past full size and settles back at 1.
    await tester.pumpWidget(
        _app(const IconTile(AppIcons.star, key: ValueKey('m'))));
    await tester.tap(find.byType(IconTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 90));
    expect(scale()!.scale.value, greaterThan(1.0));
    await tester.pumpAndSettle();
    expect(scale()!.scale.value, 1.0);
  });

  testWidgets('the tile only listens: the tap reaches the row', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_app(ListTile(
      leading: const IconTile(AppIcons.settings),
      title: const Text('Settings'),
      onTap: () => taps++,
    )));
    await tester.tap(find.byType(IconTile));
    expect(taps, 1);
  });

  BoxDecoration circleOf(WidgetTester tester, Finder within) =>
      tester
          .widget<Container>(find
              .descendant(of: within, matching: find.byType(Container))
              .first)
          .decoration! as BoxDecoration;

  testWidgets('every holder is a soft circle: gradient, thin ring, no '
      'shadow at rest; selected turns the ring solid', (tester) async {
    for (final dark in [false, true]) {
      AppLook.dark = dark;
      await tester.pumpWidget(_app(const IconTile(AppIcons.chatBubble)));
      var d = circleOf(tester, find.byType(IconTile));
      expect(d.shape, BoxShape.circle);
      expect(d.borderRadius, isNull);
      expect(d.gradient, isA<LinearGradient>());
      expect(d.boxShadow, isNull);
      final ring = (d.border! as Border).top;
      expect(ring.width, 1);
      expect(ring.color.a, closeTo(IconCircle.ringAlpha, 0.01));
      expect(ring.color.withValues(alpha: 1), IconTone.chat.ink);

      await tester.pumpWidget(
          _app(const IconTile(AppIcons.chatBubble, selected: true)));
      await tester.pumpAndSettle();
      d = circleOf(tester, find.byType(IconTile));
      final solid = (d.border! as Border).top;
      expect(solid.color, IconTone.chat.ink);
      expect(solid.width, IconCircle.selectedRing);
    }
  });

  testWidgets('raised buttons are circles with a soft shadow, 48 dp',
      (tester) async {
    await tester.pumpWidget(_app(ClayIconButton(
        icon: AppIcons.menu, tooltip: 'Menu', onTap: () {})));
    final d = circleOf(tester, find.byType(ClayIconButton));
    expect(d.shape, BoxShape.circle);
    expect(d.boxShadow, isNotEmpty);
    expect(d.boxShadow!.every((s) => s.blurRadius > 0), isTrue);
    expect(tester.getSize(find.byType(ClayIconButton)), const Size(48, 48));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  test('the ink still reads on the circle\'s lighter top-left in every '
      'tone, light and dark', () {
    for (final dark in [false, true]) {
      AppLook.dark = dark;
      for (final t in IconTone.values) {
        final g = IconCircle.of(t).gradient! as LinearGradient;
        for (final c in g.colors) {
          expect(_contrast(t.ink, c), greaterThanOrEqualTo(4.5),
              reason: '$t dark=$dark');
        }
      }
    }
  });
}
