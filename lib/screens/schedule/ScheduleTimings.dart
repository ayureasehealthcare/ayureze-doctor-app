import 'package:dio/dio.dart' show DioException;
import 'package:doctro/constant/desk_strings.dart';
import 'dart:convert';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/model/working_hours.dart';
import 'package:doctro/model/UpdateTiming.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_loader.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:doctro/helpers/account_deletion.dart';

class ScheduleTimings extends StatefulWidget {
  const ScheduleTimings({Key? key}) : super(key: key);

  @override
  _ScheduleTimingsState createState() => _ScheduleTimingsState();
}

//Set Value in Switch
bool isSwitched = true;

//Check Status
int? checkStatus;

List<Data> workingReq = [];
int passIndex = 0;

/// The slots of a day's period_list (JSON text): start and end as the
/// server keeps them, wall-clock text such as "10:00 am" (India time as the
/// doctor wrote it, never converted by the phone's time zone). Anything
/// unreadable is no slots.
List<Map<String, String>> slotsOf(String? periodList) {
  Object? data;
  try {
    data = json.decode(periodList ?? '[]');
  } catch (_) {
    return [];
  }
  if (data is! List) return [];
  return [
    for (final s in data)
      if (s is Map)
        {
          'start_time': '${s['start_time'] ?? ''}',
          'end_time': '${s['end_time'] ?? ''}',
        }
  ];
}

/// A picked time as the schedule keeps it: "hh:mm AM" in English (the
/// server stores it lower-cased), whatever the app language or zone.
String formatSlotTime(int hour, int minute) {
  final h12 = hour % 12 == 0 ? 12 : hour % 12;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(h12)}:${two(minute)} ${hour < 12 ? 'AM' : 'PM'}';
}

/// "10:00 am" / "03:30 PM" back to a time of day for the picker; null for
/// a placeholder such as "Start Time".
TimeOfDay? parseSlotTime(Object? text) {
  final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([ap])\.?m?\.?\s*$',
          caseSensitive: false)
      .firstMatch('${text ?? ''}');
  if (m == null) return null;
  final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
  if (h < 1 || h > 12 || min > 59) return null;
  final pm = m.group(3)!.toLowerCase() == 'p';
  return TimeOfDay(hour: h % 12 + (pm ? 12 : 0), minute: min);
}

class _ScheduleTimingsState extends State<ScheduleTimings> {
  //Set Loader
  Future? workingHours;

  /// The server sent no days at all (a doctor who signed up through the new
  /// sign-up, before the server adds the week). The 7 days show, off, but
  /// can't be saved: update_time only edits a day the server has.
  bool _weekNotOpen = false;

  static const _weekDays = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];

  List<Map<String, dynamic>> listDynamic = [];

  @override
  void initState() {
    workingHours = doctorWorkingHoursFunction();
    super.initState();
  }

  //Show Start & End Time List
  String? startTime;
  String? endTime;

  //Set Height/Width using MediaQuery
  late double width;
  late double height;

  int? id;

  //Set Value edit Button on Click to addMore
  String? _startTime;
  String? _endTime;

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    final lively = LivelyUi.on;
    return Scaffold(
      // Lively: the day sky and hills behind the week (no bare white page).
      backgroundColor: lively ? Lively.cream : null,
      extendBodyBehindAppBar: lively,
      appBar: AppBar(
        backgroundColor: lively ? Colors.transparent : null,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: AppIcon(AppIcons.arrowBackIosNew,
              color: AyurezeTheme.forestDeep, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          getTranslated(context, AppString.schedule_heading).toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
      ),
      body: _scene(SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: lively
            ? AyurezeTheme.screenPadding.add(EdgeInsets.only(
                top: MediaQuery.paddingOf(context).top + kToolbarHeight))
            : AyurezeTheme.screenPadding,
        child: FutureBuilder(
            future: workingHours,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(child: CircularProgressIndicator());
              }
              final result = snapshot.data;
              if (snapshot.hasError ||
                  (result is BaseModel && result.data == null)) {
                // A failed load is not an empty week.
                return Padding(
                  padding: const EdgeInsets.only(top: 48),
                  child: ClayEmptyState(
                    key: const ValueKey('schedule-load-failed'),
                    icon: 'calendar',
                    message: tr(context, 'load_failed',
                        "Couldn't load. Check your internet and try again."),
                    actionLabel: tr(context, 'load_retry', 'Try again'),
                    onAction: () => setState(() {
                      workingHours = doctorWorkingHoursFunction();
                    }),
                  ),
                );
              } else {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration:
                          AyurezeTheme.heroDecoration(lively: LivelyBlock.blue),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0x29000000),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              DeskStrings.of(context)(DeskStrings.scChip),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            DeskStrings.of(context)(DeskStrings.scHeadline),
                            style: lively
                                ? Lively.heading(26, color: Colors.white)
                                : TextStyle(
                                    fontFamily: AyurezeTheme.fontSerif,
                                    color: Colors.white,
                                    fontSize: 26,
                                    height: 1.1,
                                    fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            DeskStrings.of(context)(DeskStrings.scLead),
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.92),
                                fontSize: 14,
                                height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: lively
                          ? BoxDecoration(
                              color: Lively.card,
                              borderRadius:
                                  BorderRadius.circular(Lively.radiusTile),
                              boxShadow: Lively.lift)
                          : AyurezeTheme.mutedPanelDecoration(),
                      // Same columns as the day rows below (4 / 8 / 2).
                      child: Row(
                        children: [
                          Expanded(
                              flex: 4,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  getTranslated(context,
                                          AppString.schedule_schedule_title)
                                      .toString(),
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AyurezeTheme.textSecondary),
                                ),
                              )),
                          const SizedBox(width: 8),
                          Expanded(
                              flex: 8,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  getTranslated(
                                          context, AppString.schedule_time_slot)
                                      .toString(),
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AyurezeTheme.textSecondary),
                                ),
                              )),
                          Expanded(
                              flex: 2,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  getTranslated(
                                          context, AppString.schedule_status)
                                      .toString(),
                                  maxLines: 1,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AyurezeTheme.textSecondary),
                                ),
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // No days from the server yet. This is not a failed
                    // load (that one has Try again above): the 7 days show
                    // below, off, and the note says why they can't be saved
                    // yet (update_time edits an existing day; the server
                    // adds the week for new doctors) with the one real next
                    // step (TestMu phone check 1 Jan: "Try again" here).
                    if (_weekNotOpen)
                      ClayEmptyState(
                        key: const ValueKey('schedule-empty'),
                        icon: 'calendar',
                        message: tr(
                            context,
                            'schedule_no_week',
                            "Your week isn't open yet, so these days can't be "
                                'saved. Ask AyurEze support to open your week; '
                                'then switch a day on and add its times here.'),
                        actionLabel: tr(context, 'schedule_ask_support',
                            'Ask support to set up my week'),
                        actionIcon: AppIcons.mail,
                        onAction: _askSupportForWeek,
                      ),
                    ListView.builder(
                      itemCount: workingReq.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemBuilder: (context, index) {
                        // This row's own times. They were kept in lists
                        // shared by every row: a rebuild after a save built
                        // all rows first, then laid each out with the last
                        // row's times, and a day with more slots than that
                        // one failed to draw (a tall grey box) until the
                        // screen was opened again.
                        final slots =
                            slotsOf(workingReq[index].periodList);
                        final startsTime = [
                          for (final s in slots) s['start_time'] ?? ''
                        ];
                        final endsTime = [
                          for (final s in slots) s['end_time'] ?? ''
                        ];
                        // A day switched off (status 0) reads as off, not
                        // as a working day with its old slots.
                        final dayOff = workingReq[index].status == 0;
                        // Lively: working days are calm colour blocks with
                        // their ink (AA or more); a day off stays a white
                        // card, faded.
                        final block =
                            LivelyUi.on && !dayOff ? Lively.cycle(index) : null;
                        final ink = block?.ink;
                        return Container(
                          key: ValueKey('schedule-day-$index'),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: block == null
                              ? AyurezeTheme.panelDecoration()
                              : BoxDecoration(
                                  color: block.fill,
                                  borderRadius:
                                      BorderRadius.circular(Lively.radiusTile)),
                          foregroundDecoration: dayOff
                              ? BoxDecoration(
                                  color: AppLook.card.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(24))
                              : null,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            title: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 4,
                                  // A day name never breaks mid-word. Every
                                  // day shrinks by the same amount (sized
                                  // as the longest name), so the names
                                  // stay one size down the list.
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerStart,
                                    child: Stack(
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      children: [
                                        Opacity(
                                          opacity: 0,
                                          child: Text(
                                              workingReq
                                                  .map((d) => d.dayIndex ?? '')
                                                  .fold<String>(
                                                      '',
                                                      (a, b) =>
                                                          b.length > a.length
                                                              ? b
                                                              : a),
                                              maxLines: 1,
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.w700)),
                                        ),
                                        Text(
                                          workingReq[index].dayIndex ?? '',
                                          maxLines: 1,
                                          style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: ink ??
                                                  AyurezeTheme.textPrimary),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 8,
                                  child: dayOff
                                      ? Align(
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: ClayChip(
                                              tr(context, 'schedule_day_off',
                                                  'Day off'),
                                              key: ValueKey(
                                                  'schedule-day-off-$index')))
                                      : ListView.builder(
                                          itemCount: startsTime.length,
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemBuilder: (context, index) {
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 4),
                                              child: Wrap(
                                                crossAxisAlignment:
                                                    WrapCrossAlignment.center,
                                                children: [
                                                  Text(startsTime[index],
                                                      style: TextStyle(
                                                          color: ink ??
                                                              AyurezeTheme
                                                                  .textSecondary,
                                                          fontSize: 13)),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                      getTranslated(context,
                                                              AppString.to)
                                                          .toString(),
                                                      style: TextStyle(
                                                          color: ink ??
                                                              AyurezeTheme
                                                                  .textSecondary,
                                                          fontSize: 12)),
                                                  const SizedBox(width: 4),
                                                  Text(endsTime[index],
                                                      style: TextStyle(
                                                          color: ink ??
                                                              AyurezeTheme
                                                                  .textSecondary,
                                                          fontSize: 13)),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                ),
                                // 48 dp wide: as a flex-2 column it was 44.
                                SizedBox(
                                  width: 48,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(
                                        minWidth: 48, minHeight: 48),
                                    tooltip: tr(context, 'a11y_edit_hours',
                                        'Edit hours'),
                                    icon: AppIcon(AppIcons.editCalendar,
                                        color: ink ?? AyurezeTheme.forestDeep,
                                        size: 22),
                                    onPressed: () async {
                                      // A day the server doesn't have yet
                                      // can't be saved (no id to update).
                                      if (workingReq[index].id == null) {
                                        OslerToast.info(
                                            context,
                                            tr(
                                                context,
                                                'schedule_no_week',
                                                "Your week isn't open yet, so "
                                                    "these days can't be saved. "
                                                    'Ask AyurEze support to open '
                                                    'your week; then switch a day '
                                                    'on and add its times here.'));
                                        return;
                                      }
                                      passIndex = index;
                                      id = workingReq[index].id;
                                      checkStatus = workingReq[index].status;
                                      // The dialog edits its own copy of
                                      // the day's times (listDynamic); the
                                      // week shows what the server has and
                                      // is reloaded after a save. A day with
                                      // no times yet opens too.
                                      listDynamic = [
                                        for (final s in slotsOf(
                                            workingReq[index].periodList))
                                          {
                                            "start_time": s['start_time'] ?? '',
                                            "end_time": s['end_time'] ?? '',
                                          }
                                      ];
                                      if (listDynamic.isNotEmpty) {
                                        startTime = listDynamic[0]['start_time'];
                                        endTime = listDynamic[0]['end_time'];
                                      }

                                      showPolishedDialog(
                                        barrierDismissible: false,
                                        context: context,
                                        builder: (context) {
                                          return StatefulBuilder(
                                            builder: (context, myState) {
                                              return AlertDialog(
                                                // The times and Add More
                                                // scroll (small screens, large
                                                // text); Ok and Cancel stay.
                                                scrollable: true,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            28)),
                                                backgroundColor:
                                                    AyurezeTheme.surface,
                                                title: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      getTranslated(
                                                              context,
                                                              AppString
                                                                  .schedule_heading)
                                                          .toString(),
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    SwitchScreen(checkStatus)
                                                  ],
                                                ),
                                                content: SizedBox(
                                                  width: width * 0.9,
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      ...List.generate(
                                                          listDynamic.length,
                                                          (index) {
                                                            return Container(
                                                              key: ValueKey(
                                                                  'schedule-slot-$index'),
                                                              margin:
                                                                  const EdgeInsets
                                                                      .only(
                                                                      bottom:
                                                                          12),
                                                              padding:
                                                                  const EdgeInsets
                                                                      .all(12),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: AyurezeTheme
                                                                    .surfaceMuted,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            16),
                                                                border: Border.all(
                                                                    color: AyurezeTheme
                                                                        .border),
                                                              ),
                                                              child: Column(
                                                                children: [
                                                                  Row(
                                                                    mainAxisAlignment:
                                                                        MainAxisAlignment
                                                                            .spaceBetween,
                                                                    children: [
                                                                      Flexible(
                                                                          child: Text(
                                                                        getTranslated(context,
                                                                                AppString.schedule_start_time)
                                                                            .toString(),
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                            color: AyurezeTheme.textSecondary),
                                                                      )),
                                                                      Flexible(
                                                                          child: Text(
                                                                        getTranslated(context,
                                                                                AppString.schedule_end_time)
                                                                            .toString(),
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                            color: AyurezeTheme.textSecondary),
                                                                      )),
                                                                      const SizedBox(
                                                                          width:
                                                                              24),
                                                                    ],
                                                                  ),
                                                                  const SizedBox(
                                                                      height:
                                                                          8),
                                                                  Row(
                                                                    mainAxisAlignment:
                                                                        MainAxisAlignment
                                                                            .spaceBetween,
                                                                    children: [
                                                                      // Shrinks to fit a narrow phone or large text.
                                                                      Flexible(
                                                                          child: InkWell(
                                                                        onTap:
                                                                            () async {
                                                                          final TimeOfDay? result = await showTimePicker(
                                                                              context: context,
                                                                              initialTime: parseSlotTime(listDynamic[index]['start_time']) ?? TimeOfDay.now(),
                                                                              builder: (context, child) {
                                                                                return MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!);
                                                                              });
                                                                          // Cancelled: nothing changes.
                                                                          if (result == null || index >= listDynamic.length) return;
                                                                          myState(() {
                                                                            // Wall-clock text ("10:00 am"), as the doctor picked it: no time zone.
                                                                            _startTime = formatSlotTime(result.hour, result.minute);
                                                                            listDynamic[index] = {
                                                                              ...listDynamic[index],
                                                                              "start_time": _startTime,
                                                                            };
                                                                          });
                                                                        },
                                                                        child:
                                                                            Container(
                                                                          padding: const EdgeInsets
                                                                              .symmetric(
                                                                              horizontal: 12,
                                                                              vertical: 8),
                                                                          decoration: BoxDecoration(
                                                                              color: AyurezeTheme.surface,
                                                                              borderRadius: BorderRadius.circular(10),
                                                                              border: Border.all(color: AyurezeTheme.border)),
                                                                          child: FittedBox(

                                                                              fit: BoxFit.scaleDown,

                                                                              child: Text(

                                                                                  listDynamic[index]['start_time'].toString(),

                                                                                  maxLines: 1,

                                                                                  style: const TextStyle(fontWeight: FontWeight.w700))),
                                                                        ),
                                                                      )),
                                                                      AppIcon(
                                                                          Icons
                                                                              .arrow_forward_rounded,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              AyurezeTheme.border),
                                                                      // Shrinks to fit a narrow phone or large text.
                                                                      Flexible(
                                                                          child: InkWell(
                                                                        onTap:
                                                                            () async {
                                                                          final TimeOfDay? result = await showTimePicker(
                                                                              context: context,
                                                                              initialTime: parseSlotTime(listDynamic[index]['end_time']) ?? TimeOfDay.now(),
                                                                              builder: (context, child) {
                                                                                return MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!);
                                                                              });
                                                                          // Cancelled: nothing changes.
                                                                          if (result == null || index >= listDynamic.length) return;
                                                                          myState(() {
                                                                            // Wall-clock text ("10:00 am"), as the doctor picked it: no time zone.
                                                                            _endTime = formatSlotTime(result.hour, result.minute);
                                                                            listDynamic[index] = {
                                                                              ...listDynamic[index],
                                                                              "end_time": _endTime,
                                                                            };
                                                                          });
                                                                        },
                                                                        child:
                                                                            Container(
                                                                          padding: const EdgeInsets
                                                                              .symmetric(
                                                                              horizontal: 12,
                                                                              vertical: 8),
                                                                          decoration: BoxDecoration(
                                                                              color: AyurezeTheme.surface,
                                                                              borderRadius: BorderRadius.circular(10),
                                                                              border: Border.all(color: AyurezeTheme.border)),
                                                                          child: FittedBox(

                                                                              fit: BoxFit.scaleDown,

                                                                              child: Text(

                                                                                  listDynamic[index]['end_time'].toString(),

                                                                                  maxLines: 1,

                                                                                  style: const TextStyle(fontWeight: FontWeight.w700))),
                                                                        ),
                                                                      )),
                                                                      if (index !=
                                                                          0)
                                                                        IconButton(
                                                                          tooltip:
                                                                              MaterialLocalizations.of(context).deleteButtonTooltip,
                                                                          icon: AppIcon(
                                                                              AppIcons.removeCircle,
                                                                              color: AyurezeTheme.danger,
                                                                              size: 20),
                                                                          onPressed:
                                                                              () {
                                                                            myState(() {
                                                                              listDynamic.removeAt(index);
                                                                            });
                                                                          },
                                                                        )
                                                                      else
                                                                        const SizedBox(
                                                                            width:
                                                                                48),
                                                                    ],
                                                                  ),
                                                                ],
                                                              ),
                                                            );
                                                          }),
                                                      const SizedBox(
                                                          height: 4),
                                                      OutlinedButton.icon(
                                                        onPressed: () {
                                                          myState(() {
                                                            listDynamic.add({
                                                              "start_time": getTranslated(
                                                                      context,
                                                                      AppString
                                                                          .schedule_start_time)
                                                                  .toString(),
                                                              "end_time": getTranslated(
                                                                      context,
                                                                      AppString
                                                                          .schedule_end_time)
                                                                  .toString(),
                                                            });

                                                          });
                                                        },
                                                        icon: const AppIcon(
                                                            AppIcons.add,
                                                            size: 18),
                                                        label: Text(getTranslated(
                                                                context,
                                                                AppString
                                                                    .schedule_add_more)
                                                            .toString()),
                                                        style: OutlinedButton
                                                            .styleFrom(
                                                          minimumSize:
                                                              const Size
                                                                  .fromHeight(
                                                                  48),
                                                          foregroundColor:
                                                              AyurezeTheme
                                                                  .forestDeep,
                                                          side: BorderSide(
                                                              color:
                                                                  AyurezeTheme
                                                                      .border),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                actions: <Widget>[
                                                  TextButton(
                                                    child: Text(
                                                        ScreenStrings.of(
                                                                context)(
                                                            'cancel_button'),
                                                        style: TextStyle(
                                                            color: AyurezeTheme
                                                                .textSecondary)),
                                                    onPressed: () =>
                                                        Navigator.pop(context),
                                                  ),
                                                  OslerButton(
                                                    text: getTranslated(
                                                            context,
                                                            AppString
                                                                .schedule_ok_button)
                                                        .toString(),
                                                    onPressed: () {
                                                      bool isOk = true;
                                                      for (int i = 0;
                                                          i <
                                                              listDynamic
                                                                  .length;
                                                          i++) {
                                                        if (listDynamic[i][
                                                                    'start_time'] ==
                                                                getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .schedule_start_time)
                                                                    .toString() ||
                                                            listDynamic[i][
                                                                    'end_time'] ==
                                                                getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .schedule_end_time)
                                                                    .toString()) {
                                                          isOk = false;
                                                        }
                                                      }

                                                      if (isOk == true) {
                                                        Navigator.pop(context);
                                                        updateHours();
                                                      } else {
                                                        OslerToast.warning(
                                                            context,
                                                            getTranslated(
                                                                    context,
                                                                    AppString
                                                                        .please_enter_start_end_time)
                                                                .toString());
                                                      }
                                                    },
                                                  ),
                                                ],
                                              );
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    )
                  ],
                );
              }
            }),
      )),
    );
  }

  /// Reads the week again after a save, keeping the days on screen while it
  /// loads (the list is only swapped when the new week has arrived).
  Future<void> _reloadWeek() async {
    try {
      final response =
          await RestClient(await RetroApi().dioData(context)).workinghours();
      final days = response.data;
      if (!mounted || response.success == false || days == null) return;
      setState(() {
        _weekNotOpen = days.isEmpty;
        workingReq
          ..clear()
          ..addAll(days.isNotEmpty
              ? days
              : [
                  for (final d in _weekDays)
                    Data(dayIndex: d, periodList: '[]', status: 0)
                ]);
      });
    } catch (_) {
      // The saved day shows when the screen is opened again.
    }
  }

  /// Lively: the day sky and hills behind the page; otherwise as it was.
  Widget _scene(Widget child) =>
      LivelyUi.on ? LivelyBackdrop(header: 260, child: child) : child;

  Future<BaseModel<Workinghours>> doctorWorkingHoursFunction() async {
    Workinghours response;

    try {
      workingReq.clear();
      response =
          await RestClient(await RetroApi().dioData(context)).workinghours();
      // A refusal is a failed load (with Try again), not an empty week.
      final days = response.data;
      if (response.success == false || days == null) {
        throw StateError(response.msg ?? 'working_hours: no data');
      }
      if (mounted) {
        setState(() {
          _weekNotOpen = days.isEmpty;
          workingReq.addAll(days.isNotEmpty
              ? days
              : [
                  for (final d in _weekDays)
                    Data(dayIndex: d, periodList: '[]', status: 0)
                ]);
        });
      }
    } catch (error) {
      // Only a network error goes through ServerError (it reads Dio's
      // response; anything else made it throw, and the week showed up
      // empty with "Try again" instead of as a failed load).
      if (error is DioException) {
        return BaseModel()..setException(ServerError.withError(error: error));
      }
      return BaseModel();
    }
    return BaseModel()..data = response;
  }

  /// Opens an email to AyurEze support asking for the week to be set up;
  /// with no mail app, says where to write instead. Nothing is sent by the
  /// app itself.
  Future<void> _askSupportForWeek() async {
    bool opened = false;
    try {
      opened = await launchUrl(
          DoctorAccountDeletion.supportRequest(
              subject: 'AyurEze Doctor app: please set up my working week'),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted || opened) return;
    OslerToast.info(
        context, ScreenStrings.of(context)(ScreenStrings.stContactNoMail));
  }

  void _saveFailed() => OslerToast.error(
      context,
      tr(context, 'schedule_save_failed',
          "Couldn't save your hours. Please try again."));

  Future<BaseModel<UpdateTiming>> updateHours() async {
    List hours = [];

    for (int i = 0; i < listDynamic.length; i++) {
      Map<String, dynamic> mapEducationData = {
        "start_time": listDynamic[i]["start_time"].toString().toLowerCase(),
        "end_time": listDynamic[i]["end_time"].toString().toLowerCase(),
      };
      hours.add(mapEducationData);
    }

    Map<String, dynamic> body = {
      "id": id.toString(),
      "period_list": hours,
      "status": isSwitched == true ? 1 : 0
    };
    UpdateTiming response;
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .updateTimingRequest(body);
      if (!mounted) return BaseModel()..data = response;
      // A refusal is a failure, not a save; a missing message is no crash.
      if (response.success == false) {
        _saveFailed();
        return BaseModel()..data = response;
      }
      // The app's own words, in the app language (the server's message is
      // English with a typo: "Timming updated").
      OslerToast.success(
          context, tr(context, 'schedule_saved', 'Your hours are saved.'));
      await _reloadWeek();
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      if (mounted) _saveFailed();
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}

class SwitchScreen extends StatefulWidget {
  SwitchScreen(int? checkStatus);

  @override
  SwitchClass createState() => new SwitchClass();
}

class SwitchClass extends State {
  @override
  void initState() {
    super.initState();
    if (checkStatus == 1) {
      setState(() {
        isSwitched = true;
      });
    } else {
      setState(() {
        isSwitched = false;
      });
    }
  }

  void toggleSwitch(bool value) {
    if (isSwitched == true) {
      setState(() {
        isSwitched = false;
      });
    } else {
      setState(() {
        isSwitched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Row(
        children: [
          // Wraps instead of pushing the switch off the dialog.
          Flexible(
            child: Text(getTranslated(context, AppString.schedule_day_status)
                .toString()),
          ),
          Transform.scale(
              scale: 1.2,
              child: Switch(
                onChanged: toggleSwitch,
                value: isSwitched,
                activeColor: colorWhite,
                activeTrackColor: subheading,
                inactiveThumbColor: colorWhite,
                inactiveTrackColor: red,
              )),
        ],
      ),
    ]);
  }
}
