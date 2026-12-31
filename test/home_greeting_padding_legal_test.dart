// Three look fixes from a phone check of the Lively home:
//  - the greeting no longer shows "Good morning, Doctor" before the
//    doctor's stored name is read;
//  - the home's last tiles end above the Astra button and the phone's
//    navigation bar (small phone, large text);
//  - a legal page names itself at once while its text loads, and shows the
//    text Settings already has without waiting.
import 'dart:async';

import 'package:doctro/screens/setting/legal_page.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/doctor_home.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 11, 28, 9, 10);

Widget _home({String? name = 'Meena Rao'}) => DoctorHomeView(
      tab: 0,
      onTab: (_) {},
      doctorName: name,
      doctorPhoto: null,
      now: _now,
      loading: false,
      today: const [],
      comingUp: const [],
      patients: const [],
      earnings: '₹0',
      patientCount: 0,
      reviewCount: 0,
      swastuNoticed: SwastuNoticedCard(
          load: () async => const <FollowupPatient>[],
          onOpen: (_) {},
          onSeeAll: (_) {}),
      onRefresh: () async {},
      onMenu: () {},
      onProfile: () {},
      onOpenVisit: (_) {},
      onJoinCall: (_) {},
      onOpenPatient: (_) {},
      onSeeAllVisits: () {},
      quickActions: [
        HomeQuickAction('Schedule', AppIcons.clock, () {}),
        HomeQuickAction('Profile', AppIcons.profile, () {}),
        HomeQuickAction('Settings', AppIcons.settings, () {}),
      ],
      loadProgramme: (_) async => null,
    );

Future<void> _pump(WidgetTester t, Widget home,
    {Size size = const Size(360, 640),
    double scale = 1,
    double inset = 0,
    bool fab = false}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
          padding: EdgeInsets.only(bottom: inset),
          viewPadding: EdgeInsets.only(bottom: inset)),
      child: Scaffold(
        body: home,
        floatingActionButton: fab
            ? FloatingActionButton(key: const ValueKey('fab'), onPressed: () {})
            : null,
      ),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => LivelyUi.debugOverride = null);

  for (final lively in [true, false]) {
    testWidgets('greeting: no "Doctor" before the name (lively $lively)',
        (t) async {
      LivelyUi.debugOverride = lively;
      await _pump(t, _home(name: null), size: const Size(411, 891));
      expect(find.textContaining('Doctor'), findsNothing);
      expect(find.text('Good morning'), findsOneWidget);
      await _pump(t, _home(), size: const Size(411, 891));
      expect(find.text('Good morning, Dr\u00A0Meena'), findsOneWidget);
      // A doctor with no stored name still gets the friendly "Doctor".
      await _pump(t, _home(name: 'N_A'), size: const Size(411, 891));
      expect(find.text('Good morning, Doctor'), findsOneWidget);
    });
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    for (final inset in [0.0, 48.0]) {
      testWidgets(
          'Lively home x$scale, nav bar $inset: last tiles clear of the button',
          (t) async {
        LivelyUi.debugOverride = true;
        await _pump(t, _home(), scale: scale, inset: inset, fab: true);
        // To the end (the list measures its lower rows as it goes).
        final pos =
            t.state<ScrollableState>(find.byType(Scrollable).first).position;
        for (var i = 0; i < 4; i++) {
          pos.jumpTo(pos.maxScrollExtent);
          await t.pumpAndSettle();
        }
        // The button pulses to 1.15x around its centre.
        final fab = t.getRect(find.byKey(const ValueKey('fab')));
        final fabTop = fab.center.dy - fab.height * 1.15 / 2;
        for (final label in ['Schedule', 'Profile', 'Settings']) {
          final f = find.text(label);
          if (f.evaluate().isEmpty) continue;
          expect(t.getRect(f).bottom, lessThanOrEqualTo(fabTop),
              reason: '$label under the button');
        }
        expect(find.text('Settings'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('legal page: its name shows while the text loads', (t) async {
    final wait = Completer<String?>();
    await t.pumpWidget(MaterialApp(
        home: LegalPage(
            title: 'Privacy Policy',
            loader: () => wait.future,
            htmlView: (h) => Text(h, key: const ValueKey('legal-html')))));
    await t.pump();
    expect(find.byKey(const ValueKey('legal-loading')), findsOneWidget);
    expect(find.byKey(const ValueKey('legal-loading-title')), findsOneWidget);
    wait.complete('<p>Effective [Insert Date]</p>');
    await t.pumpAndSettle();
    expect(find.text('<p>Effective [Insert Date]</p>'), findsOneWidget);
  });

  testWidgets(
      'legal page: the text Settings has shows at once, then the '
      'current one; a failed refresh keeps it', (t) async {
    final wait = Completer<String?>();
    await t.pumpWidget(MaterialApp(
        home: LegalPage(
            title: 'Privacy Policy',
            initial: '<p>old</p>',
            loader: () => wait.future,
            htmlView: (h) => Text(h, key: const ValueKey('legal-html')))));
    await t.pump();
    expect(find.byKey(const ValueKey('legal-loading')), findsNothing);
    expect(find.text('<p>old</p>'), findsOneWidget);
    wait.complete('<p>new</p>');
    await t.pumpAndSettle();
    expect(find.text('<p>new</p>'), findsOneWidget);

    await t.pumpWidget(MaterialApp(
        home: LegalPage(
            key: const ValueKey('again'),
            title: 'Privacy Policy',
            initial: '<p>old</p>',
            loader: () async => throw Exception('offline'),
            htmlView: (h) => Text(h, key: const ValueKey('legal-html')))));
    await t.pumpAndSettle();
    expect(find.text('<p>old</p>'), findsOneWidget);
    expect(find.byKey(const ValueKey('legal-error')), findsNothing);
  });
}
