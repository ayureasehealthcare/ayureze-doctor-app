// The doctor's home in the Lively look (theme/lively.dart, flag
// doctor_lively_ui_enabled). The same data and actions as DoctorHomeView's
// Doctor New Design: colour-block stat, quick-action and coming-up cards,
// the next visit on an orange block, patients on calm blocks. Look only.

import 'package:doctro/constant/desk_strings.dart';
import 'dart:ui' as ui show TextDirection;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home.dart';

/// One stat as a colour block: the figure large, the label under it and a
/// line icon at the bottom right.
class LivelyStatBlock extends StatelessWidget {
  final LivelyBlock block;
  final IconData icon;
  final String value;
  final String label;
  const LivelyStatBlock(
      {super.key,
      required this.block,
      required this.icon,
      required this.value,
      required this.label});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: LivelyBlockCard(
        block: block,
        radius: Lively.radiusTile,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        art: AppIcon(icon, size: 30, color: block.ink),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 84),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: Lively.heading(30, color: block.ink)
                          .copyWith(fontFeatures: Clay.tabular)),
                ),
                const SizedBox(height: 4),
                // The label keeps clear of the icon (bottom right). When a
                // word can't fit beside it ("Appointments" on a 360 dp
                // phone), the label takes the full width and the icon
                // gets its own row below, instead of "Appointme…".
                Builder(builder: (context) {
                  final style = Clay.text(13.5,
                      color: block.ink, weight: FontWeight.w700);
                  // Half the home list (16 dp sides, 12 dp gap) less the
                  // block's padding and the icon's room. (The grid sizes
                  // rows by intrinsic height, so no LayoutBuilder here.)
                  final beside =
                      (MediaQuery.sizeOf(context).width - 44) / 2 - 32 - 34;
                  final roomy = statLabelFitsBesideIcon(
                      label,
                      style,
                      beside,
                      MediaQuery.textScalerOf(context),
                      Directionality.of(context));
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: roomy ? 34 : 0),
                          child: Text(label,
                              maxLines: roomy ? 2 : 3,
                              overflow: TextOverflow.ellipsis,
                              style: style),
                        ),
                        if (!roomy) const SizedBox(height: 30),
                      ]);
                }),
              ]),
        ),
      ),
    );
  }
}

/// A quick action as a service tile: the label top left, the icon bottom
/// right.
class LivelyActionTile extends StatelessWidget {
  final LivelyBlock block;
  final HomeQuickAction action;
  const LivelyActionTile(
      {super.key, required this.block, required this.action});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: action.label,
      excludeSemantics: true,
      child: LivelyBlockCard(
        block: block,
        radius: Lively.radiusTile,
        onTap: action.onTap,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        art: AppIcon(action.icon, size: 28, color: block.ink),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(action.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(15, color: block.ink, weight: FontWeight.w800)),
          ),
        ),
      ),
    );
  }
}

/// The next visit on the orange block: when, who, Start visit / Join call.
class LivelyNextVisitCard extends StatelessWidget {
  final HomeVisit visit;
  final DateTime now;
  final VoidCallback onStart;
  final VoidCallback? onJoinCall;
  const LivelyNextVisitCard(
      {super.key,
      required this.visit,
      required this.now,
      required this.onStart,
      this.onJoinCall});

  @override
  Widget build(BuildContext context) {
    const block = LivelyBlock.orange;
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
    ].join(' · ');
    final sub = [
      if (visit.type != null && visit.type!.isNotEmpty)
        visit.isVideo
            ? tr(context, AppString.home_video, 'Video')
            : tr(context, AppString.home_clinic, 'Clinic'),
      if (visit.age != null)
        '${tr(context, AppString.home_age, 'Age')} ${visit.age}',
    ].join(' · ');
    return LivelyBlockCard(
      block: block,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(when,
                  style: Clay.text(14, color: block.ink, weight: FontWeight.w800)
                      .copyWith(fontFeatures: Clay.tabular)),
              const SizedBox(height: 4),
              Text(visit.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Lively.heading(26, color: block.ink)),
              if (sub.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(sub,
                    style: Clay.text(14.5,
                        color: block.ink, weight: FontWeight.w600)),
              ],
            ]),
          ),
          const SizedBox(width: 10),
          PersonAvatar(name: visit.name, imageUrl: visit.photo, size: 56),
        ]),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _BlockPill(
            label: tr(context, AppString.home_start_visit, 'Start visit'),
            icon: AppIcons.playArrow,
            fill: block.buttonFill,
            ink: block.buttonInk,
            onTap: onStart,
          ),
          if (onJoinCall != null)
            _BlockPill(
              label: tr(context, AppString.home_join_call, 'Join call'),
              icon: AppIcons.videocam,
              fill: Lively.card,
              ink: Lively.pineInk,
              onTap: onJoinCall!,
            ),
        ]),
      ]),
    );
  }
}

/// A pill button on a colour block (48 dp or taller).
class _BlockPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color fill;
  final Color ink;
  final VoidCallback onTap;
  const _BlockPill(
      {required this.label,
      required this.icon,
      required this.fill,
      required this.ink,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(999);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: r,
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                AppIcon(icon, size: 19, color: ink),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(label,
                      style:
                          Clay.text(15.5, color: ink, weight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// One coming-up visit as a small block: the day large, "Tomorrow" or the
/// weekday beside it, then who and when.
class LivelyComingUpBlock extends StatelessWidget {
  final HomeVisit visit;
  final DateTime now;
  final LivelyBlock? block;
  final VoidCallback onTap;
  const LivelyComingUpBlock(
      {super.key,
      required this.visit,
      required this.now,
      required this.block,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final at = visit.at;
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = day.difference(today).inDays;
    final rel = diff == 0
        ? tr(context, AppString.home_tab_today, 'Today')
        : DateFormat('EEE').format(at);
    final ink = block?.ink ?? Lively.ink;
    final fill = block?.fill ?? Lively.card;
    final r = BorderRadius.circular(Lively.radiusTile);
    final time = [
      if ((visit.time ?? '').isNotEmpty) visit.time!,
      if (visit.type != null && visit.type!.isNotEmpty)
        visit.isVideo
            ? tr(context, AppString.home_video, 'Video')
            : tr(context, AppString.home_clinic, 'Clinic'),
    ].join(' · ');
    return Semantics(
      button: true,
      label: '${DateFormat('EEEE d MMMM').format(at)}, ${visit.name}, $time',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
            color: fill,
            borderRadius: r,
            boxShadow: block == null ? Lively.lift : null),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: r,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        children: [
                          Text(DateFormat('d').format(at),
                              style: Lively.heading(34, color: ink)
                                  .copyWith(fontFeatures: Clay.tabular)),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(rel,
                                style: Clay.text(14,
                                    color: ink, weight: FontWeight.w800)),
                          ),
                        ]),
                    const SizedBox(height: 8),
                    Text(visit.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Clay.text(16,
                            color: ink, weight: FontWeight.w800)),
                    if (time.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(time,
                          style: Clay.text(13.5,
                                  color: ink, weight: FontWeight.w600)
                              .copyWith(fontFeatures: Clay.tabular)),
                    ],
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A patient on a calm colour block (the design's doctor cards): the
/// initials badge, the name, age and next or last visit, the programme.
class LivelyPatientCard extends StatelessWidget {
  final HomePatient patient;
  final LivelyBlock block;
  final DateTime now;
  final VoidCallback onTap;
  final Widget? badge;
  const LivelyPatientCard(
      {super.key,
      required this.patient,
      required this.block,
      required this.now,
      required this.onTap,
      this.badge});

  @override
  Widget build(BuildContext context) {
    final age = patient.age == null
        ? null
        : '${tr(context, AppString.home_age, 'Age')} ${patient.age}';
    final String? whenLabel;
    final String? when;
    if (patient.nextVisit != null) {
      whenLabel = tr(context, AppString.home_next, 'Next');
      when = DateFormat('d MMM, h:mm a').format(patient.nextVisit!);
    } else if (patient.lastVisit != null) {
      whenLabel = tr(context, AppString.home_last_visit, 'Last visit');
      when = DateFormat('d MMM').format(patient.lastVisit!);
    } else if (patient.cancelledVisit != null) {
      whenLabel = DeskStrings.of(context)(DeskStrings.ptVisitCancelled);
      when = DateFormat('d MMM').format(patient.cancelledVisit!);
    } else {
      whenLabel = null;
      when = null;
    }
    return LivelyBlockCard(
      block: block,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          PersonAvatar(name: patient.name, imageUrl: patient.photo, size: 58),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(patient.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Lively.heading(22, color: block.ink)),
              if (age != null) ...[
                const SizedBox(height: 2),
                Text(age,
                    style: Clay.text(14,
                        color: block.ink, weight: FontWeight.w600)),
              ],
            ]),
          ),
          ExcludeSemantics(
            child: Container(
              width: 40,
              height: 40,
              decoration:
                  BoxDecoration(color: Lively.card, shape: BoxShape.circle),
              child: AppIcon(AppIcons.arrowForward,
                  size: 20, color: Lively.pineInk),
            ),
          ),
        ]),
        if (when != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            decoration: BoxDecoration(
                color: Lively.card,
                borderRadius: BorderRadius.circular(18)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(whenLabel!,
                  style: Clay.text(13,
                      color: Lively.eyebrow, weight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(when,
                  style: Lively.heading(19, color: Lively.ink)
                      .copyWith(fontFeatures: Clay.tabular)),
            ]),
          ),
        ],
        if (badge != null) badge!,
      ]),
    );
  }
}

/// Whether every word of [label] fits in [width] (the room beside a stat
/// block's icon), so no word is cut.
bool statLabelFitsBesideIcon(
    String label, TextStyle style, double width, TextScaler scaler,
    [ui.TextDirection direction = ui.TextDirection.ltr]) {
  for (final word in label.split(RegExp(r'\s+'))) {
    if (word.isEmpty) continue;
    final tp = TextPainter(
        text: TextSpan(text: word, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1)
      ..layout();
    if (tp.width > width) return false;
  }
  return true;
}
