import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/appointment/appointment_history.dart';
import 'package:doctro/screens/videoCall/videocallhistory.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/osler_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a visit reads like the home screen, raw text when unreadable', () {
    expect(visitWhenLabel('2026-12-02', '09:30 am'), 'Wed 2 Dec · 9:30 AM');
    expect(visitWhenLabel('2026-12-02', '16:30'), 'Wed 2 Dec · 4:30 PM');
    expect(visitWhenLabel('2026-12-02', ''), 'Wed 2 Dec');
    expect(visitWhenLabel('not a date', '10:00 am'), 'not a date  •  10:00 am');
  });

  test('call durations keep the hours when the minutes are 00', () {
    expect(callDurationLabel(3610), '1h 0m 10s');
    expect(callDurationLabel(125), '2m 05s');
    expect(callDurationLabel(9), '9s');
    expect(callDurationLabel(-4), '0s');
  });

  test('a rejected visit is Rejected, not Pending', () {
    for (final s in ['reject', 'Rejected', 'declined']) {
      expect(OslerStatusBadge.fromString(s), AppointmentStatus.rejected);
    }
    expect(OslerStatusBadge.fromString('approve'), AppointmentStatus.approved);
  });

  testWidgets('badges and gender read as words, values stay as sent',
      (tester) async {
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) {
      ctx = c;
      return const Column(children: [
        OslerStatusBadge(status: AppointmentStatus.rejected),
        OslerStatusBadge(status: AppointmentStatus.approved),
      ]);
    })));
    expect(find.text('Rejected'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(genderLabel(ctx, 'male'), 'Male');
    expect(genderLabel(ctx, 'female'), 'Female');
  });

  testWidgets('a failed load offers Try again', (tester) async {
    var tries = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: ClayEmptyState(
                icon: 'calendar',
                message: "Couldn't load.",
                actionLabel: 'Try again',
                onAction: () => tries++))));
    await tester.tap(find.byKey(const ValueKey('empty-state-action')));
    expect(tries, 1);
    // Without an action there is no button.
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: ClayEmptyState(icon: 'calendar', message: 'Nothing'))));
    expect(find.byKey(const ValueKey('empty-state-action')), findsNothing);
  });
}
