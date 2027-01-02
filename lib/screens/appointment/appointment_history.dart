import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'dart:async';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/appointment_history.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/helpers/appointment_filters.dart';
import 'package:doctro/screens/home%20page/patient_information.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/osler_card.dart';
import 'package:doctro/widgets/osler_status_badge.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/helpers/appointment_time.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';

class AppointmentHistoryScreen extends StatefulWidget {
  /// Opens a visit from its row (tests); defaults to the visit page the
  /// Patients list opens (patientDetailsScreen), where a pending visit has
  /// Approve and a cancelled one is read-only.
  final Future<void> Function(BuildContext context, int appointmentId)?
      openVisit;

  const AppointmentHistoryScreen({super.key, this.openVisit});

  @override
  _AppointmentHistoryScreenState createState() =>
      _AppointmentHistoryScreenState();
}

class _AppointmentHistoryScreenState extends State<AppointmentHistoryScreen>
    with TickerProviderStateMixin {
  Future? appointment;

  final _scaffoldKey = GlobalKey<ScaffoldState>();

  List<PastAppointment> pastAppointmentReq = [];
  List<UpcomingAppointment> upcomingAppointmentReq = [];

  TextEditingController _search = TextEditingController();
  List<UpcomingAppointment> _searchResult = [];
  List<UpcomingAppointment> _userDetails = [];
  List<PastAppointment> _pastSearch = [];
  List<PastAppointment> _pastData = [];
  bool? isShow;

  String? dName;
  String? dFullImage;
  String? phone;

  late double width;
  late double height;

  late TabController _tabController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(vsync: this, length: 2);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          if (isShow == null) {
            isShow = true;
            _searchResult.clear();
            _search.clear();
          } else {
            isShow = false;
            _pastSearch.clear();
            _search.clear();
          }
        });
      }
    });
    Future.delayed(Duration.zero, () {
      // setState: the FutureBuilder must see the new future, or a failed
      // load leaves the spinner up for good.
      if (mounted)
        setState(() {
          appointment = appointmentHistoryScreen();
        });
      dName = SharedPreferenceHelper.getString(Preferences.name);
      dFullImage = SharedPreferenceHelper.getString(Preferences.image);
      phone = SharedPreferenceHelper.getString(Preferences.phone_no);
    });
  }

  /// A row opens the visit page; the list is loaded again on the way back,
  /// since the doctor may have approved (or the visit changed) there.
  Future<void> _openVisit(int? id) async {
    if (id == null) return;
    final open = widget.openVisit ??
        (BuildContext context, int id) => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) => patientDetailsScreen(id: id)));
    await open(context, id);
    if (!mounted) return;
    setState(() {
      appointment = appointmentHistoryScreen();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const ModernDrawer(),
      appBar: AppBar(
        elevation: 0,
        iconTheme: IconThemeData(color: AyurezeTheme.iconPrimary),
        title: Text(
          getTranslated(context, AppString.appointment_history_heading)
              .toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
      ),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          Navigator.pushNamedAndRemoveUntil(
              context, 'loginHome', (route) => false);
        },
        child: RefreshIndicator(
          onRefresh: appointmentHistoryScreen,
          color: AyurezeTheme.forestDeep,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: AyurezeTheme.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroSummary(),
                const SizedBox(height: 18),
                _buildSearchCard(),
                const SizedBox(height: 18),
                _buildTabSwitch(),
                const SizedBox(height: 14),
                FutureBuilder(
                  future: appointment,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return PolishedLoading(
                        fallback: SizedBox(
                          height: height * 0.4,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      );
                    }
                    final result = snapshot.data;
                    if (result is BaseModel && result.data == null) {
                      return ClayEmptyState(
                        key: const ValueKey('appointments-load-failed'),
                        icon: 'calendar',
                        message: tr(context, 'load_failed',
                            "Couldn't load. Check your internet and try again."),
                        actionLabel: tr(context, 'load_retry', 'Try again'),
                        onAction: () => setState(() {
                          appointment = appointmentHistoryScreen();
                        }),
                      );
                    }
                    if (_tabController.index == 0) {
                      return _buildUpcomingList();
                    } else {
                      return _buildPastList();
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Counts are shown only once a load has worked: "0 total" while
  /// loading or offline would read as "you have no appointments".
  bool _loaded = false;

  Widget _buildHeroSummary() {
    final int upcomingCount = upcomingAppointmentReq.length;
    final int pastCount = pastAppointmentReq.length;
    final int total = upcomingCount + pastCount;
    final t = DeskStrings.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AyurezeTheme.heroDecoration(lively: LivelyBlock.blue),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x29000000),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              t(DeskStrings.ahChip),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _loaded
                ? DeskStrings.count(
                    total, DeskStrings.ahTotalOne, DeskStrings.ahTotal, t)
                : t(DeskStrings.ahYours),
            style: TextStyle(
              fontFamily: AyurezeTheme.fontSerif,
              color: Colors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_loaded) const SizedBox(height: 8),
          if (_loaded)
            Row(
              children: [
                _buildPill(
                    DeskStrings.count(upcomingCount, DeskStrings.ahUpcomingOne,
                        DeskStrings.ahUpcoming, t),
                    AyurezeTheme.healingGreen10),
                const SizedBox(width: 8),
                _buildPill(
                    DeskStrings.count(pastCount, DeskStrings.ahPastOne,
                        DeskStrings.ahPast, t),
                    const Color(0x2E000000)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildPill(String text, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: bg == AyurezeTheme.healingGreen10
              ? AyurezeTheme.forestDeep
              : Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: Clay.tabular,
        ),
      ),
    );
  }

  Widget _buildSearchCard() {
    // Lively: the shared Lively search pill (flag off: as before).
    if (LivelyUi.on) {
      return LivelySearchField(
        key: const ValueKey('appointments-search-lively'),
        controller: _search,
        onChanged: onSearchTextChanged,
        hint: getTranslated(context, AppString.search_appointment_history)
            .toString(),
        moreHints: [
          tr(context, 'lively_try_appointment', 'Try a patient name or date'),
        ],
        clearLabel: tr(context, 'lively_clear_search', 'Clear search'),
      );
    }
    return OslerCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          AppIcon(AppIcons.search, size: 18, color: AyurezeTheme.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: onSearchTextChanged,
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText:
                    getTranslated(context, AppString.search_appointment_history)
                        .toString(),
                hintStyle: TextStyle(
                  color: AyurezeTheme.textSecondary.withOpacity(0.6),
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabSwitch() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AyurezeTheme.mutedPanelDecoration(),
      // Colours, the raised green indicator and Manrope labels: tabBarTheme.
      child: TabBar(
        controller: _tabController,
        tabs: [
          Tab(
              text: getTranslated(context, AppString.upcoming_appointment)
                  .toString()),
          Tab(
              text: getTranslated(context, AppString.past_appointment)
                  .toString()),
        ],
      ),
    );
  }

  Widget _buildUpcomingList() {
    final list =
        _search.text.isNotEmpty ? _searchResult : upcomingAppointmentReq;
    if (list.isEmpty) {
      return _buildEmptyState(DeskStrings.of(context)(DeskStrings.ahNoUpcoming),
          nextStep: _search.text.isEmpty);
    }
    // First load only (once a run): 50 ms apart. Not on the past tab or
    // on search results after it: tabs and typing stay still.
    return Column(
      children: [
        for (final (i, appt) in list.indexed)
          StaggerIn(
            index: i,
            scope: 'appointments-upcoming',
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildUpcomingCard(appt, i),
            ),
          ),
      ],
    );
  }

  Widget _buildPastList() {
    final list = _search.text.isNotEmpty ? _pastSearch : pastAppointmentReq;
    if (list.isEmpty) {
      return _buildEmptyState(DeskStrings.of(context)(DeskStrings.ahNoPast));
    }
    return Column(
      children: [
        for (final (i, appt) in list.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _buildPastCard(appt, i),
          ),
      ],
    );
  }

  /// [nextStep]: no upcoming visits at all; the Lively look offers to set
  /// the open hours patients book.
  Widget _buildEmptyState(String text, {bool nextStep = false}) {
    if (LivelyUi.on) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: ClayEmptyState(
          icon: 'calendar',
          message: text,
          actionLabel: nextStep
              ? tr(
                  context, AppString.drawer_schedule_timing, 'Schedule Timings')
              : null,
          actionIcon: AppIcons.clock,
          onAction: () => Navigator.pushNamed(context, 'Schedule Timings'),
        ),
      );
    }
    return SizedBox(
      height: height * 0.35,
      child: Center(
        child: ClayEmptyState(icon: 'calendar', message: text),
      ),
    );
  }

  Widget _buildUpcomingCard(UpcomingAppointment appt, [int index = 0]) {
    final String name = appt.patientName ?? "Patient";
    final String? image = appt.user?.fullImage;
    final String treatment = appt.treatment ?? "";
    final String date = appt.date ?? "";
    final String time = appt.time ?? "";
    final String status = (appt.appointmentStatus ?? "pending").toLowerCase();

    return OslerCard(
      key: ValueKey('appt-upcoming-${appt.id}'),
      onTap: () => _openVisit(appt.id),
      // Lively: calm colour blocks down the list.
      backgroundColor: LivelyUi.on ? Lively.cycle(index).fill : null,
      showBorder: !LivelyUi.on,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PersonAvatar(name: name, imageUrl: image, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (treatment.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        treatment,
                        style: TextStyle(
                          fontSize: 12,
                          color: AyurezeTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OslerStatusBadge(
                status: OslerStatusBadge.fromString(status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: LivelyUi.on ? Lively.card : AyurezeTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                AppIcon(AppIcons.clock,
                    size: 14, color: AyurezeTheme.forestDeep),
                const SizedBox(width: 6),
                // The doctor's own name isn't repeated on every card of
                // their own list; the date reads like the home screen's.
                Expanded(
                  child: Text(
                    visitWhenLabel(date, time),
                    style: TextStyle(
                      fontFeatures: Clay.tabular,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AyurezeTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (appt.hospital != null &&
              (appt.hospital!.name != null ||
                  appt.hospital!.address != null)) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                AppIcon(AppIcons.hospital,
                    size: 14, color: AyurezeTheme.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    appt.hospital!.name ?? "",
                    style: TextStyle(
                      fontSize: 12,
                      color: AyurezeTheme.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPastCard(PastAppointment appt, [int index = 0]) {
    final String name = appt.patientName ?? "Patient";
    final String? image = appt.user?.fullImage;
    final t = DeskStrings.of(context);
    final note = PastCardNote.of(appt);
    final String treatment = switch (note.kind) {
      PastCardNoteKind.none => "",
      PastCardNoteKind.treatment => note.text,
      PastCardNoteKind.reason => CopilotStrings.fill(
          t(DeskStrings.ahCancelReason), {'reason': note.text}),
      PastCardNoteKind.automatic => t(DeskStrings.ahCancelAuto),
    };
    final String date = appt.date ?? "";
    final String time = appt.time ?? "";
    final String status = (appt.appointmentStatus ?? "complete").toLowerCase();

    return OslerCard(
      key: ValueKey('appt-past-${appt.id}'),
      onTap: () => _openVisit(appt.id),
      // Lively: calm colour blocks down the list.
      backgroundColor: LivelyUi.on ? Lively.cycle(index).fill : null,
      showBorder: !LivelyUi.on,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PersonAvatar(name: name, imageUrl: image, size: 50),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (treatment.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        treatment,
                        style: TextStyle(
                          fontSize: 12,
                          color: AyurezeTheme.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              OslerStatusBadge(
                status: OslerStatusBadge.fromString(status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: LivelyUi.on ? Lively.card : AyurezeTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                AppIcon(AppIcons.clock,
                    size: 14, color: AyurezeTheme.forestDeep),
                const SizedBox(width: 6),
                // The doctor's own name isn't repeated on every card of
                // their own list; the date reads like the home screen's.
                Expanded(
                  child: Text(
                    visitWhenLabel(date, time),
                    style: TextStyle(
                      fontFeatures: Clay.tabular,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AyurezeTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<BaseModel<AppointmentHistory>> appointmentHistoryScreen() async {
    AppointmentHistory response;
    try {
      pastAppointmentReq.clear();
      upcomingAppointmentReq.clear();
      _pastData.clear();
      _userDetails.clear();
      response = await RestClient(await RetroApi().dioData(context))
          .appointmentHistoryScreenRequest();
      if (!mounted) return BaseModel()..data = response;
      setState(() {
        _loaded = true;
        if (response.data != null) {
          if (response.data!.pastAppointment != null) {
            pastAppointmentReq.addAll(response.data!.pastAppointment!);
            _pastData.addAll(response.data!.pastAppointment!);
          }
          if (response.data!.upcomingAppointment != null) {
            // The server keeps cancelled visits under "upcoming".
            final upcoming = response.data!.upcomingAppointment!
                .where((a) => !isCancelledStatus(a.appointmentStatus));
            upcomingAppointmentReq.addAll(upcoming);
            _userDetails.addAll(upcoming);
          }
        }
      });
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  onSearchTextChanged(String text) async {
    _searchResult.clear();
    _pastSearch.clear();
    if (text.isEmpty) {
      setState(() {});
      return;
    }
    if (isShow == null) {
      _userDetails.forEach((appt) {
        if ((appt.patientName ?? "")
            .toLowerCase()
            .contains(text.toLowerCase())) {
          _searchResult.add(appt);
        }
      });
    } else {
      _pastData.forEach((appt) {
        if ((appt.patientName ?? "")
            .toLowerCase()
            .contains(text.toLowerCase())) {
          _pastSearch.add(appt);
        }
      });
    }
    setState(() {});
  }
}

/// "Wed 2 Dec · 9:30 AM" for a visit's date ("yyyy-MM-dd") and time
/// ("h:mm a" / "HH:mm"); the raw text when it can't be read.
String visitWhenLabel(String date, String time) {
  if (date.trim().isEmpty) return time;
  final at = appointmentDateTime(date, time);
  if (DateFormat('yyyy-MM-dd').format(at) != date.trim()) {
    return [date, time].where((x) => x.trim().isNotEmpty).join('  •  ');
  }
  final day = DateFormat('EEE d MMM').format(at);
  return time.trim().isEmpty
      ? day
      : '$day · ${DateFormat('h:mm a').format(at)}';
}
