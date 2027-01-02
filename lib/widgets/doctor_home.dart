import 'package:doctro/constant/desk_strings.dart';
import 'dart:math' as math;
import 'package:doctro/theme/motion.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/helpers/appointment_filters.dart';
import 'package:doctro/helpers/appointment_time.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home_lively.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:intl/intl.dart';

/// One visit as the home screen shows it.
class HomeVisit {
  final int? id;
  final int? userId;
  final String name;
  final String? photo;
  final String? date;
  final String? time;
  final String? status;
  final String? type;
  final int? age;

  const HomeVisit({
    this.id,
    this.userId,
    required this.name,
    this.photo,
    this.date,
    this.time,
    this.status,
    this.type,
    this.age,
  });

  DateTime get at => appointmentDateTime(date, time);

  bool get done {
    final s = (status ?? '').toLowerCase();
    return s == 'complete' || s == 'completed';
  }

  bool get cancelled => isCancelledStatus(status);

  bool get isVideo => (type ?? '').toLowerCase() == 'video';
}

/// One patient on the Patients tab, from their visits.
class HomePatient {
  final String name;
  final int? userId;
  final String? photo;
  final int? age;

  /// The visit to open: the next one, else the latest.
  final int? appointmentId;
  final DateTime? nextVisit;
  final DateTime? lastVisit;

  /// Set only when every visit of this patient was cancelled: when the
  /// latest one was booked for. The row stays so the doctor still finds the
  /// patient; [appointmentId] is then that cancelled visit, which opens
  /// read-only (no prescribing on a cancelled visit).
  final DateTime? cancelledVisit;

  const HomePatient({
    required this.name,
    this.userId,
    this.photo,
    this.age,
    this.appointmentId,
    this.nextVisit,
    this.lastVisit,
    this.cancelledVisit,
  });

  bool get onlyCancelled => cancelledVisit != null;

  /// The patient for the co-pilot (programme, brief).
  String? get copilotRef => copilotPatientRef(userId: userId);
}

/// Patients from visits, one row each (by user id, else by name): the next
/// visit to come, else the latest one. Cancelled visits never count as the
/// next or last visit; a patient whose visits were all cancelled keeps a
/// row marked [HomePatient.cancelledVisit]. Sorted by name.
List<HomePatient> patientsFromVisits(Iterable<HomeVisit> visits, DateTime now) {
  final groups = <String, List<HomeVisit>>{};
  final cancelledOnly = <String, List<HomeVisit>>{};
  for (final v in visits) {
    final key =
        v.userId != null ? 'u${v.userId}' : 'n${v.name.trim().toLowerCase()}';
    (v.cancelled ? cancelledOnly : groups).putIfAbsent(key, () => []).add(v);
  }
  cancelledOnly.removeWhere((key, _) => groups.containsKey(key));
  final out = <HomePatient>[];
  for (final list in cancelledOnly.values) {
    list.sort((a, b) => a.at.compareTo(b.at));
    final pick = list.last;
    out.add(HomePatient(
      name: pick.name,
      userId: pick.userId,
      photo: list.lastWhere((v) => isRealPhoto(v.photo), orElse: () => pick)
          .photo,
      age: list.lastWhere((v) => v.age != null, orElse: () => pick).age,
      appointmentId: pick.id,
      cancelledVisit: pick.at,
    ));
  }
  for (final list in groups.values) {
    list.sort((a, b) => a.at.compareTo(b.at));
    final upcoming = list
        .where((v) =>
            !v.done && !v.at.isBefore(now.subtract(const Duration(hours: 1))))
        .toList();
    final past = list.where((v) => v.at.isBefore(now)).toList();
    final pick = upcoming.isNotEmpty ? upcoming.first : list.last;
    final withPhoto =
        list.lastWhere((v) => isRealPhoto(v.photo), orElse: () => pick);
    out.add(HomePatient(
      name: pick.name,
      userId: pick.userId,
      photo: withPhoto.photo,
      age: list.lastWhere((v) => v.age != null, orElse: () => pick).age,
      appointmentId: pick.id,
      nextVisit: upcoming.isNotEmpty ? upcoming.first.at : null,
      lastVisit: past.isNotEmpty ? past.last.at : null,
    ));
  }
  out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return out;
}

/// The visit to show as "next": the first one not done that hasn't ended
/// (a visit started up to 30 minutes ago still counts).
HomeVisit? nextVisitOf(List<HomeVisit> visits, DateTime now) {
  final sorted = [...visits]..sort((a, b) => a.at.compareTo(b.at));
  for (final v in sorted) {
    if (v.done || v.cancelled) continue;
    if (v.at.isAfter(now.subtract(const Duration(minutes: 30)))) return v;
  }
  return null;
}

String greetingFor(BuildContext context, DateTime now) {
  if (now.hour < 12)
    return tr(context, AppString.home_good_morning, 'Good morning');
  if (now.hour < 17)
    return tr(context, AppString.home_good_afternoon, 'Good afternoon');
  return tr(context, AppString.home_good_evening, 'Good evening');
}

/// The home's greeting: "Good morning, Dr Meena". Before the stored name is
/// read ([name] null) the greeting alone, so "Good morning, Doctor" does not
/// flash before the doctor's own name.
String homeGreeting(BuildContext context, DateTime now, String? name) {
  final hello = greetingFor(context, now);
  if (name == null) return hello;
  return '$hello, ${doctorShortName(name).replaceFirst(' ', '\u00A0')}';
}

/// Room under the home's lists: the last tiles end above the Astra button
/// (56, pulsing to 1.15x, 16 above the edge) and the phone's navigation
/// bar, whose inset the home does not take (SafeArea bottom: false).
double homeListBottom(BuildContext context) =>
    110 + MediaQuery.paddingOf(context).bottom;

/// "Dr Meena" from the stored name ("Meena Rao", "Dr. Meena Rao").
String doctorShortName(String? name) {
  final cleaned = (name ?? '')
      .replaceAll(RegExp(r'^\s*dr\.?\s*', caseSensitive: false), '')
      .trim();
  if (cleaned.isEmpty || cleaned == 'N_A') return 'Doctor';
  return 'Dr ${cleaned.split(RegExp(r'\s+')).first}';
}

/// The doctor's home: a Today | Patients switch.
class DoctorHomeView extends StatelessWidget {
  final int tab;
  final ValueChanged<int> onTab;
  final String? doctorName;
  final String? doctorPhoto;
  final DateTime now;
  final bool loading;
  final List<HomeVisit> today;
  final List<HomeVisit> comingUp;
  final List<HomePatient> patients;
  final String earnings;
  final int patientCount;

  /// Null when the reviews couldn't be loaded (shown as "—", not 0).
  final int? reviewCount;

  /// Today's visits couldn't be loaded: an error with [onRetry] shows in
  /// place of the visit ring and stats, not "no visits".
  final bool loadFailed;
  final VoidCallback? onRetry;
  final Widget swastuNoticed;
  final Future<void> Function() onRefresh;
  final VoidCallback onMenu;
  final VoidCallback onProfile;
  final void Function(HomeVisit visit) onOpenVisit;
  final void Function(HomeVisit visit) onJoinCall;
  final void Function(HomePatient patient) onOpenPatient;
  final VoidCallback onSeeAllVisits;
  final List<HomeQuickAction> quickActions;
  final Future<PatientProgramme?> Function(String patientRef)? loadProgramme;

  const DoctorHomeView({
    super.key,
    required this.tab,
    required this.onTab,
    required this.doctorName,
    required this.doctorPhoto,
    required this.now,
    required this.loading,
    required this.today,
    required this.comingUp,
    required this.patients,
    required this.earnings,
    required this.patientCount,
    required this.reviewCount,
    required this.swastuNoticed,
    this.loadFailed = false,
    this.onRetry,
    required this.onRefresh,
    required this.onMenu,
    required this.onProfile,
    required this.onOpenVisit,
    required this.onJoinCall,
    required this.onOpenPatient,
    required this.onSeeAllVisits,
    this.quickActions = const [],
    this.loadProgramme,
  });

  @override
  Widget build(BuildContext context) {
    return ClayBackground(
      sky: LivelySky.sunny,
      child: SafeArea(
        bottom: false,
        child: Column(children: [
          // The bar keeps its size on big text, like a system bar.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: Row(children: [
                ClayIconButton(
                    icon: AppIcons.menu,
                    tooltip: CopilotStrings.of(context)(CopilotStrings.menu),
                    onTap: onMenu),
                const SizedBox(width: 10),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: ClaySegmented(
                        labels: [
                          tr(context, AppString.home_tab_today, 'Today'),
                          tr(context, AppString.home_tab_patients, 'Patients'),
                        ],
                        icons: const [
                          AppIcons.eventAvailable,
                          AppIcons.peopleAlt
                        ],
                        index: tab,
                        onChanged: onTab,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ClayIconButton(
                  tooltip: CopilotStrings.of(context)(CopilotStrings.profile),
                  onTap: onProfile,
                  child: PersonAvatar(
                      name: doctorName, imageUrl: doctorPhoto, size: 40),
                ),
              ]),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: onRefresh,
              color: Clay.green2,
              child: tab == 0
                  ? (LivelyUi.on ? _livelyToday(context) : _today(context))
                  : _patients(context),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _today(BuildContext context) {
    final visitsLabel =
        tr(context, AppString.home_visits_today, 'visits today');
    final next = nextVisitOf(today, now);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, homeListBottom(context)),
      children: [
        Text(
          homeGreeting(context, now, doctorName),
          textAlign: TextAlign.center,
          style: Clay.heading(30),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            ClayChip(DateFormat('EEE d MMM').format(now),
                icon: AppIcons.calendarToday),
            if (!loadFailed)
              ClayChip('${today.length} $visitsLabel', icon: AppIcons.schedule),
          ],
        ),
        const SizedBox(height: 6),
        if (loadFailed && !loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ClayEmptyState(
              key: const ValueKey('home-load-failed'),
              icon: 'calendar',
              message: tr(context, 'load_failed',
                  "Couldn't load. Check your internet and try again."),
              actionLabel: tr(context, 'load_retry', 'Try again'),
              onAction: onRetry,
            ),
          )
        else if (loading && today.isEmpty)
          const PolishedLoading(
            fallback: Padding(
              padding: EdgeInsets.symmetric(vertical: 80),
              child:
                  Center(child: CircularProgressIndicator(color: Clay.green2)),
            ),
          )
        else
          VisitRing(visits: today, now: now),
        const SizedBox(height: 4),
        if (next != null)
          NextVisitCard(
            visit: next,
            now: now,
            onStart: () => onOpenVisit(next),
            onJoinCall: next.isVideo ? () => onJoinCall(next) : null,
          )
        else if (comingUp.isNotEmpty)
          NextVisitCard(
            visit: comingUp.first,
            now: now,
            onStart: () => onOpenVisit(comingUp.first),
            onJoinCall: comingUp.first.isVideo
                ? () => onJoinCall(comingUp.first)
                : null,
          ),
        const SizedBox(height: 14),
        swastuNoticed,
        const SizedBox(height: 14),
        if (!loadFailed) _stats(context),
        if (quickActions.isNotEmpty) ...[
          const SizedBox(height: 14),
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 0; i < quickActions.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(child: _QuickActionTile(action: quickActions[i])),
              ],
            ]),
          ),
        ],
        if (comingUp.isNotEmpty) ...[
          const SizedBox(height: 18),
          ClaySectionTitle(
            tr(context, AppString.home_coming_up, 'Coming up'),
            action: tr(context, AppString.home_see_all, 'See all'),
            onAction: onSeeAllVisits,
          ),
          // First load only (once a run): 50 ms apart; flag off, as is.
          for (final (i, v) in comingUp.take(5).indexed)
            StaggerIn(
              index: i,
              scope: 'home-coming-up',
              child: _ComingUpRow(visit: v, onTap: () => onOpenVisit(v)),
            ),
        ],
      ],
    );
  }

  /// The Today page in the Lively look: the same pieces as [_today], as
  /// colour blocks on the sunny sky.
  Widget _livelyToday(BuildContext context) {
    final visitsLabel =
        tr(context, AppString.home_visits_today, 'visits today');
    final next = nextVisitOf(today, now);
    final nextVisit = next ?? (comingUp.isNotEmpty ? comingUp.first : null);
    const actionBlocks = [
      LivelyBlock.coral,
      LivelyBlock.lavender,
      LivelyBlock.mint,
      LivelyBlock.paleBlue,
    ];
    const upBlocks = [
      LivelyBlock.orange,
      null,
      LivelyBlock.lavender,
      null,
      LivelyBlock.mint,
    ];
    Widget grid(List<Widget> cells) {
      final rows = <Widget>[];
      for (var i = 0; i < cells.length; i += 2) {
        if (i > 0) rows.add(const SizedBox(height: 12));
        rows.add(IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: cells[i]),
            const SizedBox(width: 12),
            Expanded(
                child: i + 1 < cells.length
                    ? cells[i + 1]
                    : const SizedBox.shrink()),
          ]),
        ));
      }
      return Column(children: rows);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 6, 16, homeListBottom(context)),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Semantics(
            header: true,
            child: Text(
              homeGreeting(context, now, doctorName),
              style: Lively.heading(34),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            [
              DateFormat('EEE d MMM').format(now),
              if (!loadFailed) '${today.length} $visitsLabel',
            ].join(' · '),
            style: Clay.text(15.5, color: Lively.ink, weight: FontWeight.w700)
                .copyWith(fontFeatures: Clay.tabular),
          ),
        ),
        const SizedBox(height: 8),
        if (loadFailed && !loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ClayEmptyState(
              key: const ValueKey('home-load-failed'),
              icon: 'calendar',
              message: tr(context, 'load_failed',
                  "Couldn't load. Check your internet and try again."),
              actionLabel: tr(context, 'load_retry', 'Try again'),
              onAction: onRetry,
            ),
          )
        else if (loading && today.isEmpty)
          PolishedLoading(
            fallback: Padding(
              padding: const EdgeInsets.symmetric(vertical: 80),
              child: Center(
                  child: CircularProgressIndicator(color: Lively.pineInk)),
            ),
          )
        else
          VisitRing(visits: today, now: now),
        const SizedBox(height: 6),
        if (nextVisit != null)
          LivelyNextVisitCard(
            visit: nextVisit,
            now: now,
            onStart: () => onOpenVisit(nextVisit),
            onJoinCall: nextVisit.isVideo ? () => onJoinCall(nextVisit) : null,
          ),
        const SizedBox(height: 14),
        swastuNoticed,
        const SizedBox(height: 14),
        if (!loadFailed)
          grid([
            LivelyStatBlock(
                block: LivelyBlock.lime,
                icon: AppIcons.appointment,
                value: '${today.length}',
                label: tr(context, AppString.dashboard_today_appointments,
                    "Today's visits")),
            LivelyStatBlock(
                block: LivelyBlock.indigo,
                icon: AppIcons.wallet,
                value: earnings,
                label:
                    tr(context, AppString.dashboard_total_revenue, 'Earnings')),
            LivelyStatBlock(
                block: LivelyBlock.blue,
                icon: AppIcons.peopleAlt,
                value: '$patientCount',
                label: tr(context, AppString.dashboard_active_patients,
                    'Active patients')),
            LivelyStatBlock(
                block: LivelyBlock.yellow,
                icon: AppIcons.star,
                value: reviewCount == null ? '—' : '$reviewCount',
                label: tr(context, AppString.dashboard_feedbacks, 'Reviews')),
          ]),
        if (quickActions.isNotEmpty) ...[
          const SizedBox(height: 12),
          grid([
            for (final (i, a) in quickActions.indexed)
              LivelyActionTile(
                  block: actionBlocks[i % actionBlocks.length], action: a),
          ]),
        ],
        if (comingUp.isNotEmpty) ...[
          const SizedBox(height: 16),
          ClaySectionTitle(
            tr(context, AppString.home_coming_up, 'Coming up'),
            action: tr(context, AppString.home_see_all, 'See all'),
            onAction: onSeeAllVisits,
          ),
          const SizedBox(height: 4),
          grid([
            for (final (i, v) in comingUp.take(5).indexed)
              StaggerIn(
                index: i,
                scope: 'home-coming-up',
                child: LivelyComingUpBlock(
                    visit: v,
                    now: now,
                    block: upBlocks[i % upBlocks.length],
                    onTap: () => onOpenVisit(v)),
              ),
          ]),
        ],
      ],
    );
  }

  Widget _stats(BuildContext context) {
    final tiles = [
      _StatTile(
          icon: 'doctor',
          value: '${today.length}',
          label: tr(context, AppString.dashboard_today_appointments,
              "Today's visits")),
      _StatTile(
          icon: 'coins',
          value: earnings,
          label: tr(context, AppString.dashboard_total_revenue, 'Earnings')),
      _StatTile(
          icon: 'records',
          value: '$patientCount',
          label: tr(
              context, AppString.dashboard_active_patients, 'Active patients')),
      _StatTile(
          icon: 'star',
          value: reviewCount == null ? '—' : '$reviewCount',
          label: tr(context, AppString.dashboard_feedbacks, 'Reviews')),
    ];
    Widget pair(Widget a, Widget b) => IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(child: a),
            const SizedBox(width: 12),
            Expanded(child: b),
          ]),
        );
    return Column(children: [
      pair(tiles[0], tiles[1]),
      const SizedBox(height: 12),
      pair(tiles[2], tiles[3]),
    ]);
  }

  Widget _patients(BuildContext context) {
    return PatientsTab(
      patients: patients,
      now: now,
      loading: loading,
      loadFailed: loadFailed,
      onRetry: onRetry,
      onOpen: onOpenPatient,
      loadProgramme: loadProgramme,
    );
  }
}

class HomeQuickAction {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const HomeQuickAction(this.label, this.icon, this.onTap);
}

class _QuickActionTile extends StatelessWidget {
  final HomeQuickAction action;
  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: action.onTap,
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconTile(action.icon, size: 40, iconSize: 21),
            const SizedBox(height: 8),
            Text(action.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(12.5, weight: FontWeight.w700)),
          ]),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String icon;
  final String value;
  final String label;
  const _StatTile(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(children: [
        ClayIcon(icon, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: Clay.text(21, weight: FontWeight.w700)
                          .copyWith(fontFeatures: Clay.tabular)),
                ),
                const SizedBox(height: 2),
                if (!label.trim().contains(' '))
                  FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(label,
                          maxLines: 1,
                          style: Clay.text(12,
                              color: Clay.muted, weight: FontWeight.w600)))
                else
                  Text(label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Clay.text(12,
                          color: Clay.muted, weight: FontWeight.w600)),
              ]),
        ),
      ]),
    );
  }
}

class _ComingUpRow extends StatelessWidget {
  final HomeVisit visit;
  final VoidCallback onTap;
  const _ComingUpRow({required this.visit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final at = visit.at;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      radius: 22,
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 52,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
              color: Clay.mint, borderRadius: BorderRadius.circular(16)),
          child: Column(children: [
            Text(DateFormat('d').format(at),
                style: Clay.heading(22, color: Clay.deep)),
            Text(DateFormat('MMM').format(at).toUpperCase(),
                style: Clay.label(color: Clay.deep, size: 10.5)),
          ]),
        ),
        const SizedBox(width: 12),
        PersonAvatar(name: visit.name, imageUrl: visit.photo, size: 42),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(visit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(15.5, weight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(
              [
                visit.time ?? '',
                if (visit.type != null && visit.type!.isNotEmpty)
                  visit.isVideo
                      ? tr(context, AppString.home_video, 'Video')
                      : tr(context, AppString.home_clinic, 'Clinic'),
              ].where((s) => s.isNotEmpty).join(' · '),
              style: Clay.text(13, color: Clay.muted)
                  .copyWith(fontFeatures: Clay.tabular),
            ),
          ]),
        ),
        AppIcon(AppIcons.chevronRight, color: Clay.muted),
      ]),
    );
  }
}

/// Today's visits on a ring from morning to evening: done ones ticked, the
/// next one highlighted, the time so far filled in orange.
class VisitRing extends StatelessWidget {
  final List<HomeVisit> visits;
  final DateTime now;
  const VisitRing({super.key, required this.visits, required this.now});

  // Degrees, 0 = 3 o'clock, clockwise. Lively: the sun's path, a half
  // arch from morning (left) to evening (right).
  static double get _start => LivelyUi.on ? 180 : 135;
  static double get _sweep => LivelyUi.on ? 180 : 270;

  @override
  Widget build(BuildContext context) {
    final sorted = [...visits]..sort((a, b) => a.at.compareTo(b.at));
    final day = DateTime(now.year, now.month, now.day);
    var from = day.add(const Duration(hours: 8));
    var to = day.add(const Duration(hours: 20));
    if (sorted.isNotEmpty) {
      final first = sorted.first.at, last = sorted.last.at;
      if (first.isBefore(from) && first.year > 1970)
        from = DateTime(first.year, first.month, first.day, first.hour);
      if (last.isAfter(to))
        to = DateTime(
            last.year, last.month, last.day, math.min(23, last.hour + 1));
    }
    double frac(DateTime t) {
      final total = to.difference(from).inMinutes;
      if (total <= 0) return 0;
      return (t.difference(from).inMinutes / total).clamp(0.0, 1.0);
    }

    final next = nextVisitOf(visits, now);
    final left = visits.where((v) => !v.done).length;
    return LayoutBuilder(builder: (context, c) {
      final size = math.min(c.maxWidth, 330.0);
      final arch = LivelyUi.on;
      final radius = size / 2 - (arch ? 64 : 58);
      final center = Offset(size / 2, size / 2);
      Offset at(double f) {
        final a = (_start + _sweep * f) * math.pi / 180;
        return center + Offset(math.cos(a), math.sin(a)) * radius;
      }

      final markers = <Widget>[];
      final labels = <Widget>[];
      double? lastLabelled;
      for (final v in sorted) {
        final f = frac(v.at);
        final isNext = identical(v, next);
        final m = isNext ? 50.0 : 40.0;
        final p = at(f);
        markers.add(Positioned(
          left: p.dx - m / 2,
          top: p.dy - m / 2,
          child: _RingMarker(visit: v, isNext: isNext, size: m),
        ));
        final angleGap =
            lastLabelled == null ? 999 : (f - lastLabelled) * _sweep;
        if (sorted.length <= 8 && (angleGap > 16 || isNext)) {
          lastLabelled = f;
          final a = (_start + _sweep * f) * math.pi / 180;
          final lp = center +
              Offset(math.cos(a), math.sin(a)) *
                  (radius + m / 2 + (arch ? 16 : 24)) +
              (arch && math.sin(a).abs() < 0.5
                  ? Offset(0, 22 + m / 2 - 8)
                  : Offset.zero);
          labels.add(Positioned(
            left: lp.dx - 34,
            top: lp.dy - 11,
            width: 68,
            child: Text(
              DateFormat('h:mm').format(v.at),
              textAlign: TextAlign.center,
              maxLines: 1,
              style: Clay.text(13,
                  color: isNext ? Clay.ink : Clay.muted,
                  weight: FontWeight.w700),
            ),
          ));
        }
      }
      final nowF = frac(now);
      final nowP = at(nowF);
      return Center(
        child: SizedBox(
          width: size,
          height: size * (arch ? 0.68 : 0.86),
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(
              child: CustomPaint(
                  painter: _RingPainter(
                      center: center, radius: radius, progress: nowF)),
            ),
            if (nowF > 0 && nowF < 1 && arch)
              Positioned(
                left: nowP.dx - 15,
                top: nowP.dy - 15,
                child: ExcludeSemantics(
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFF2703C),
                      border: Border.all(color: Lively.card, width: 3),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x88FFD76A),
                            blurRadius: 16,
                            spreadRadius: 6)
                      ],
                    ),
                  ),
                ),
              )
            else if (nowF > 0 && nowF < 1)
              Positioned(
                left: nowP.dx - 9,
                top: nowP.dy - 9,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Clay.orange,
                    border: Border.all(color: AppLook.rim(1.0), width: 3),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x66F08A4B),
                          blurRadius: 12,
                          spreadRadius: 4)
                    ],
                  ),
                ),
              ),
            ...labels,
            ...markers,
            Positioned(
              left: center.dx - radius + 30,
              width: (radius - 30) * 2,
              top: center.dy - radius + (arch ? 36 : 30),
              height: arch ? radius + 4 : (radius - 30) * 2,
              child: Center(child: _ringCenter(context, left)),
            ),
          ]),
        ),
      );
    });
  }

  Widget _ringCenter(BuildContext context, int left) {
    // Small phones and large text: the centre scales down to fit the ring.
    if (visits.isEmpty) {
      return FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const ClayIcon('doctor', size: 64),
            const SizedBox(height: 6),
            Text(
                tr(context, AppString.dashboard_no_appointments_today,
                    'No visits today'),
                textAlign: TextAlign.center,
                maxLines: 2,
                style:
                    Clay.text(14, color: Clay.muted, weight: FontWeight.w600)),
          ]));
    }
    if (left == 0) {
      return FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, gradient: Clay.greenFace),
              child:
                  const AppIcon(AppIcons.check, color: Colors.white, size: 32),
            ),
            const SizedBox(height: 8),
            Text(tr(context, AppString.home_all_done, 'All done for today'),
                textAlign: TextAlign.center,
                maxLines: 2,
                style:
                    Clay.text(14, color: Clay.muted, weight: FontWeight.w600)),
          ]));
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$left',
            style: Clay.heading(64, color: Clay.deep)
                .copyWith(fontFeatures: Clay.tabular)),
        Text(tr(context, AppString.home_left_today, 'left today'),
            style: Clay.text(14, color: Clay.muted, weight: FontWeight.w600)),
        // The day's total is in the chip above the ring; not repeated here.
      ]),
    );
  }
}

class _RingMarker extends StatelessWidget {
  final HomeVisit visit;
  final bool isNext;
  final double size;
  const _RingMarker(
      {required this.visit, required this.isNext, required this.size});

  @override
  Widget build(BuildContext context) {
    if (LivelyUi.on) {
      // Lively: done is a dark-green disc with a tick; the next one a white
      // disc with a thick dark-green ring; the rest plain white discs.
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: visit.done ? Lively.pine : Lively.card,
          border: Border.all(
              color: visit.done || isNext ? Lively.pine : Lively.card,
              width: isNext ? 3.5 : 2.5),
          boxShadow: Lively.lift,
        ),
        alignment: Alignment.center,
        child: AppIcon(
            visit.done
                ? AppIcons.check
                : (visit.isVideo ? AppIcons.videocam : AppIcons.doctor),
            size: size * 0.46,
            color: visit.done ? Colors.white : Lively.pineInk),
      );
    }
    if (visit.done) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: Clay.greenFace,
          border: Border.all(color: AppLook.rim(1.0), width: 3),
          boxShadow: Clay.softShadow,
        ),
        child: const AppIcon(AppIcons.check, color: Colors.white, size: 20),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(isNext ? 9 : 8),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppLook.card,
        border: Border.all(
            color: isNext ? Clay.deep : AppLook.adapt(const Color(0xFFEDF0EA)),
            width: isNext ? 3.5 : 2),
        boxShadow: [
          if (isNext)
            const BoxShadow(
                color: Color(0x331D4A36), blurRadius: 0, spreadRadius: 7),
          ...Clay.softShadow,
        ],
      ),
      child: ClayIcon(visit.isVideo ? 'call' : 'doctor', size: size),
    );
  }
}

class _RingPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final double progress;
  _RingPainter(
      {required this.center, required this.radius, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final start = VisitRing._start * math.pi / 180;
    final sweep = VisitRing._sweep * math.pi / 180;
    if (LivelyUi.on) {
      // Lively: a white path, the day so far in orange.
      final track = Paint()
        ..color = Colors.white.withValues(alpha: AppLook.dark ? 0.25 : 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start, sweep, false, track);
      if (progress > 0) {
        final fill = Paint()
          ..color = const Color(0xFFF2703C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(rect, start, sweep * progress, false, fill);
      }
      return;
    }
    final glow = Paint()
      ..color = AppLook.adapt(const Color(0x141D4A36))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(rect.shift(const Offset(0, 4)), start, sweep, false, glow);
    final track = Paint()
      ..color = AppLook.glass(0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, start, sweep, false, track);
    if (progress > 0) {
      final fill = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: math.pi * 2,
          colors: [
            AppLook.adapt(const Color(0xFFF6B27C)),
            AppLook.adapt(const Color(0xFFEF7D3C)),
            AppLook.adapt(const Color(0xFFF6B27C))
          ],
          transform: GradientRotation(start),
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, start, sweep * progress, false, fill);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.radius != radius || old.center != center;
}

/// "NEXT · 7:45 PM · IN 20 MIN": who is next, with Start visit / Join call.
class NextVisitCard extends StatelessWidget {
  final HomeVisit visit;
  final DateTime now;
  final VoidCallback onStart;
  final VoidCallback? onJoinCall;
  const NextVisitCard(
      {super.key,
      required this.visit,
      required this.now,
      required this.onStart,
      this.onJoinCall});

  @override
  Widget build(BuildContext context) {
    final at = visit.at;
    final minutes = at.difference(now).inMinutes;
    final sameDay =
        at.year == now.year && at.month == now.month && at.day == now.day;
    final when = <String>[
      tr(context, AppString.home_next, 'Next'),
      if (!sameDay) DateFormat('EEE d MMM').format(at),
      DateFormat('h:mm a').format(at),
      if (sameDay && minutes <= 0) tr(context, AppString.home_now, 'now'),
      if (sameDay && minutes > 0 && minutes < 180)
        tr(context, AppString.home_in_minutes, 'in %s min')
            .replaceAll('%s', '$minutes'),
    ].join(' · ').toUpperCase();
    final sub = [
      if (visit.type != null && visit.type!.isNotEmpty)
        visit.isVideo
            ? tr(context, AppString.home_video, 'Video')
            : tr(context, AppString.home_clinic, 'Clinic'),
      if (visit.age != null)
        '${tr(context, AppString.home_age, 'Age')} ${visit.age}',
    ].join(' · ');
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          PersonAvatar(name: visit.name, imageUrl: visit.photo, size: 58),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(when,
                  style: Clay.label().copyWith(fontFeatures: Clay.tabular)),
              const SizedBox(height: 3),
              Text(visit.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Clay.text(19, weight: FontWeight.w700)),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(sub, style: Clay.text(14, color: Clay.muted)),
              ],
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          ClayButton(
            label: tr(context, AppString.home_start_visit, 'Start visit'),
            icon: AppIcons.playArrow,
            onPressed: onStart,
          ),
          if (onJoinCall != null)
            ClayButton(
              label: tr(context, AppString.home_join_call, 'Join call'),
              tone: ClayTone.white,
              leading: const ClayIcon('call', size: 20),
              onPressed: onJoinCall,
            ),
        ]),
      ]),
    );
  }
}

/// "Swastu noticed": the co-pilot's flags about the doctor's patients (the
/// follow-up queue), with Swastu, since this is Swastu speaking.
class SwastuNoticedCard extends StatefulWidget {
  final Future<List<FollowupPatient>> Function()? load;
  final void Function(FollowupPatient patient) onOpen;
  final void Function(List<FollowupPatient> rows) onSeeAll;

  const SwastuNoticedCard(
      {super.key, this.load, required this.onOpen, required this.onSeeAll});

  @override
  State<SwastuNoticedCard> createState() => _SwastuNoticedCardState();
}

class _SwastuNoticedCardState extends State<SwastuNoticedCard> {
  List<FollowupPatient>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    if (mounted) setState(() => _error = null);
    try {
      final rows = await (widget.load ?? CopilotService().followups)();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final urgent = rows != null && rows.any((r) => r.urgent);
    final first = rows == null || rows.isEmpty ? null : rows.first;
    Widget body;
    if (_error != null && rows == null) {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_error!, style: Clay.text(14, color: Clay.muted)),
        const SizedBox(height: 10),
        ClayButton(
            label: CopilotStrings.of(context)(CopilotStrings.retry),
            small: true,
            tone: ClayTone.white,
            onPressed: _fetch),
      ]);
    } else if (rows == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: LinearProgressIndicator(
            minHeight: 2,
            color: Clay.green2,
            backgroundColor: Colors.transparent),
      );
    } else if (first == null) {
      body = Text(
          tr(context, AppString.home_swastu_quiet,
              'Nothing new from Swastu about your patients in the last 14 days.'),
          style: Clay.text(15, height: 1.35));
    } else {
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: first.name,
                style: Clay.text(16, weight: FontWeight.w700)),
            TextSpan(
                text: ': ${first.reasons.take(2).join(', ')}',
                style: Clay.text(16, height: 1.35)),
          ]),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (rows.length > 1) ...[
          const SizedBox(height: 4),
          Text(
              DeskStrings.count(rows.length - 1, DeskStrings.moreOne,
                  DeskStrings.more, DeskStrings.of(context)),
              style:
                  Clay.text(13.5, color: Clay.muted, weight: FontWeight.w600)),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          if (first.appointmentId != null)
            ClayButton(
              label: tr(context, AppString.home_open, 'Open'),
              small: true,
              onPressed: () => widget.onOpen(first),
            ),
          ClayButton(
            label:
                '${tr(context, AppString.home_see_all, 'See all')} (${rows.length})',
            small: true,
            tone: ClayTone.white,
            onPressed: () => widget.onSeeAll(rows),
          ),
        ]),
      ]);
    }
    return GlassCard(
      key: const ValueKey('swastu-noticed'),
      padding: const EdgeInsets.all(16),
      tint: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          AppLook.adapt(const Color(0xFFFFF8EC)),
          AppLook.adapt(const Color(0xFFFDEBD7))
        ],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SwastuAvatar(
            mood: first == null ? 'happy' : (urgent ? 'concerned' : 'thinking'),
            size: 56),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                tr(context, AppString.home_swastu_noticed, 'Swastu noticed')
                    .toUpperCase(),
                style: Clay.label(color: urgent ? Clay.red : Clay.accent)),
            const SizedBox(height: 6),
            body,
          ]),
        ),
      ]),
    );
  }
}

/// The Patients tab: search and one card per patient.
class PatientsTab extends StatefulWidget {
  final List<HomePatient> patients;
  final DateTime now;
  final bool loading;

  /// The visits couldn't be loaded: an error with [onRetry], not "no
  /// patients".
  final bool loadFailed;
  final VoidCallback? onRetry;
  final void Function(HomePatient patient) onOpen;
  final Future<PatientProgramme?> Function(String patientRef)? loadProgramme;

  const PatientsTab({
    super.key,
    required this.patients,
    required this.now,
    required this.loading,
    this.loadFailed = false,
    this.onRetry,
    required this.onOpen,
    this.loadProgramme,
  });

  @override
  State<PatientsTab> createState() => _PatientsTabState();
}

class _PatientsTabState extends State<PatientsTab> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.patients
        : widget.patients
            .where((p) => p.name.toLowerCase().contains(q))
            .toList();
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 8, 16, homeListBottom(context)),
      children: [
        Text(DateFormat('EEE d MMM').format(widget.now).toUpperCase(),
            style: Clay.label(color: Clay.muted)),
        const SizedBox(height: 2),
        Text(tr(context, AppString.home_your_patients, 'Your patients'),
            style: Clay.heading(32)),
        const SizedBox(height: 14),
        // Lively: the shared Lively search pill (flag off: as before).
        if (LivelyUi.on)
          LivelySearchField(
            key: const ValueKey('patients-search-lively'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            textCapitalization: TextCapitalization.words,
            hint: tr(context, AppString.home_search_patients,
                'Search patients'),
            moreHints: [
              tr(context, 'lively_try_patient_name', 'Try a patient’s name'),
              tr(context, 'lively_try_patient_phone', 'Try a phone number'),
            ],
            clearLabel: tr(context, 'lively_clear_search', 'Clear search'),
          )
        else
        Container(
          decoration: LivelyUi.on
              ? BoxDecoration(
                  color: Lively.card,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: Lively.lift)
              : BoxDecoration(
                  color: AppLook.card.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppLook.rim(1.0), width: 1.4),
                  boxShadow: Clay.softShadow,
                ),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(children: [
            AppIcon(AppIcons.search, color: Clay.muted),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: Clay.text(16),
                decoration: InputDecoration(
                  hintText: tr(context, AppString.home_search_patients,
                      'Search patients'),
                  hintStyle:
                      Clay.text(16, color: Clay.muted, weight: FontWeight.w400),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        if (widget.loading && widget.patients.isEmpty)
          const PolishedLoading(
            fallback: Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
              child:
                  Center(child: CircularProgressIndicator(color: Clay.green2)),
            ),
          )
        else if (widget.loadFailed && widget.patients.isEmpty)
          ClayEmptyState(
            key: const ValueKey('patients-load-failed'),
            icon: 'records',
            message: tr(context, 'load_failed',
                "Couldn't load. Check your internet and try again."),
            actionLabel: tr(context, 'load_retry', 'Try again'),
            onAction: widget.onRetry,
          )
        else if (list.isEmpty && LivelyUi.on && q.isEmpty)
          // Lively: a warm empty state with the next step.
          ClayEmptyState(
            key: const ValueKey('patients-empty'),
            icon: 'records',
            message: tr(context, AppString.home_no_patients, 'No patients yet'),
            actionLabel: tr(
                context, AppString.drawer_schedule_timing, 'Schedule Timings'),
            actionIcon: AppIcons.clock,
            onAction: () => Navigator.pushNamed(context, 'Schedule Timings'),
          )
        else if (list.isEmpty)
          GlassCard(
            child: Row(children: [
              const ClayIcon('records', size: 48),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                    tr(context, AppString.home_no_patients, 'No patients yet'),
                    style: Clay.text(15,
                        color: Clay.muted, weight: FontWeight.w600)),
              ),
            ]),
          )
        else if (LivelyUi.on)
          for (final (i, p) in list.indexed)
            LivelyPatientCard(
              key: ValueKey('patient-${p.userId ?? p.name}'),
              patient: p,
              block: Lively.cycle(i),
              now: widget.now,
              onTap: () => widget.onOpen(p),
              badge: p.copilotRef != null && widget.loadProgramme != null
                  ? ProgrammeBadge(
                      key: ValueKey('prog-${p.copilotRef}'),
                      patientRef: p.copilotRef!,
                      load: widget.loadProgramme!)
                  : null,
            )
        else
          for (final p in list)
            PatientListCard(
              key: ValueKey('patient-${p.userId ?? p.name}'),
              patient: p,
              now: widget.now,
              onTap: () => widget.onOpen(p),
              loadProgramme: widget.loadProgramme,
            ),
      ],
    );
  }
}

class PatientListCard extends StatelessWidget {
  final HomePatient patient;
  final DateTime now;
  final VoidCallback onTap;
  final Future<PatientProgramme?> Function(String patientRef)? loadProgramme;

  const PatientListCard(
      {super.key,
      required this.patient,
      required this.now,
      required this.onTap,
      this.loadProgramme});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('d MMM, h:mm a');
    final line = [
      if (patient.age != null)
        '${tr(context, AppString.home_age, 'Age')} ${patient.age}',
      if (patient.nextVisit != null)
        '${tr(context, AppString.home_next, 'Next')} ${fmt.format(patient.nextVisit!)}'
      else if (patient.lastVisit != null)
        '${tr(context, AppString.home_last_visit, 'Last visit')} ${DateFormat('d MMM').format(patient.lastVisit!)}'
      else if (patient.cancelledVisit != null)
        '${DeskStrings.of(context)(DeskStrings.ptVisitCancelled)} ${DateFormat('d MMM').format(patient.cancelledVisit!)}',
    ].join(' · ');
    final ref = patient.copilotRef;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(children: [
        PersonAvatar(name: patient.name, imageUrl: patient.photo, size: 54),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(patient.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(16.5, weight: FontWeight.w700)),
            if (line.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(line, style: Clay.text(13.5, color: Clay.muted)),
            ],
            if (ref != null && loadProgramme != null)
              ProgrammeBadge(
                  key: ValueKey('prog-$ref'),
                  patientRef: ref,
                  load: loadProgramme!),
          ]),
        ),
        AppIcon(AppIcons.chevronRight, color: Clay.muted),
      ]),
    );
  }
}

/// The patient's programme and latest Swastu Score; nothing without one.
class ProgrammeBadge extends StatefulWidget {
  final String patientRef;
  final Future<PatientProgramme?> Function(String patientRef) load;
  const ProgrammeBadge(
      {super.key, required this.patientRef, required this.load});

  /// Loaded once per patient while the app runs.
  static final Map<String, PatientProgramme?> cache = {};

  @override
  State<ProgrammeBadge> createState() => _ProgrammeBadgeState();
}

class _ProgrammeBadgeState extends State<ProgrammeBadge> {
  PatientProgramme? _p;

  @override
  void initState() {
    super.initState();
    final ref = widget.patientRef;
    if (ProgrammeBadge.cache.containsKey(ref)) {
      _p = ProgrammeBadge.cache[ref];
    } else {
      widget.load(ref).then((p) {
        ProgrammeBadge.cache[ref] = p;
        if (mounted) setState(() => _p = p);
      }).catchError((_) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) return const SizedBox.shrink();
    final score = p.latestScore;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  // Lively: white, as it sits on a mint or other block.
                  color: LivelyUi.on ? Lively.card : Clay.mint,
                  borderRadius: BorderRadius.circular(999)),
              child: Text('${p.name} · ${p.progress}',
                  style: Clay.text(12.5,
                      color: Clay.deep, weight: FontWeight.w700)),
            ),
            if (score != null) _ScoreDot(score: score),
          ]),
    );
  }
}

class _ScoreDot extends StatelessWidget {
  final int score;
  const _ScoreDot({required this.score});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      height: 34,
      child: Stack(alignment: Alignment.center, children: [
        CircularProgressIndicator(
          value: (score / 100).clamp(0.0, 1.0),
          strokeWidth: 4,
          backgroundColor: AppLook.adapt(const Color(0xFFE6ECE4)),
          color: Clay.green1,
        ),
        Text('$score',
            style: Clay.text(11.5, color: Clay.deep, weight: FontWeight.w700)),
      ]),
    );
  }
}
