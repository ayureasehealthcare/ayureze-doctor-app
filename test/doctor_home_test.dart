import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 11, 28, 13, 10);

HomeVisit v(int id, String name, String time,
        {String date = '2026-11-28',
        String? status,
        String? type,
        int? userId,
        int? age}) =>
    HomeVisit(
        id: id,
        userId: userId ?? id + 100,
        name: name,
        date: date,
        time: time,
        status: status,
        type: type,
        age: age);

final today = [
  v(1, 'Asha Rao', '09:30 AM', status: 'complete', age: 41),
  v(2, 'Meena Iyer', '01:30 PM', type: 'video', age: 52),
  v(3, 'Ravi Kumar', '04:00 PM', type: 'clinic'),
  v(4, 'Sunita Shah', '06:15 PM', type: 'video'),
];
final coming = [
  v(5, 'Kiran Patel', '10:00 AM', date: '2026-11-29'),
  v(6, 'Asha Rao', '11:00 AM', date: '2026-12-02', userId: 101),
];

Future<void> pumpHome(WidgetTester tester,
    {int tab = 0,
    double scale = 1,
    Size size = const Size(390, 844),
    VoidCallback? onProfile,
    bool loadFailed = false,
    VoidCallback? onRetry,
    int? reviewCount = 18}) async {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: DoctorHomeView(
          tab: tab,
          onTab: (_) {},
          doctorName: 'Meena Rao',
          doctorPhoto: null,
          now: now,
          loading: false,
          today: today,
          comingUp: coming,
          patients: patientsFromVisits([...today, ...coming], now),
          earnings: '₹12,400',
          patientCount: 6,
          reviewCount: reviewCount,
          loadFailed: loadFailed,
          onRetry: onRetry,
          swastuNoticed: SwastuNoticedCard(
            load: () async => const [
              FollowupPatient(
                  patient: '9876543210',
                  appointmentId: 21,
                  name: 'Asha Rao',
                  reasons: ['Sugar high 3 times this week'],
                  reasonKinds: ['out_of_range']),
            ],
            onOpen: (_) {},
            onSeeAll: (_) {},
          ),
          onRefresh: () async {},
          onMenu: () {},
          onProfile: onProfile ?? () {},
          onOpenVisit: (_) {},
          onJoinCall: (_) {},
          onOpenPatient: (_) {},
          onSeeAllVisits: () {},
          quickActions: [
            HomeQuickAction('Schedule', AppIcons.clock, () {}),
            HomeQuickAction('Profile', AppIcons.profile, () {}),
            HomeQuickAction('Settings', AppIcons.settings, () {}),
          ],
          loadProgramme: (ref) async => ref == '101'
              ? const PatientProgramme(name: 'Joint ease', week: 3)
              : null,
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('patients come from their visits, once each, with the next visit', () {
    final patients = patientsFromVisits([
      ...today,
      ...coming,
      v(7, 'Old Visit', '10:00 AM', date: '2026-10-01')
    ], now);
    expect(patients.map((p) => p.name), [
      'Asha Rao',
      'Kiran Patel',
      'Meena Iyer',
      'Old Visit',
      'Ravi Kumar',
      'Sunita Shah'
    ]);
    final asha = patients.first;
    expect(asha.appointmentId, 6,
        reason: "Asha's next visit, not the finished one");
    expect(asha.lastVisit, DateTime(2026, 11, 28, 9, 30));
    expect(asha.age, 41);
    final old = patients.firstWhere((p) => p.name == 'Old Visit');
    expect(old.nextVisit, isNull);
    expect(old.appointmentId, 7);
  });

  test('a patient whose only visit was cancelled keeps a read-only row', () {
    final rows =
        patientsFromVisits([v(1, 'Gone', '10:00 AM', status: 'cancel')], now);
    expect(rows.map((p) => p.name), ['Gone']);
    final gone = rows.single;
    expect(gone.onlyCancelled, isTrue);
    expect(gone.cancelledVisit, DateTime(2026, 11, 28, 10));
    expect(gone.appointmentId, 1);
    expect(gone.nextVisit, isNull);
    expect(gone.lastVisit, isNull);
  });

  test('cancelled visits never count as a next or last visit', () {
    final rows = patientsFromVisits([
      v(1, 'Asha Rao', '09:30 AM', status: 'complete', userId: 7),
      v(2, 'Asha Rao', '10:00 AM',
          date: '2026-12-01', status: 'cancel', userId: 7),
      v(3, 'Old', '10:00 AM', date: '2026-11-01', status: 'cancel', userId: 8),
      v(4, 'Old', '10:00 AM', date: '2026-11-20', status: 'rejected', userId: 8),
    ], now);
    expect(rows.map((p) => p.name), ['Asha Rao', 'Old']);
    final asha = rows.first;
    expect(asha.onlyCancelled, isFalse);
    expect(asha.appointmentId, 1);
    expect(asha.nextVisit, isNull);
    final old = rows.last;
    expect(old.onlyCancelled, isTrue);
    expect(old.appointmentId, 4, reason: 'the latest cancelled visit');
  });

  testWidgets('a cancelled-only patient card says the visit was cancelled',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: PatientListCard(
          patient: HomePatient(
              name: 'Gone',
              userId: 9,
              appointmentId: 1,
              cancelledVisit: DateTime(2026, 11, 28, 10)),
          now: now,
          onTap: () {},
        ),
      ),
    ));
    expect(find.text('Visit cancelled 28 Nov'), findsOneWidget);
  });

  test('next visit skips the finished ones', () {
    expect(nextVisitOf(today, now)?.id, 2);
    expect(nextVisitOf([today.first], now), isNull);
  });

  test('initials and photos', () {
    expect(initialsOf('Asha Rao'), 'AR');
    expect(initialsOf('Dr. Meena'), 'M');
    expect(initialsOf(''), '?');
    expect(
        isRealPhoto('https://ayureze.org/public/images/upload/defaultUser.png'),
        isFalse);
    expect(isRealPhoto('https://ayureze.org/public/images/upload/abc.jpg'),
        isTrue);
    expect(doctorShortName('Dr. Meena Rao'), 'Dr Meena');
    expect(doctorShortName('N_A'), 'Doctor');
  });

  testWidgets(
      'Today: greeting, ring, next visit with Start visit and Join call, Swastu noticed',
      (tester) async {
    await pumpHome(tester);
    expect(find.text('Good afternoon, Dr\u00A0Meena'), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: '3 visits left today');
    expect(find.textContaining('NEXT · 1:30 PM · IN 20 MIN'), findsOneWidget);
    expect(find.text('Start visit'), findsOneWidget);
    expect(find.text('Join call'), findsOneWidget,
        reason: 'the next visit is a video visit');
    await tester.scrollUntilVisible(find.text('SWASTU NOTICED'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('SWASTU NOTICED'), findsOneWidget);
    expect(find.textContaining('Sugar high 3 times'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('₹12,400'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('₹12,400'), findsOneWidget);
  });

  testWidgets('tapping the avatar opens the profile', (tester) async {
    var opened = 0;
    await pumpHome(tester, onProfile: () => opened++);
    await tester.tap(find.descendant(
        of: find.byType(ClayIconButton), matching: find.byType(PersonAvatar)));
    expect(opened, 1);
  });

  testWidgets('Join call is offered only for a video visit', (tester) async {
    HomeVisit? started;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: NextVisitCard(
            visit: today[2], now: now, onStart: () => started = today[2]),
      ),
    ));
    expect(find.text('Join call'), findsNothing);
    await tester.tap(find.text('Start visit'));
    expect(started?.id, 3);
  });

  testWidgets('Patients: search and programme', (tester) async {
    await pumpHome(tester, tab: 1);
    expect(find.text('Your patients'), findsOneWidget);
    expect(find.text('Joint ease · Week 3 of 13'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'kir');
    await tester.pump();
    expect(find.text('Kiran Patel'), findsOneWidget);
    expect(find.text('Meena Iyer'), findsNothing);
  });

  for (final tab in [0, 1]) {
    testWidgets('tab $tab fits a small phone with bigger text', (tester) async {
      await pumpHome(tester, tab: tab, scale: 1.4, size: const Size(320, 640));
      await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Swastu noticed: open the first patient, or see all',
      (tester) async {
    FollowupPatient? opened;
    List<FollowupPatient>? all;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SwastuNoticedCard(
          load: () async => const [
            FollowupPatient(
                patient: '1',
                appointmentId: 9,
                name: 'Asha Rao',
                reasons: ['Opened urgent help'],
                reasonKinds: ['emergency']),
            FollowupPatient(
                patient: '2', name: 'Ravi Kumar', reasons: ['Missed doses']),
          ],
          onOpen: (p) => opened = p,
          onSeeAll: (rows) => all = rows,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('+1 more'), findsOneWidget);
    await tester.tap(find.text('Open'));
    expect(opened?.appointmentId, 9);
    await tester.tap(find.text('See all (2)'));
    expect(all, hasLength(2));
  });

  testWidgets('Swastu noticed with nothing to say', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SwastuNoticedCard(
              load: () async => const [], onOpen: (_) {}, onSeeAll: (_) {})),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing new from Swastu'), findsOneWidget);
  });

  testWidgets('OslerButton sizes to its label inside a Row instead of throwing',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Row(children: [
          OslerButton(text: 'Approve', onPressed: () => taps++),
          OslerButton(
              text: 'Cancel', customColor: Colors.red, onPressed: () {}),
        ]),
      ),
    ));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Approve'));
    expect(taps, 1);
  });

  testWidgets('a failed load shows an error with retry, not empty stats',
      (tester) async {
    var retried = 0;
    await pumpHome(tester, loadFailed: true, onRetry: () => retried++);
    expect(find.byKey(const ValueKey('home-load-failed')), findsOneWidget);
    // No "0 visits" chip nor stat tiles that would read as real numbers.
    expect(find.text('₹12,400'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('empty-state-action')));
    expect(retried, 1);
  });

  testWidgets('reviews that could not load read "—", not 0', (tester) async {
    await pumpHome(tester, reviewCount: null);
    await tester.scrollUntilVisible(find.text('—'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('—'), findsOneWidget);
  });
}
