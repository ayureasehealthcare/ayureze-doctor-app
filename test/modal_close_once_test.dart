// Appetize smoke test, 5 Dec 2026: tapping Cancel on "Delete Account?" closed
// the sheet AND Settings (the doctor landed on Home). OslerModal's buttons
// close the sheet themselves, and the callers closed it again in their
// actions, so every button popped two routes. The appointment Approve /
// Cancel / Complete confirmation had the same double close, which would shut
// the patient page. The red "danger" colour was also on the safe button
// (Cancel / Go back) instead of the destructive one.
import 'dart:io';

import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/appointment_status_confirm.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'support/find_icon.dart';

/// Home -> "Patient page" (pushed) -> button that runs [open].
Future<void> _pushPage(
    WidgetTester t, Future<void> Function(BuildContext) open) async {
  await t.pumpWidget(MaterialApp(
    home: Builder(
      builder: (home) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(home).push(MaterialPageRoute(
            builder: (page) => Scaffold(
              appBar: AppBar(title: const Text('Patient page')),
              body: TextButton(
                onPressed: () => open(page),
                child: const Text('open'),
              ),
            ),
          )),
          child: const Text('go'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('go'));
  await t.pumpAndSettle();
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
}

void main() {
  group('appointment confirmation closes only itself', () {
    testWidgets('Go back: false, patient page stays', (t) async {
      bool? result;
      await _pushPage(
          t, (c) async => result = await confirmAppointmentStatus(c, 'cancel'));
      await t.tap(find.text('Go back'));
      await t.pumpAndSettle();
      expect(result, isFalse);
      expect(find.text('Patient page'), findsOneWidget);
    });

    testWidgets('Approve: true, patient page stays', (t) async {
      bool? result;
      await _pushPage(t,
          (c) async => result = await confirmAppointmentStatus(c, 'approve'));
      await t.tap(find.text('Approve'));
      await t.pumpAndSettle();
      expect(result, isTrue);
      expect(find.text('Patient page'), findsOneWidget);
    });

    testWidgets('closing the sheet without a choice is false', (t) async {
      bool? result;
      await _pushPage(t,
          (c) async => result = await confirmAppointmentStatus(c, 'complete'));
      await t.tap(findIcon(AppIcons.close));
      await t.pumpAndSettle();
      expect(result, isFalse);
      expect(find.text('Patient page'), findsOneWidget);
    });
  });

  testWidgets('a caller that also pops still closes only the sheet', (t) async {
    await _pushPage(
        t,
        (c) async => OslerModal.show(
              context: c,
              title: 'Delete Account?',
              primaryText: 'Cancel',
              primaryAction: () => Navigator.pop(c),
              secondaryText: 'Delete',
            ));
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(find.text('Delete Account?'), findsNothing);
    expect(find.text('Patient page'), findsOneWidget);
  });

  testWidgets('danger colours the destructive button, not the safe one',
      (t) async {
    await _pushPage(
        t,
        (c) async => OslerModal.show(
              context: c,
              title: 'Delete Account?',
              primaryText: 'Cancel',
              secondaryText: 'Delete',
              isDanger: true,
            ));
    OslerButton button(String text) => t.widget<OslerButton>(
        find.ancestor(of: find.text(text), matching: find.byType(OslerButton)));
    expect(button('Delete').customColor, AyurezeTheme.danger);
    expect(button('Cancel').customColor, isNull);
  });

  test('Settings no longer pops in its Delete Account actions', () {
    final src = File('lib/screens/setting/Setting.dart').readAsStringSync();
    final dialog = src.substring(src.indexOf('void _showDeleteAccountDialog'),
        src.indexOf('Future<BaseModel<DoctorProfile>> doctorProfile'));
    expect(dialog, isNot(contains('Navigator.pop')));
  });

  group('drawer badge no longer claims every doctor is verified', () {
    Future<void> badge(WidgetTester t, bool filled) => t.pumpWidget(
        MaterialApp(home: Scaffold(body: ProfileStatusBadge(filled: filled))));

    testWidgets('profile not filled', (t) async {
      await badge(t, false);
      expect(find.text('Profile incomplete'), findsOneWidget);
    });

    testWidgets('profile filled', (t) async {
      await badge(t, true);
      expect(find.text('Profile complete'), findsOneWidget);
    });

    test('no hard-coded "Verified Professional"', () {
      expect(File('lib/widgets/modern_drawer.dart').readAsStringSync(),
          isNot(contains('"Verified Professional"')));
    });
  });
}
