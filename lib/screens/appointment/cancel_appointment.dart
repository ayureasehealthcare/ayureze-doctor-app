import 'dart:async';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/CancelAppointment.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:flutter/material.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/theme/lively_inputs.dart';
import 'package:intl/intl.dart';

class CancelAppointmentScreen extends StatefulWidget {
  @override
  _CancelAppointmentScreen createState() => _CancelAppointmentScreen();
}

class _CancelAppointmentScreen extends State<CancelAppointmentScreen> {
  //Set Loader
  Future? cancelAppointment;

  //Set Height/Width Using MediaQuery
  late double width;
  late double height;

  //get preferences
  String? dName;

  String? dFullImage;

  String? phone;

  //Search view
  TextEditingController _search = TextEditingController();
  List<AppointmentCancel> _searchResult = [];
  List<AppointmentCancel> _userCancel = [];

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      // setState: the FutureBuilder must see the new future, or a failed
      // load leaves the spinner up for good.
      if (mounted) {
        setState(() {
          cancelAppointment = cancelAppointmentRequest();
        });
      }
      dName = SharedPreferenceHelper.getString(Preferences.name);
      dFullImage = SharedPreferenceHelper.getString(Preferences.image);
      phone = SharedPreferenceHelper.getString(Preferences.phone_no);
    });
  }

  List<AppointmentCancel> cancelAppointmentReq = [];

  //Set Open Drawer
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pushNamedAndRemoveUntil(
            context, 'loginHome', (route) => false);
      },
      child: RefreshIndicator(
        onRefresh: cancelAppointmentRequest,
        child: Scaffold(
          key: _scaffoldKey,
          drawer: const ModernDrawer(),
          appBar: AppBar(
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
              onPressed: () => _scaffoldKey.currentState!.openDrawer(),
              icon: const AppIcon(AppIcons.menu, size: 22),
            ),
            // The whole title, shrunk to fit rather than cut
            // ("Canceled Appointme…" on a phone, TestMu check 1 Jan).
            title: FittedBox(
              key: const ValueKey('cancelled-title'),
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                getTranslated(context, AppString.cancel_appointment_heading)
                    .toString(),
                maxLines: 1,
              ),
            ),
          ),
          body: FutureBuilder(
              future: cancelAppointment,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                final result = snapshot.data;
                if (result is BaseModel && result.data == null) {
                  // A failed load is not "no cancelled appointments".
                  return ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                    children: [
                      ClayEmptyState(
                        key: const ValueKey('cancelled-load-failed'),
                        icon: 'calendar',
                        message: tr(context, 'load_failed',
                            "Couldn't load. Check your internet and try again."),
                        actionLabel: tr(context, 'load_retry', 'Try again'),
                        onAction: () => setState(() {
                          cancelAppointment = cancelAppointmentRequest();
                        }),
                      ),
                    ],
                  );
                }
                final searching = _search.text.isNotEmpty;
                final list = searching
                    ? _searchResult
                    : cancelAppointmentReq.reversed.toList();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => FocusScope.of(context).unfocus(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      // Lively: the shared Lively search pill, as on
                      // Appointment History (flag off: as before).
                      if (LivelyUi.on)
                        LivelySearchField(
                          key: const ValueKey('cancelled-search-lively'),
                          controller: _search,
                          onChanged: onSearchTextChanged,
                          hint: getTranslated(
                                  context, AppString.search_cancel_appointment)
                              .toString(),
                          moreHints: [
                            tr(context, 'lively_try_patient_name',
                                'Try a patient’s name'),
                          ],
                          clearLabel: tr(
                              context, 'lively_clear_search', 'Clear search'),
                        )
                      else
                        TextField(
                          controller: _search,
                          onChanged: onSearchTextChanged,
                          decoration: InputDecoration(
                            hintText: getTranslated(context,
                                    AppString.search_cancel_appointment)
                                .toString(),
                            prefixIcon:
                                const AppIcon(AppIcons.search, size: 21),
                          ),
                        ),
                      const SizedBox(height: 14),
                      if (cancelAppointmentReq.isEmpty)
                        ClayEmptyState(
                            icon: 'calendar',
                            message: getTranslated(context,
                                    AppString.cancel_appointment_empty) ??
                                'No cancelled appointments.')
                      else ...[
                        ClaySectionTitle(
                          getTranslated(
                                  context, AppString.cancel_appointment_heading)
                              .toString(),
                          action: getTranslated(context,
                                      AppString.cancel_appointment_length)
                                  .toString() +
                              " ${cancelAppointmentReq.length}",
                        ),
                        if (searching && list.isEmpty)
                          ClayEmptyState(
                              icon: 'calendar',
                              message: getTranslated(
                                      context, AppString.result_not_found)
                                  .toString())
                        else
                          for (final (i, item) in list.indexed)
                            _buildRow(item, i),
                      ],
                    ],
                  ),
                );
              }),
        ),
      ),
    );
  }

  /// One cancelled visit: who, when, where, and the amount.
  Widget _buildRow(AppointmentCancel item, [int index = 0]) {
    // Lively: each visit on a calm colour block with its own ink, as on
    // Appointment History (flag off: the white card as before).
    final block = LivelyUi.on ? Lively.cycle(index) : null;
    final muted = block?.ink ?? Clay.muted;
    return GlassCard(
      key: ValueKey('cancelled-row-$index'),
      livelyBlock: block,
      margin: const EdgeInsets.only(bottom: 12),
      radius: block != null ? Lively.radiusTile : 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PersonAvatar(
              name: item.patientName, imageUrl: item.user?.fullImage, size: 48),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.patientName ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Clay.text(15.5,
                        weight: FontWeight.w700, color: block?.ink)),
                const SizedBox(height: 3),
                Text(
                    getTranslated(context, AppString.home_age_data).toString() +
                        ": " +
                        item.age.toString(),
                    style: Clay.text(13, color: muted)),
                if ((item.patientAddress ?? '').isNotEmpty)
                  Text(item.patientAddress!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Clay.text(13, color: muted)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  IntrinsicWidth(
                    child: ClayChip(
                        DateUtil().formattedDate(DateTime.parse(item.date!)),
                        icon: AppIcons.calendarToday),
                  ),
                  if (item.time != null)
                    IntrinsicWidth(
                        child: ClayChip(item.time!, icon: AppIcons.schedule)),
                ]),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            SharedPreferenceHelper.getString(Preferences.currency_symbol) +
                item.amount.toString(),
            style: Clay.text(15.5,
                color: block?.ink ?? Clay.deep, weight: FontWeight.w700),
          ),
        ],
      ),
    );
  }

  Future<BaseModel<CancelAppointment>> cancelAppointmentRequest() async {
    CancelAppointment response;
    try {
      cancelAppointmentReq.clear();
      _userCancel.clear();
      response = await RestClient(await RetroApi().dioData(context))
          .cancelAppointmentRequest();
      setState(() {
        cancelAppointmentReq.addAll(response.data!);
        _userCancel.addAll(response.data!);
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  onSearchTextChanged(String text) async {
    _searchResult.clear();
    if (text.isEmpty) {
      setState(() {});
      return;
    }
    cancelAppointmentReq.forEach((cancelAppointmentData) {
      if ((cancelAppointmentData.patientName ?? "")
          .toLowerCase()
          .contains(text.toLowerCase())) {
        _searchResult.add(cancelAppointmentData);
      }
    });
    setState(() {});
  }
}

class DateUtil {
  static const DATE_FORMAT = 'dd-MM-yyyy';

  String formattedDate(DateTime dateTime) {
    return DateFormat(DATE_FORMAT).format(dateTime);
  }
}
