// Phone recording 31 Dec (flag doctor_lively_ui_enabled): after the
// microphone permission was given, Astra started recording by itself with
// no finger on the button. Recording now starts only on a hold that is
// still down after the permission check; when the system dialog had to be
// shown (it takes the finger away), nothing starts.
import 'dart:async';

import 'package:doctro/screens/astra/hold_to_dictate.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('the gate', () {
    test('permission already given, finger still down: records', () async {
      final g = HoldToDictateGate()..down();
      expect(await g.mayStart(({bool request = true}) async => true), isTrue);
    });

    test('the dialog had to be shown: nothing starts, even when allowed',
        () async {
      final asked = <bool>[];
      final g = HoldToDictateGate()..down();
      final ok = await g.mayStart(({bool request = true}) async {
        asked.add(request);
        // Not given yet; the dialog (request: true) allows it.
        return request;
      });
      expect(ok, isFalse);
      expect(asked, [false, true], reason: 'it asked once, after looking');
    });

    test('the finger came up while the permission was checked', () async {
      final g = HoldToDictateGate()..down();
      final check = Completer<bool>();
      final f = g.mayStart(({bool request = true}) => check.future);
      g.release();
      check.complete(true);
      expect(await f, isFalse);
    });

    test('a new hold during the check: the old start does not record',
        () async {
      final g = HoldToDictateGate()..down();
      final first = g.hold;
      g
        ..release()
        ..down();
      expect(g.stillHeld(first), isFalse);
      expect(g.stillHeld(g.hold), isTrue);
    });

    test('no hold: nothing is checked or started', () async {
      var calls = 0;
      final g = HoldToDictateGate();
      expect(
          await g.mayStart(({bool request = true}) async {
            calls++;
            return true;
          }),
          isFalse);
      expect(calls, 0);
    });
  });

  group('the composer', () {
    setUp(() => LivelyUi.debugOverride = true);
    tearDown(LivelyUi.reset);

    testWidgets('a hold taken away by the system reports a cancel, no end',
        (tester) async {
      var holds = 0, ends = 0, cancels = 0;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Center(
                  child: LivelyComposer(
        controller: TextEditingController(),
        hint: 'Type or hold mic to dictate...',
        onSend: () {},
        sendLabel: 'Send',
        onMic: () {},
        micLabel: 'Hold to dictate',
        onMicHoldStart: (_) => holds++,
        onMicHoldEnd: (_) => ends++,
        onMicHoldCancel: () => cancels++,
      )))));
      final at =
          tester.getCenter(find.byKey(const ValueKey('lively-composer-mic')));
      final gesture = await tester.startGesture(at);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(holds, 1);
      // The permission dialog: Android cancels the pointer.
      await gesture.cancel();
      await tester.pump();
      expect(cancels, 1);
      expect(ends, 0);
    });
  });
}
