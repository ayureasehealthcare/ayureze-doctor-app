// The plainer screens in the Lively look (flag doctor_lively_ui_enabled):
// empty states with a next step, the legal reading layout. Flag on: the
// Lively blocks; flag off: as before. 48 dp targets, AA contrast,
// 1.3x / 2.0x text without overflow. The whole screens (Astra chat,
// Chats, Appointments, Schedule, Privacy) are compared off vs on in the
// screen gallery (GALLERY_VARIANT=lively).
import 'package:doctro/screens/setting/legal_page.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lively_test.dart' show contrast;

Future<void> _pump(WidgetTester t, Widget child,
    {double scale = 1, Size size = const Size(360, 640)}) async {
  t.view.physicalSize = size * 2;
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
  await t.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: child,
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => LivelyUi.debugOverride = null);

  test('empty state colours read at AA', () {
    const b = LivelyBlock.mint;
    expect(contrast(b.ink, b.fill), greaterThanOrEqualTo(4.5));
    expect(contrast(b.buttonInk, b.buttonFill), greaterThanOrEqualTo(4.5));
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('empty state with its next step, x$scale', (t) async {
      LivelyUi.debugOverride = true;
      var taps = 0;
      await _pump(
          t,
          Scaffold(
              body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ClayEmptyState(
                      icon: 'chat',
                      message:
                          'No patient chats yet. They appear here once a patient books a visit with you.',
                      actionLabel: 'Schedule Timings',
                      actionIcon: AppIcons.clock,
                      onAction: () => taps++))),
          scale: scale);
      expect(find.byKey(const ValueKey('lively-empty-state')), findsOneWidget);
      final action = find.byKey(const ValueKey('empty-state-action'));
      expect(t.getSize(action).height, greaterThanOrEqualTo(48));
      await t.ensureVisible(action);
      await t.pumpAndSettle();
      await t.tap(action);
      expect(taps, 1);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('flag off: the empty state as before', (t) async {
    LivelyUi.debugOverride = false;
    await _pump(
        t,
        const Scaffold(
            body: ClayEmptyState(icon: 'chat', message: 'No chats')));
    expect(find.byKey(const ValueKey('lively-empty-state')), findsNothing);
    expect(find.byType(GlassCard), findsOneWidget);
  });

  for (final on in [true, false]) {
    testWidgets('legal page reading layout (lively $on)', (t) async {
      LivelyUi.debugOverride = on;
      await _pump(
          t,
          LegalPage(
              title: 'Privacy Policy',
              loader: () async => '<p>Effective [Insert Date]</p>',
              htmlView: (h) => Text(h, key: const ValueKey('legal-html'))),
          scale: on ? 2.0 : 1.0);
      expect(find.text('<p>Effective [Insert Date]</p>'), findsOneWidget);
      expect(find.byKey(const ValueKey('legal-reading-title')),
          on ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('legal-reading-sheet')),
          on ? findsOneWidget : findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  for (final on in [true, false]) {
    testWidgets('no patients yet: a next step (lively $on)', (t) async {
      LivelyUi.debugOverride = on;
      await _pump(
          t,
          Scaffold(
            body: DoctorHomeView(
              tab: 1,
              onTab: (_) {},
              doctorName: 'Meena',
              doctorPhoto: null,
              now: DateTime(2026, 12, 31, 10),
              loading: false,
              today: const [],
              comingUp: const [],
              patients: const [],
              earnings: '0',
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
              quickActions: const [],
              loadProgramme: (_) async => null,
            ),
          ),
          scale: 1.3);
      expect(find.byKey(const ValueKey('patients-empty')),
          on ? findsOneWidget : findsNothing);
      expect(find.text('No patients yet'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
