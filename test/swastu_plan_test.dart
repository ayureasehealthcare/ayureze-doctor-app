import 'dart:convert';
import 'dart:io';

import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/services/swastu_plan_service.dart';
import 'package:doctro/widgets/swastu_plan_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Phase J: the doctor co-pilot loop. Fixtures are made up (no real patient).
class FakePlans extends SwastuPlanService {
  final List<String> calls = [];
  SwastuPlanView view;
  Object? loadError;
  FakePlans(this.view) : super(token: () async => 'test');

  @override
  Future<SwastuPlanView> load(String patient) async {
    calls.add('load');
    if (loadError != null) throw loadError!;
    return view;
  }

  @override
  Future<SwastuPlanView> saveDraft(String patient,
      {required String text, required String validUntil, bool aiDraft = false, List<String> sources = const []}) async {
    calls.add('draft:$aiDraft:${text.contains('Walk')}');
    return view = SwastuPlanView(
        current: view.current,
        draft: SwastuPlan(
            id: 5, status: 'draft', text: text, validUntil: validUntil, aiDraft: aiDraft, fingerprint: 'fp1'));
  }

  @override
  Future<SwastuPlanView> approve(String patient, String fingerprint) async {
    calls.add('approve:$fingerprint');
    return view = SwastuPlanView(
        current: SwastuPlan(
            id: 5,
            status: 'approved',
            text: view.draft!.text,
            validUntil: view.draft!.validUntil,
            version: 2,
            doctorName: 'Dr Test',
            approvedOn: '2026-12-08',
            sync: 'sent'));
  }

  @override
  Future<SwastuPlanView> reject(String patient) async {
    calls.add('reject');
    return view = SwastuPlanView(current: view.current);
  }
}

const brief = CopilotBrief(['Blood sugar 180 mg/dL on 2026-12-01', 'Missed 2 doses this week'],
    source: 'model',
    since: '2026-11-20',
    visitNotes: [VisitNote('Can I walk after dinner?', day: '2026-12-02')],
    swastuMemory: SwastuMemory(consent: true, items: [SwastuMemoryItem('Knee pain on stairs', '2026-12-03', 'note')]));

Future<void> pumpCard(WidgetTester tester, FakePlans plans, {bool? enabled = true}) async {
  tester.view.physicalSize = const Size(1200, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: SwastuPlanCard(
                  patient: 'patient-1',
                  service: plans,
                  enabled: enabled,
                  today: () => DateTime(2026, 12, 8),
                  loadBrief: (p, {refresh = false}) async => brief)))));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(CoreFlags.reset);

  test('the flag is off by default and needs no master switch', () {
    CoreFlags.reset();
    expect(SwastuPlanService.enabled, isFalse);
    CoreFlags.setForTest({CoreFlags.copilotLoop: true});
    expect(SwastuPlanService.enabled, isTrue);
    expect(CoreFlags.isOn(CoreFlags.catalog), isFalse);
    expect(
        CoreFlags.parse({
          'flags': {'doctor_copilot_loop_enabled': true}
        }),
        {CoreFlags.copilotLoop: true});
  });

  testWidgets('flag off: no card and nothing asked of the gate', (tester) async {
    final plans = FakePlans(const SwastuPlanView());
    await pumpCard(tester, plans, enabled: null); // reads the remote flag: off
    expect(find.byKey(const ValueKey('swastu-plan-card')), findsNothing);
    expect(plans.calls, isEmpty);
  });

  test('the AI draft has its source and date; patient words are never in the plan text', () {
    final seed = swastuPlanSeed(brief, CopilotStrings.fallback);
    expect(seed.text, contains('Summary since 2026-11-20 (Swastu AI draft, checked by the doctor):'));
    expect(seed.text, contains('- Missed 2 doses this week'));
    expect(seed.text, isNot(contains('Knee pain')));
    expect(seed.text, isNot(contains('Can I walk')));
    expect(seed.sources, ['Swastu brief since 2026-11-20']);
  });

  testWidgets('patient-reported words are shown apart, quoted, with dates', (tester) async {
    final plans = FakePlans(const SwastuPlanView());
    await pumpCard(tester, plans);
    expect(find.byKey(const ValueKey('sp-patient-reported')), findsOneWidget);
    expect(find.text('"Knee pain on stairs" (2026-12-03)'), findsOneWidget);
    expect(find.text('"Can I walk after dinner?" (2026-12-02)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sp-start')));
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(find.byKey(const ValueKey('sp-text')));
    expect(field.controller!.text, isNot(contains('Knee pain')));
  });

  testWidgets('another doctor is refused', (tester) async {
    final plans = FakePlans(const SwastuPlanView())..loadError = const SwastuPlanException(403, 'no');
    await pumpCard(tester, plans);
    expect(find.text("Only the patient's own doctor can see this."), findsOneWidget);
  });

  testWidgets('draft vs approved: approve needs the tick and the confirmation; a new plan replaces the old',
      (tester) async {
    final plans = FakePlans(const SwastuPlanView(
        current: SwastuPlan(
            id: 1, status: 'approved', text: 'Old plan', validUntil: '2026-12-20', version: 1, sync: 'sent')));
    await pumpCard(tester, plans);
    await tester.tap(find.byKey(const ValueKey('sp-start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sp-ai-banner')), findsOneWidget);
    expect(find.textContaining('Sources: Swastu brief since 2026-11-20'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('sp-text')), 'Walk 20 minutes after dinner.');
    await tester.pumpAndSettle();
    // not reviewed: Approve does nothing
    await tester.tap(find.byKey(const ValueKey('sp-approve')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sp-reviewed')));
    await tester.pumpAndSettle();
    // cancel approves nothing
    await tester.tap(find.byKey(const ValueKey('sp-approve')));
    await tester.pumpAndSettle();
    expect(find.textContaining('this patient until 2027-01-07'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(plans.calls, ['load']);
    await tester.tap(find.byKey(const ValueKey('sp-approve')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sp-confirm-approve')));
    await tester.pumpAndSettle();
    expect(plans.calls, ['load', 'draft:true:true', 'approve:fp1']);
    expect(find.textContaining('Approved plan (version 2)'), findsOneWidget);
    expect(find.text('Old plan'), findsNothing);
    expect(find.byKey(const ValueKey('sp-sync-sent')), findsOneWidget);
  });

  testWidgets('reject asks first and keeps no text', (tester) async {
    final plans = FakePlans(const SwastuPlanView(
        draft: SwastuPlan(id: 3, status: 'draft', text: 'AI text', validUntil: '2026-12-30', aiDraft: true)));
    await pumpCard(tester, plans);
    expect(find.text('AI text'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sp-reject')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sp-confirm-reject')));
    await tester.pumpAndSettle();
    expect(plans.calls, ['load', 'reject']);
    expect(find.text('AI text'), findsNothing);
    expect(find.byKey(const ValueKey('sp-reject')), findsNothing);
  });

  test('every language has the new keys, translated', () {
    final keys = CopilotStrings.en.keys.where((k) => k.startsWith('copilot_sp_'));
    expect(keys.length, greaterThan(35));
    for (final f in Directory('lib/localization/language').listSync().whereType<File>()) {
      final map = jsonDecode(f.readAsStringSync().replaceFirst('﻿', '')) as Map;
      for (final k in keys) {
        expect(map[k], isA<String>(), reason: '$k in ${f.path}');
      }
    }
    for (final lang in ['ta', 'hi', 'ml', 'te', 'kn', 'mr', 'bn', 'gu', 'pa', 'or']) {
      final map = jsonDecode(File('lib/localization/language/$lang.json').readAsStringSync().replaceFirst('﻿', '')) as Map;
      for (final k in keys) {
        expect(map[k], isNot(CopilotStrings.en[k]), reason: '$k in $lang');
      }
    }
  });
}
