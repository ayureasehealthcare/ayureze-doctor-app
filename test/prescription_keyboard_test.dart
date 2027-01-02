import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';

/// Smart Prescribe with a keyboard shown and hidden. On a Galaxy S21 Ultra
/// (Android 13) the bottom of the form (follow-up, signature, Send) was not
/// drawn after Back closed the keyboard: the form had shrunk for the
/// keyboard and stayed short while the keyboard's inset was still reported.
/// The route is pushed on its own in the app (no outer Scaffold), so it is
/// here too.
Widget screen() => MaterialApp(
      home: PrescriptionScreen(
        patientId: '123',
        patientName: 'Test Patient',
        patientPhone: '1234567890',
        doctorId: 'DOC1',
        loadPatientProfile: (_) async => {'latest_astra_fill': null},
      ),
    );

const followUp = Key('rx-follow-up-panel');
const formScroll = Key('rx-form-scroll');
final signature = find.text('Doctor Digital Signature');

// The keyboard of the S21 Ultra run: 690 physical pixels.
const keyboardPx = 690.0;

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

Future<void> keyboardUp(WidgetTester tester) async {
  tester.view.viewInsets = const FakeViewPadding(bottom: keyboardPx);
  await tester.pumpAndSettle();
}

Future<void> keyboardDown(WidgetTester tester) async {
  tester.view.resetViewInsets();
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Finder target) =>
    tester.scrollUntilVisible(target, 200,
        scrollable: find.descendant(
            of: find.byKey(formScroll), matching: find.byType(Scrollable)).first);

void main() {
  testWidgets('after the keyboard closes the follow-up and signature draw',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final fullHeight = tester.getSize(find.byKey(formScroll)).height;

    // Type the advice with the keyboard up, then close it.
    await scrollTo(tester, find.byKey(const Key('rx-apathya')));
    await tester.tap(find.byKey(const Key('rx-apathya')));
    await keyboardUp(tester);
    await tester.enterText(find.byKey(const Key('rx-apathya')), 'TEST ONLY');
    await keyboardDown(tester);

    expect(tester.getSize(find.byKey(formScroll)).height, fullHeight);
    await scrollTo(tester, find.byKey(followUp));
    expect(find.byKey(followUp).hitTestable(), findsOneWidget);
    await scrollTo(tester, signature);
    expect(signature.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a keyboard inset left behind after Back does not cut the form short',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    final fullHeight = tester.getSize(find.byKey(formScroll)).height;

    await scrollTo(tester, find.byKey(const Key('rx-instructions')));
    await tester.tap(find.byKey(const Key('rx-instructions')));
    // The phone closed the keyboard but the inset is still reported.
    await keyboardUp(tester);

    // The form still fills the screen: what lies under the advice is laid
    // out, painted and reachable, not a blank area.
    expect(tester.getSize(find.byKey(formScroll)).height, fullHeight);
    await scrollTo(tester, find.byKey(followUp));
    expect(find.byKey(followUp).hitTestable(), findsOneWidget);
    await scrollTo(tester, signature);
    expect(signature.hitTestable(), findsOneWidget);
    await keyboardDown(tester);
  });

  testWidgets('a focused field is brought above the keyboard',
      (tester) async {
    phone(tester);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('rx-apathya'));
    await scrollTo(tester, field);
    // Put the field at the bottom of the screen, where the keyboard goes.
    final screenHeight = tester.view.physicalSize.height /
        tester.view.devicePixelRatio;
    await tester.drag(find.byKey(formScroll),
        Offset(0, screenHeight - 40 - tester.getBottomLeft(field).dy));
    await tester.pumpAndSettle();
    await tester.tap(field);
    await keyboardUp(tester);

    final keyboardTop =
        screenHeight - keyboardPx / tester.view.devicePixelRatio;
    expect(tester.getBottomLeft(field).dy, lessThanOrEqualTo(keyboardTop));
    await keyboardDown(tester);
  });
}
