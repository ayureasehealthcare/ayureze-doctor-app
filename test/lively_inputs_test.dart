// The Lively search field and composer (flag doctor_lively_ui_enabled):
// empty shows the mic, text morphs it into send, clear, the focus ring,
// reduce motion, labels, dark look contrast, the small details, and every
// listed search / chat box using them with the flag on.
import 'dart:io';

import 'package:doctro/constant/app_icons.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:doctro/theme/lively_theme.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {bool reduce = false, double text = 1}) =>
    MaterialApp(
      builder: (context, w) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            disableAnimations: reduce, textScaler: TextScaler.linear(text)),
        child: w!,
      ),
      home: Scaffold(body: Center(child: child)),
    );

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  setUp(() {
    LivelyUi.debugOverride = true;
    AppLook.dark = false;
  });
  tearDown(() {
    LivelyUi.reset();
    AppLook.dark = false;
  });

  group('composer', () {
    late TextEditingController c;
    late int sends, holds, releases;
    setUp(() {
      c = TextEditingController();
      sends = holds = releases = 0;
    });

    Widget composer({bool sending = false, bool listening = false}) => SizedBox(
          width: 380,
          child: LivelyComposer(
            controller: c,
            hint: 'Type or hold mic to dictate...',
            onSend: () => sends++,
            sendLabel: 'Send',
            sending: sending,
            onMic: () {},
            micLabel: 'Hold to dictate',
            listening: listening,
            listeningNote: 'Release to send · slide left to cancel',
            onMicHoldStart: (_) => holds++,
            onMicHoldEnd: (_) => releases++,
          ),
        );

    testWidgets('empty: mic; text: send; hold dictates', (tester) async {
      await tester.pumpWidget(_host(composer()));
      expect(find.byKey(const ValueKey('lively-composer-mic')), findsOneWidget);
      await tester.longPress(find.byKey(const ValueKey('lively-composer-mic')));
      expect(holds, 1);
      expect(releases, 1);
      await tester.enterText(find.byType(TextField), 'BP 120/80');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('lively-composer-mic')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('lively-composer-send')));
      expect(sends, 1);
    });

    testWidgets('recording: level ring and "Release to send"', (tester) async {
      await tester.pumpWidget(_host(composer(listening: true)));
      expect(
          find.byKey(const ValueKey('lively-composer-level')), findsOneWidget);
      expect(
          find.text('Release to send · slide left to cancel'), findsOneWidget);
    });

    testWidgets('sending: spinner, no tap', (tester) async {
      c.text = 'x';
      await tester.pumpWidget(_host(composer(sending: true)));
      expect(find.byKey(const ValueKey('lively-composer-sending')),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('lively-composer-send')));
      expect(sends, 0);
    });

    testWidgets('reduce motion: the swap is instant', (tester) async {
      await tester.pumpWidget(_host(composer(), reduce: true));
      c.text = 'y';
      await tester.pump();
      expect(find.byKey(const ValueKey('lively-composer-mic')), findsNothing);
      expect(
          find.byKey(const ValueKey('lively-composer-send')), findsOneWidget);
    });

    testWidgets('labels, 48 dp, 2x text', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_host(composer(), text: 2));
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Hold to dictate'), findsOneWidget);
      expect(tester.getSize(find.byKey(const ValueKey('lively-composer-mic'))),
          const Size(48, 48));
      handle.dispose();
    });
  });

  group('search', () {
    testWidgets('clear and focus ring', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(_host(SizedBox(
          width: 380,
          child: LivelySearchField(
              controller: c,
              hint: 'Search patients',
              clearLabel: 'Clear search'))));
      expect(find.byKey(const ValueKey('lively-search-clear')), findsNothing);
      await tester.enterText(find.byType(TextField), 'Asha');
      await tester.pump();
      BoxDecoration deco() => tester
          .widget<AnimatedContainer>(
              find.byKey(const ValueKey('lively-search')))
          .decoration! as BoxDecoration;
      expect(deco().boxShadow!.first.spreadRadius, 3);
      await tester.tap(find.byKey(const ValueKey('lively-search-clear')));
      await tester.pump();
      expect(c.text, isEmpty);
    });

    testWidgets('hints rotate; still under reduce motion', (tester) async {
      Widget field() => SizedBox(
          width: 380,
          child: LivelySearchField(
              controller: TextEditingController(),
              hint: 'Search patients',
              moreHints: const ['Try a phone number'],
              clearLabel: 'Clear'));
      await tester.pumpWidget(_host(field()));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Try a phone number'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_host(field(), reduce: true));
      await tester.pump(const Duration(seconds: 7));
      expect(find.text('Try a phone number'), findsNothing);
    });
  });

  test('dark look: send, edge and text keep AA / 3:1', () {
    for (final dark in [false, true]) {
      AppLook.dark = dark;
      expect(_contrast(Colors.white, LivelyInputStyle.sendFill),
          greaterThanOrEqualTo(3));
      expect(_contrast(LivelyInputStyle.sendFill, Lively.card),
          greaterThanOrEqualTo(3));
      expect(_contrast(Lively.muted, Lively.card), greaterThanOrEqualTo(4.5));
      expect(_contrast(LivelyInputStyle.focus, Lively.card),
          greaterThanOrEqualTo(3));
    }
  });

  group('small details', () {
    testWidgets('chrome icons are Lively glyphs; off: as before',
        (tester) async {
      await tester.pumpWidget(_host(const Row(children: [
        AppIcon(AppIcons.arrowBackIos),
        AppIcon(AppIcons.chevronRight),
        AppIcon(AppIcons.notifications),
      ])));
      expect(find.byType(LivelyGlyphIcon), findsNWidgets(3));
      LivelyUi.debugOverride = false;
      await tester.pumpWidget(_host(const Row(children: [
        AppIcon(AppIcons.arrowBackIos),
        AppIcon(AppIcons.chevronRight),
      ])));
      expect(find.byType(LivelyGlyphIcon), findsNothing);
    });

    test('theme: floating toast, rounded checkboxes, back circle', () {
      for (final dark in [false, true]) {
        AppLook.dark = dark;
        final t = LivelyTheme.apply(ThemeData());
        expect(t.snackBarTheme.behavior, SnackBarBehavior.floating);
        expect(t.checkboxTheme.shape, isA<RoundedRectangleBorder>());
        expect(t.actionIconTheme?.backButtonIconBuilder, isNotNull);
      }
    });
  });

  test('every listed box uses the shared component behind the flag', () {
    const uses = {
      'lib/widgets/doctor_home.dart': 'LivelySearchField(',
      'lib/screens/appointment/appointment_history.dart': 'LivelySearchField(',
      'lib/chat/pages/home_page.dart': 'LivelySearchField(',
      'lib/screens/astra/astra_ai_chat_screen.dart': 'LivelyComposer(',
      'lib/chat/pages/chat_page.dart': 'LivelyComposer(',
    };
    uses.forEach((file, widget) {
      final src = File(file).readAsStringSync();
      expect(src, contains(widget), reason: file);
      expect(src, contains('LivelyUi.on'), reason: file);
    });
  });
}
