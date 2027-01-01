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
import 'package:intl/intl.dart';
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
List startsTime = [];
List endsTime = [];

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
                        endsTime.clear();
                        startsTime.clear();
                        var parseData =
                            json.decode(workingReq[index].periodList ?? '[]');
                        for (int i = 0; i < parseData.length; i++) {
                          startsTime.add(parseData[i]['start_time']);
                          endsTime.add(parseData[i]['end_time']);
                        }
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
                                                  .reduce((a, b) =>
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
                                      var convertData;
                                      listDynamic.clear();
                                      convertData = json.decode(
                                          workingReq[index].periodList ?? '[]');
                                      // A day with no times yet opens too
                                      // (it is where times are added; the
                                      // first slot was read unguarded and
                                      // the tap did nothing).
                                      if (convertData is! List) {
                                        convertData = [];
                                      }
                                      if (convertData.isNotEmpty) {
                                        startTime =
                                            convertData[0]['start_time'];
                                        endTime = convertData[0]['end_time'];
                                      }

                                      TextEditingController startController =
                                          TextEditingController();
                                      TextEditingController endController =
                                          TextEditingController();

                                      for (int k = 0;
                                          k < convertData.length;
                                          k++) {
                                        startController.text =
                                            convertData[k]['start_time'];
                                        endController.text =
                                            convertData[k]['end_time'];

                                        listDynamic.add({
                                          "start_time": startController.text,
                                          "end_time": endController.text,
                                        });
                                      }

                                      showPolishedDialog(
                                        barrierDismissible: false,
                                        context: context,
                                        builder: (context) {
                                          return StatefulBuilder(
                                            builder: (context, myState) {
                                              return AlertDialog(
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
                                                content: Container(
                                                  height: height * 0.4,
                                                  width: width * 0.9,
                                                  child: Column(
                                                    children: [
                                                      Flexible(
                                                        child: ListView.builder(
                                                          itemCount: listDynamic
                                                              .length,
                                                          itemBuilder:
                                                              (context, index) {
                                                            return Container(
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
                                                                      Text(
                                                                        getTranslated(context,
                                                                                AppString.schedule_start_time)
                                                                            .toString(),
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                            color: AyurezeTheme.textSecondary),
                                                                      ),
                                                                      Text(
                                                                        getTranslated(context,
                                                                                AppString.schedule_end_time)
                                                                            .toString(),
                                                                        style: TextStyle(
                                                                            fontSize:
                                                                                12,
                                                                            fontWeight:
                                                                                FontWeight.w700,
                                                                            color: AyurezeTheme.textSecondary),
                                                                      ),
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
                                                                      InkWell(
                                                                        onTap:
                                                                            () async {
                                                                          List
                                                                              tempChange =
                                                                              [];
                                                                          final TimeOfDay? result = await showTimePicker(
                                                                              context: context,
                                                                              initialTime: TimeOfDay.now(),
                                                                              builder: (context, child) {
                                                                                return MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!);
                                                                              });
                                                                          if (result !=
                                                                              null) {
                                                                            myState(() {
                                                                              DateTime tempDate = DateFormat("hh:mm").parse(result.hour.toString() + ":" + result.minute.toString());
                                                                              var dateFormat = DateFormat("hh:mm a");
                                                                              String finalTime = dateFormat.format(tempDate);
                                                                              _startTime = finalTime;

                                                                              var decodeData = json.decode(workingReq[passIndex].periodList ?? '[]');
                                                                              for (int i = 0; i < listDynamic.length; i++) {
                                                                                tempChange.add(decodeData[i]);
                                                                              }
                                                                              tempChange[index] = {
                                                                                "start_time": _startTime,
                                                                                "end_time": listDynamic[index]["end_time"]
                                                                              };
                                                                              listDynamic[index] = {
                                                                                "start_time": _startTime,
                                                                                "end_time": listDynamic[index]["end_time"]
                                                                              };
                                                                            });
                                                                          }
                                                                          setState(
                                                                              () {
                                                                            workingReq[passIndex].periodList =
                                                                                JsonEncoder().convert(tempChange);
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
                                                                          child: Text(
                                                                              listDynamic[index]['start_time'].toString(),
                                                                              style: const TextStyle(fontWeight: FontWeight.w700)),
                                                                        ),
                                                                      ),
                                                                      AppIcon(
                                                                          Icons
                                                                              .arrow_forward_rounded,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              AyurezeTheme.border),
                                                                      InkWell(
                                                                        onTap:
                                                                            () async {
                                                                          List
                                                                              tempChange =
                                                                              [];
                                                                          final TimeOfDay? result = await showTimePicker(
                                                                              context: context,
                                                                              initialTime: TimeOfDay.now(),
                                                                              builder: (context, child) {
                                                                                return MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false), child: child!);
                                                                              });
                                                                          if (result !=
                                                                              null) {
                                                                            myState(() {
                                                                              DateTime tempDate = DateFormat("hh:mm").parse(result.hour.toString() + ":" + result.minute.toString());
                                                                              var dateFormat = DateFormat("hh:mm a");
                                                                              String finalTime = dateFormat.format(tempDate);
                                                                              _endTime = finalTime;

                                                                              var decodeData = json.decode(workingReq[passIndex].periodList ?? '[]');
                                                                              for (int i = 0; i < listDynamic.length; i++) {
                                                                                tempChange.add(decodeData[i]);
                                                                              }
                                                                              tempChange[index] = {
                                                                                "start_time": listDynamic[index]["start_time"],
                                                                                "end_time": _endTime
                                                                              };
                                                                              listDynamic[index] = {
                                                                                "start_time": listDynamic[index]["start_time"],
                                                                                "end_time": _endTime
                                                                              };
                                                                            });
                                                                          }
                                                                          setState(
                                                                              () {
                                                                            workingReq[passIndex].periodList =
                                                                                JsonEncoder().convert(tempChange);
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
                                                                          child: Text(
                                                                              listDynamic[index]['end_time'].toString(),
                                                                              style: const TextStyle(fontWeight: FontWeight.w700)),
                                                                        ),
                                                                      ),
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
                                                          },
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                          height: 16),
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

                                                            var decodeData = json
                                                                .decode(workingReq[
                                                                            passIndex]
                                                                        .periodList ??
                                                                    '[]');
                                                            decodeData.add({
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
                                                            workingReq[passIndex]
                                                                    .periodList =
                                                                JsonEncoder()
                                                                    .convert(
                                                                        decodeData);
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
                                                        myState(() {
                                                          updateHours();
                                                          Navigator.pop(
                                                              context);
                                                        });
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
      doctorWorkingHoursFunction();
      final msg = response.msg ?? '';
      OslerToast.success(
          context,
          msg.isNotEmpty
              ? msg
              : tr(context, 'schedule_saved', 'Your hours are saved.'));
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
