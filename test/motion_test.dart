import 'dart:io';

import 'package:doctro/services/core_flags.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget home, {bool reduce = false}) => MaterialApp(
      theme: ThemeData(
          pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: ClayPageTransitionsBuilder(),
      })),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: child!),
      home: home,
    );

void main() {
  tearDown(() {
    CoreFlags.setForTest(const {});
    StaggerIn.resetPlayed();
  });

  test('the flag is a known feature switch, off by default', () {
    CoreFlags.setForTest(const {});
    expect(MotionPolish.flagOn, isFalse);
    expect(CoreFlags.parse({
      'flags': {'doctor_motion_polish_enabled': true}
    }), {'doctor_motion_polish_enabled': true});
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    expect(MotionPolish.flagOn, isTrue);
  });

  test('the tokens follow the motion rules', () {
    expect(MotionTokens.pressScale, 0.97);
    expect(MotionTokens.press, const Duration(milliseconds: 120));
    expect(MotionTokens.page, const Duration(milliseconds: 300));
    expect(MotionTokens.staggerStep, const Duration(milliseconds: 50));
    expect(MotionTokens.easeOutStrong, const Cubic(0.23, 1, 0.32, 1));
    expect(MotionTokens.enterScale, greaterThan(0.9));
  });

  test('nothing in lib uses Curves.easeIn or scales in from 0', () {
    final easeIn = RegExp(r'Curves\.easeIn\b(?!Out)');
    final fromZero = RegExp(r'Tween(<double>)?\(\s*begin:\s*0(\.0)?\s*,[^)]*\)'
        r'\s*\.animate[^;]*;\s*[^;]*ScaleTransition');
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      expect(easeIn.hasMatch(s), isFalse, reason: f.path);
      expect(fromZero.hasMatch(s), isFalse, reason: f.path);
    }
  });

  testWidgets('flag off: PressScale and StaggerIn add nothing',
      (tester) async {
    await tester.pumpWidget(_app(const Column(children: [
      PressScale(child: Text('a')),
      StaggerIn(index: 1, child: Text('b')),
      PolishedLoading(fallback: Text('spinner')),
    ])));
    expect(find.byType(AnimatedScale), findsNothing);
    expect(find.byType(FadeTransition), findsNothing);
    expect(find.text('spinner'), findsOneWidget);
  });

  testWidgets('flag on: press scales to 0.97; skeleton loading',
      (tester) async {
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    await tester.pumpWidget(_app(const Column(children: [
      PressScale(child: SizedBox(width: 80, height: 48, child: Text('a'))),
      PolishedLoading(fallback: Text('spinner')),
    ])));
    expect(find.byKey(const ValueKey('skeleton-loading')), findsOneWidget);
    expect(find.text('spinner'), findsNothing);
    final g = await tester.startGesture(tester.getCenter(find.text('a')));
    await tester.pump();
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        MotionTokens.pressScale);
    await g.up();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
  });

  testWidgets('flag on: pages fade in rising 8 %; reduce motion fades only',
      (tester) async {
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    for (final reduce in [false, true]) {
      await tester.pumpWidget(_app(
          reduce: reduce,
          Builder(
              builder: (c) => TextButton(
                  onPressed: () => Navigator.push(c,
                      MaterialPageRoute(builder: (_) => const Text('page'))),
                  child: const Text('go')))));
      await tester.tap(find.text('go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
      final slides = find.ancestor(
          of: find.text('page'), matching: find.byType(SlideTransition));
      if (reduce) {
        expect(slides, findsNothing);
      } else {
        final s = tester.widget<SlideTransition>(slides.first);
        expect(s.position.value.dy, inExclusiveRange(0, 0.08));
        expect(s.position.value.dx, 0);
      }
      await tester.pumpAndSettle();
      expect(find.text('page'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the list stagger plays once per scope', (tester) async {
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    Widget list() => _app(Column(children: [
          for (var i = 0; i < 3; i++)
            StaggerIn(index: i, scope: 'appointments', child: Text('$i')),
        ]));
    final fades = find.descendant(
        of: find.byType(StaggerIn), matching: find.byType(FadeTransition));
    await tester.pumpWidget(list());
    expect(fades, findsNWidgets(3));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(list());
    expect(fades, findsNothing);
  });

  testWidgets('success moment: flag off nothing; on, a check that goes',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(_app(Builder(builder: (c) {
      ctx = c;
      return const SizedBox();
    })));
    showSuccessMoment(ctx, color: Colors.green);
    await tester.pump();
    expect(find.byKey(const ValueKey('success-moment')), findsNothing);
    CoreFlags.setForTest({CoreFlags.motionPolish: true});
    showSuccessMoment(ctx, color: Colors.green);
    await tester.pump();
    expect(find.byKey(const ValueKey('success-moment')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('success-moment')), findsNothing);
  });
}
