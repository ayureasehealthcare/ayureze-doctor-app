import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/chat/providers/home_provider.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/care_plan_strings.dart';
import 'package:doctro/constant/history_strings.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/widgets/appointment_status_confirm.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/DoctorStatusChange.dart';
import 'package:doctro/model/AllMedicines.dart';
import 'package:doctro/model/appointment_details.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_loader.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:doctro/widgets/osler_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:flutter/services.dart';
import 'package:full_screen_image_null_safe/full_screen_image_null_safe.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../chat/constants/firestore_constants.dart';
import '../../chat/models/user_chat.dart';
import '../../chat/pages/chat_page.dart';
import '../videoCall/video_Call.dart';
import 'package:doctro/screens/copilot/care_plan_screen.dart';
import 'package:doctro/screens/home page/patient_history_screen.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/widgets/astra_fill_display.dart';
import 'package:doctro/widgets/patient_readings.dart';
import 'package:doctro/widgets/pre_visit_summary.dart';
import 'package:doctro/services/astra_service.dart';
import 'package:doctro/services/patient_intake_resolver.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/copilot_brief.dart';
import 'package:doctro/widgets/adherence_card.dart';
import 'package:doctro/widgets/swastu_plan_card.dart';
import 'package:doctro/widgets/programme_card.dart';
import 'package:doctro/screens/copilot/dictate_notes_screen.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/ayurveda_card.dart';

class patientDetailsScreen extends StatefulWidget {
  final int? id;

  patientDetailsScreen({this.id});

  @override
  _patientDetailsScreenState createState() => _patientDetailsScreenState();
}

//Pass Medicine list in pdf
List medicineData = [];
List<Map<String, dynamic>> listOfMedicine = [];

//Add Medicine List
List<String> medicineReq = [];

class _patientDetailsScreenState extends State<patientDetailsScreen>
    with TickerProviderStateMixin {
  //Set Loader
  Future? appointmentDetail;

  // Astra Fill Data (Health intake from patient's app)
  final AstraService _astraService = AstraService();
  Map<String, dynamic>? _astraFillData;
  bool _isLoadingAstraFill = false;
  // True when Astra couldn't be reached; shows an error card, not "no data".
  bool _astraFillFailed = false;
  int _astraFillRequest = 0;

  //Pdf Pass Data
  String? valueDays;
  bool? alertValueFirst = false;
  bool? alertValueSecond = false;
  bool? alertValueThird = false;

  //alert dialog validation
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  //set high/width using mediaQuery
  double? width;
  late double height;

  //Set List for Report Image
  List<String> reportImages = [];

  //set hide show approve and cancel button
  bool hideButton = true;

  //checkbox
  List<Tab> tabList = [];
  TabController? _tabController;

  //Add Medicine Data dialog
  TextEditingController _days = TextEditingController();
  String? selectedMedicineValue;

  //Show Signal Appointment Details
  int? id;
  int? userId;
  int? age;
  double? amount;
  String? phoneNo = "";
  String? name = "";
  String? appointmentId = "";
  String? patientAddress = "";
  String date = "";
  String? illness = "";
  String? note = "";
  String? drugEffect = "";
  String? time = "";
  String? fullImage = "";
  String? appointment = "";
  String? appointmentType = "";
  String? appointmentStatus = "";
  String? pdf = "";
  late HomeProvider homeProvider;
  int isInsured = 0;

  /// The patient's Firebase uid: from the appointment when the server sends
  /// it, else from the Astra patient matched by phone.
  String? _userFirebaseUid;
  String? _astraUid;

  /// The id Astra files this patient's records under (see
  /// [astraPatientIdFor]): the Firebase uid, else the AyurEze user id.
  String get _astraPatientId => astraPatientIdFor(
      firebaseUid: _userFirebaseUid ?? _astraUid, userId: userId);
  String policyInsurerName = "";
  String policyNumber = "";

  void initState() {
    super.initState();
    homeProvider = Provider.of(context, listen: false);
    id = widget.id;
    Future.delayed(Duration.zero, () {
      // Loads the Astra intake too, once the patient's phone is known.
      appointmentDetail = appointmentDetails();

      tabList.add(new Tab(
        text: getTranslated(context, AppString.patient_information).toString(),
      ));
      tabList.add(new Tab(
        text: getTranslated(context, AppString.patient_illness).toString(),
      ));
      tabList.add(new Tab(
        text: getTranslated(context, AppString.doctor_prescription).toString(),
      ));
      _tabController = new TabController(vsync: this, length: tabList.length);

      listOfMedicine.clear();

      // allMedicinesRequest();
    });
  }

  /// Load Astra Fill data (health intake submitted by patient).
  ///
  /// The appointment's user id is a Laravel id, not an Astra id, so it is
  /// never used to look up the intake: that could show another patient's
  /// record. The Astra patient is found by phone and used only if the phone
  /// matches; otherwise nothing is shown.
  Future<void> _loadAstraFillData() async {
    final int request = ++_astraFillRequest;
    if (!mounted) return;
    setState(() {
      _isLoadingAstraFill = true;
      _astraFillFailed = false;
    });
    final result = await resolvePatientIntake(
      phone: phoneNo,
      searchByPhone: _astraService.searchPatientsOrThrow,
      latestIntake: _astraService.getLatestAstraFillOrThrow,
    );
    // A newer load started (or the screen closed) while this one ran.
    if (!mounted || request != _astraFillRequest) return;
    setState(() {
      _astraFillData = result.intake;
      _astraFillFailed = result.failed;
      _astraUid = result.uid ?? _astraUid;
      _isLoadingAstraFill = false;
    });
  }

  Widget _astraFillErrorCard() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            AppIcon(AppIcons.error, color: AyurezeTheme.remoteRed100),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ScreenStrings.of(context)(ScreenStrings.intakeFailed),
                style: TextStyle(color: AyurezeTheme.textSecondary),
              ),
            ),
            TextButton(
              onPressed: _isLoadingAstraFill ? null : _loadAstraFillData,
              child: Text(ScreenStrings.of(context)('copilot_retry')),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, String> body = {};

  @override
  void dispose() {
    // Null when the screen closes before the first frame's setup ran.
    _tabController?.dispose();
    _days.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    homeProvider = Provider.of(context, listen: false);
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: AppIcon(AppIcons.arrowBackIosNew,
              color: Clay.deep, size: 20),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
            getTranslated(context, AppString.patient_information) ?? 'Patient',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Clay.heading(22)),
      ),
      body: FutureBuilder(
          future: appointmentDetail,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.done) {
              return SingleChildScrollView(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    FocusScope.of(context).requestFocus(new FocusNode());
                  },
                  child: Column(
                    children: [
                      _header(context),
                      // Swastu's "since last visit" brief and the visit
                      // notes dictation, at the top of the patient page.
                      PreVisitBriefCard(
                        key: ValueKey('brief-${_copilotPatient ?? ''}'),
                        patient: _copilotPatient,
                      ),
                      // Phase C4: doses and check-in days since the last
                      // visit (numbers only); hidden unless the flag is on
                      // and the patient is this doctor's.
                      AdherenceCard(
                        key: ValueKey('adherence-${_copilotPatient ?? ''}'),
                        patient: _copilotPatient,
                      ),
                      // Phase J: the doctor's notes and plan for Swastu
                      // (AI draft, approved by the doctor); hidden unless
                      // the remote flag is on.
                      SwastuPlanCard(
                        key: ValueKey('swastu-plan-${_copilotPatient ?? ''}'),
                        patient: _copilotPatient,
                      ),
                      // The patient's 90-day programme (hidden without one).
                      ProgrammeCard(
                        key: ValueKey('programme-${_copilotPatient ?? ''}'),
                        patient: _copilotPatient,
                      ),
                      // The visit's Ayurveda assessment (spec §26): last
                      // confirmed findings and the way into the record.
                      AyurvedaCard(
                        key: ValueKey('ayurveda-${_copilotPatient ?? ''}-$id'),
                        patient: _copilotPatient,
                        patientName: name ?? "Patient",
                        appointmentId: id?.toString(),
                        appointmentType: appointmentType,
                      ),
                      if (_copilotPatient != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(spacing: 10, runSpacing: 10, children: [
                              // Swastu drafts the note from the dictation.
                              ClayButton(
                                label: tr(context, AppString.info_dictate_notes,
                                    'Dictate notes'),
                                tone: ClayTone.white,
                                leading: const SwastuAvatar(
                                    mood: 'talking', size: 26),
                                onPressed: _openDictation,
                              ),
                              // The doctor-approved care plan (versions,
                              // approve, withdraw).
                              ClayButton(
                                key: const ValueKey('patient-care-plan'),
                                label: tr(context, CarePlanStrings.button,
                                    'Care plan'),
                                tone: ClayTone.white,
                                icon: AppIcons.assignmentTurnedIn,
                                onPressed: _openCarePlan,
                              ),
                              // Read only: past prescriptions, documents
                              // and intake forms (after a visit).
                              if (_astraPatientId.isNotEmpty)
                                ClayButton(
                                  key: const ValueKey('patient-history'),
                                  label: HistoryStrings.t(
                                      context, 'hist_button'),
                                  tone: ClayTone.white,
                                  icon: AppIcons.history,
                                  onPressed: _openHistory,
                                ),
                            ]),
                          ),
                        ),
                      Container(
                        margin: const EdgeInsets.fromLTRB(16, 18, 16, 4),
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: AppLook.card.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppLook.rim(1.0)),
                        ),
                        // Three tabs in a row: keep their labels inside on big text.
                        child: MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.1,
                          child: TabBar(
                            controller: _tabController,
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            indicator: BoxDecoration(
                              gradient: Clay.greenFace,
                              borderRadius: BorderRadius.circular(15),
                              boxShadow: const [
                                BoxShadow(
                                    color: Clay.edge, offset: Offset(0, 3))
                              ],
                            ),
                            labelColor: Colors.white,
                            unselectedLabelColor: Clay.muted,
                            labelStyle: Clay.text(13, weight: FontWeight.w700),
                            unselectedLabelStyle:
                                Clay.text(13, weight: FontWeight.w600),
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            tabs: tabList,
                          ),
                        ),
                      ),
                      // The chosen tab's content sits in the page (one
                      // scroll), not in a box fixed at 54% of the screen.
                      AnimatedBuilder(
                        animation: _tabController ??
                            const AlwaysStoppedAnimation<double>(0),
                        builder: (context, _) => [
                            ///tab 1
                            SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              // The page scrolls as one: no inner scroll.
                              physics: const NeverScrollableScrollPhysics(),
                              child: Column(
                                children: [
                                  hideButton == false
                                      ? Column(
                                          children: [
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment
                                                      .spaceBetween,
                                              children: [
                                                Flexible(
                                                  child: Container(
                                                    margin: EdgeInsets.only(
                                                        left: width! * 0.06,
                                                        top: height * 0.01,
                                                        right: 8),
                                                    alignment:
                                                        AlignmentDirectional
                                                            .topStart,
                                                    child: Text(
                                                      getTranslated(
                                                              context,
                                                              AppString
                                                                  .information_appointment_status)
                                                          .toString(),
                                                      style: TextStyle(
                                                          fontSize: 18,
                                                          color: AyurezeTheme
                                                              .textPrimary),
                                                    ),
                                                  ),
                                                ),
                                                appointmentStatus == 'approve'
                                                    ? Flexible(
                                                        child: Padding(
                                                          padding:
                                                              EdgeInsets.only(
                                                                  right:
                                                                      width! *
                                                                          0.06,
                                                                  top: 5,
                                                                  left: 8),
                                                          child: ClayButton(
                                                            label: getTranslated(
                                                                    context,
                                                                    AppString
                                                                        .information_complete_status)
                                                                .toString(),
                                                            icon: Icons
                                                                .check_rounded,
                                                            small: true,
                                                            loading:
                                                                _statusBusy,
                                                            onPressed: _statusBusy
                                                                ? null
                                                                : () =>
                                                                    confirmStatusChange(
                                                                        "complete"),
                                                          ),
                                                        ),
                                                      )
                                                    : const SizedBox.shrink(),
                                              ],
                                            ),
                                            Container(
                                              margin: EdgeInsets.only(
                                                  left: width! * 0.06,
                                                  top: height * 0.001,
                                                  right: width! * 0.06),
                                              alignment:
                                                  AlignmentDirectional.topStart,
                                              // The status as a badge, not
                                              // the server's raw word.
                                              child: OslerStatusBadge(
                                                status: OslerStatusBadge
                                                    .fromString(
                                                        appointmentStatus ??
                                                            ''),
                                              ),
                                            ),
                                          ],
                                        )
                                      : StatefulBuilder(
                                          builder: (context, myState) {
                                          return Visibility(
                                            visible: hideButton,
                                            child: Padding(
                                              padding: EdgeInsets.fromLTRB(
                                                  width! * 0.06,
                                                  12,
                                                  width! * 0.06,
                                                  4),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Expanded(
                                                    child: ClayButton(
                                                      label: getTranslated(
                                                              context,
                                                              AppString
                                                                  .information_approve_status)
                                                          .toString(),
                                                      icon: AppIcons.check,
                                                      expand: true,
                                                      loading: _statusBusy,
                                                      onPressed: _statusBusy
                                                          ? null
                                                          : () =>
                                                              confirmStatusChange(
                                                                  "approve"),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: ClayButton(
                                                      label: getTranslated(
                                                              context,
                                                              AppString
                                                                  .information_cancel_status)
                                                          .toString(),
                                                      icon: AppIcons.close,
                                                      tone: ClayTone.danger,
                                                      expand: true,
                                                      loading: _statusBusy,
                                                      onPressed: _statusBusy
                                                          ? null
                                                          : () =>
                                                              confirmStatusChange(
                                                                  "cancel"),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      getTranslated(
                                              context,
                                              AppString
                                                  .information_patient_name)
                                          .toString(),
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: AyurezeTheme.textPrimary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.001,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '$name',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      getTranslated(context,
                                              AppString.information_patient_age)
                                          .toString(),
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: AyurezeTheme.textPrimary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.001,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '$age',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      getTranslated(
                                              context,
                                              AppString
                                                  .information_patient_phone_number)
                                          .toString(),
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: AyurezeTheme.textPrimary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.001,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '$phoneNo',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      getTranslated(
                                              context,
                                              AppString
                                                  .information_patient_time)
                                          .toString(),
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: AyurezeTheme.textPrimary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.001,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '$time',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      getTranslated(
                                              context,
                                              AppString
                                                  .information_patient_address)
                                          .toString(),
                                      style: TextStyle(
                                          fontSize: 18,
                                          color: AyurezeTheme.textPrimary),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.001,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '$patientAddress',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 2,
                                    ),
                                  ),

                                  ///Patient Insured
                                  isInsured == 0
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.01,
                                              right: width! * 0.06),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            getTranslated(context,
                                                    AppString.patientInsured)
                                                .toString(),
                                            style: TextStyle(
                                                fontSize: 18,
                                                color:
                                                    AyurezeTheme.textPrimary),
                                          ),
                                        )
                                      : SizedBox(),
                                  isInsured == 0
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.001,
                                              right: width! * 0.06),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            "${isInsured == 1 ? isInsured : getTranslated(context, AppString.patientIsNotInsured).toString()}",
                                            style: TextStyle(
                                                fontSize: 15,
                                                color:
                                                    AyurezeTheme.textSecondary),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 2,
                                          ),
                                        )
                                      : SizedBox(),

                                  ///Policy Provider
                                  isInsured == 1
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.01,
                                              right: width! * 0.06),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            getTranslated(context,
                                                    AppString.policy_provider)
                                                .toString(),
                                            style: TextStyle(
                                                fontSize: 18,
                                                color:
                                                    AyurezeTheme.textPrimary),
                                          ),
                                        )
                                      : SizedBox(),
                                  isInsured == 1
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.001,
                                              right: width! * 0.06),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            '$policyInsurerName',
                                            style: TextStyle(
                                                fontSize: 15,
                                                color:
                                                    AyurezeTheme.textSecondary),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 2,
                                          ),
                                        )
                                      : SizedBox(),

                                  ///Policy Number
                                  isInsured == 1
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.01,
                                              right: width! * 0.06),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            getTranslated(context,
                                                    AppString.policy_number)
                                                .toString(),
                                            style: TextStyle(
                                                fontSize: 18,
                                                color:
                                                    AyurezeTheme.textPrimary),
                                          ),
                                        )
                                      : SizedBox(),
                                  isInsured == 1
                                      ? Container(
                                          margin: EdgeInsets.only(
                                              left: width! * 0.06,
                                              top: height * 0.001,
                                              right: width! * 0.06,
                                              bottom: 20),
                                          alignment:
                                              AlignmentDirectional.topStart,
                                          child: Text(
                                            '$policyNumber',
                                            style: TextStyle(
                                                fontSize: 15,
                                                color:
                                                    AyurezeTheme.textSecondary),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 2,
                                          ),
                                        )
                                      : SizedBox(),
                                ],
                              ),
                            ),

                            ///tab 2
                            SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              // The page scrolls as one: no inner scroll.
                              physics: const NeverScrollableScrollPhysics(),
                              child: Column(
                                children: [
                                  // NEW: Astra Fill Widget - Shows health intake from patient's app
                                  // Only data resolved by phone (see
                                  // _loadAstraFillData); never loaded by
                                  // the Laravel user id.
                                  if (_astraFillFailed)
                                    _astraFillErrorCard()
                                  else if (userId != null &&
                                      _astraFillData != null &&
                                      _astraFillData!.isNotEmpty)
                                    AstraFillDisplayWidget(
                                      key: ValueKey(_astraFillData.hashCode),
                                      patientId: userId.toString(),
                                      preloadedData: _astraFillData,
                                    ),
                                  PreVisitSummaryCard(
                                    key: ValueKey(_astraFillData.hashCode ^
                                        (illness ?? '').hashCode),
                                    notes: previsitNotes(
                                      age: age,
                                      visitFor: appointment,
                                      illness: illness,
                                      drugEffect: drugEffect,
                                      note: note,
                                      intake: _astraFillData,
                                    ),
                                  ),

                                  PatientReadingsCard(
                                    key: ValueKey('readings-$phoneNo'),
                                    phone: phoneNo,
                                  ),
                                  SizedBox(height: 8),

                                  // Original illness information section
                                  Center(
                                    child: Container(
                                      margin: EdgeInsets.only(
                                          left: width! * 0.06,
                                          top: height * 0.02,
                                          right: width! * 0.06),
                                      alignment: AlignmentDirectional.topStart,
                                      child: Text(
                                        getTranslated(
                                                context,
                                                AppString
                                                    .information_patient_illness_information)
                                            .toString(),
                                        style: TextStyle(
                                            fontSize: 18,
                                            color: AyurezeTheme.textPrimary),
                                      ),
                                    ),
                                  ),
                                  Container(
                                    margin: EdgeInsets.only(
                                        left: width! * 0.06,
                                        top: height * 0.01,
                                        right: width! * 0.06),
                                    alignment: AlignmentDirectional.topStart,
                                    child: Text(
                                      '* ' + '$illness',
                                      style: TextStyle(
                                          fontSize: 15,
                                          color: AyurezeTheme.textSecondary),
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      margin: EdgeInsets.only(
                                          left: width! * 0.06,
                                          top: height * 0.01,
                                          right: width! * 0.06),
                                      alignment: AlignmentDirectional.topStart,
                                      child: Text(
                                        getTranslated(
                                                context,
                                                AppString
                                                    .information_side_effect_drug)
                                            .toString(),
                                        style: TextStyle(
                                            fontSize: 18,
                                            color: AyurezeTheme.textPrimary),
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      margin: EdgeInsets.only(
                                          left: width! * 0.06,
                                          top: height * 0.01,
                                          right: width! * 0.06),
                                      alignment: AlignmentDirectional.topStart,
                                      child: Text(
                                        ' *  $drugEffect',
                                        style: TextStyle(
                                            fontSize: 15,
                                            color: AyurezeTheme.textSecondary),
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      margin: EdgeInsets.only(
                                          left: width! * 0.06,
                                          top: height * 0.02,
                                          right: width! * 0.06),
                                      alignment: AlignmentDirectional.topStart,
                                      child: Text(
                                        getTranslated(context,
                                                AppString.information_note)
                                            .toString(),
                                        style: TextStyle(
                                            fontSize: 18,
                                            color: AyurezeTheme.textPrimary),
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Container(
                                      margin: EdgeInsets.only(
                                          left: width! * 0.06,
                                          top: height * 0.01,
                                          right: width! * 0.06),
                                      alignment: AlignmentDirectional.topStart,
                                      child: Text(
                                        ' * $note',
                                        style: TextStyle(
                                            fontSize: 15,
                                            color: AyurezeTheme.textSecondary),
                                      ),
                                    ),
                                  ),
                                  reportImages.length == 0
                                      ? Container()
                                      : Center(
                                          child: Container(
                                            margin: EdgeInsets.only(
                                                left: width! * 0.06,
                                                top: height * 0.02,
                                                right: width! * 0.06),
                                            alignment:
                                                AlignmentDirectional.topStart,
                                            child: Text(
                                              getTranslated(
                                                      context,
                                                      AppString
                                                          .information_report_image_title)
                                                  .toString(),
                                              style: TextStyle(
                                                  fontSize: 18,
                                                  color:
                                                      AyurezeTheme.textPrimary),
                                            ),
                                          ),
                                        ),
                                  Container(
                                    margin: EdgeInsets.symmetric(
                                        horizontal: width! * 0.05),
                                    height: 120,
                                    width: width,
                                    child: GridView.builder(
                                      physics: NeverScrollableScrollPhysics(),
                                      shrinkWrap: true,
                                      scrollDirection: Axis.vertical,
                                      itemCount: reportImages.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                      ),
                                      itemBuilder: (context, index) {
                                        return Card(
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Container(
                                              height: 100,
                                              width: 100,
                                              margin: EdgeInsets.all(5),
                                              child: FullScreenWidget(
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                  child: Image.network(
                                                    reportImages[index],
                                                    fit: BoxFit.fitWidth,
                                                  ),
                                                ),
                                              )),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            ///tab 3
                            SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              // The page scrolls as one: no inner scroll.
                              physics: const NeverScrollableScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: double.infinity,
                                    margin: EdgeInsets.symmetric(
                                      horizontal: width! * 0.06,
                                      vertical: 12,
                                    ),
                                    child: ClayButton(
                                      label: tr(
                                          context,
                                          AppString.info_smart_prescribe,
                                          'Smart Prescribe'),
                                      leading:
                                          const ClayIcon('capsule', size: 24),
                                      expand: true,
                                      onPressed: () async {
                                        final sent = await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                PrescriptionScreen(
                                              // The Firebase uid when known (the
                                              // patient app reads by it), else
                                              // the AyurEze user id.
                                              patientId: _astraPatientId,
                                              patientName: name ?? "Patient",
                                              patientPhone: phoneNo,
                                              doctorId: SharedPreferenceHelper
                                                  .doctorIdOrNull(),
                                              appointmentId: id?.toString(),
                                              astraFillData: _astraFillData,
                                            ),
                                          ),
                                        );
                                        // Offer a care plan from what was sent.
                                        if (context.mounted) {
                                          await offerCarePlanAfterPrescription(
                                              context,
                                              result: sent,
                                              patient: _copilotPatient,
                                              patientName: name ?? 'Patient',
                                              appointmentId: id?.toString());
                                        }
                                      },
                                    ),
                                  ),
                                  SizedBox(height: 14),
                                ],
                              ),
                            ),
                        ][_tabController?.index ?? 0],
                      ),
                    ],
                  ),
                ),
              );
            } else {
              return Center(child: OslerLoader());
            }
          }),
    );
  }

  void _showCallSheet() {
    showPolishedSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const ClayIcon('call', size: 28),
                title: Text(getTranslated(context, "call_text").toString()),
                onTap: () {
                  Navigator.of(bc).pop();
                  if (SharedPreferenceHelper.getBoolean(
                          Preferences.is_logged_in) ==
                      true) {
                    launchUrl(Uri.parse("tel:$phoneNo"));
                  }
                },
              ),
              if (appointmentType == 'video')
                ListTile(
                  leading: AppIcon(AppIcons.videocam, color: Clay.deep),
                  title: Text(getTranslated(context, "video_call").toString()),
                  onTap: () {
                    Navigator.of(bc).pop();
                    if (SharedPreferenceHelper.getBoolean(
                            Preferences.is_logged_in) ==
                        true) {
                      _addVideoOverlay(context);
                    }
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _openChat() {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => ChatPage(
                  peerId: body['peerId'].toString(),
                  peerAvatar: body['peerAvatar'].toString(),
                  peerNickname: body['nickName'].toString(),
                  token: body['token'].toString(),
                  isNavigate: 'chatHome',
                )));
  }

  Widget _infoTile(String label, String value) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label.toUpperCase(),
                maxLines: 1, style: Clay.label(color: Clay.muted, size: 11))),
        const SizedBox(height: 4),
        if (!value.trim().contains(' '))
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value,
                  maxLines: 1,
                  style: Clay.text(14.5, weight: FontWeight.w700).copyWith(fontFeatures: Clay.tabular)))
        else
          Text(value,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: Clay.text(14.5, weight: FontWeight.w700)
                  .copyWith(fontFeatures: Clay.tabular)),
      ]),
    );
  }

  String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// "₹500": the saved currency symbol (₹ when none was saved, rather than
  /// the "N_A" placeholder), without a trailing ".0".
  String _amountText() {
    final saved = SharedPreferenceHelper.getString(Preferences.currency_symbol);
    final symbol = (saved.isEmpty || saved == 'N_A') ? '₹' : saved;
    final a = amount;
    if (a == null) return '-';
    return symbol +
        (a == a.roundToDouble() ? a.toInt().toString() : a.toStringAsFixed(2));
  }

  /// Photo (or initials), name, booking id, Call / Message, and the
  /// amount, date and visit type.
  Widget _header(BuildContext context) {
    final status = (appointmentStatus ?? '').trim();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Column(children: [
        GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Row(children: [
              PersonAvatar(name: name, imageUrl: fullImage, size: 76),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // The localized status badge, not the server's word.
                      if (status.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: OslerStatusBadge(
                              status: OslerStatusBadge.fromString(status)),
                        ),
                      Text('${name ?? ''}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Clay.heading(26)),
                      const SizedBox(height: 2),
                      Text(
                        getTranslated(context, AppString.information_booking_id)
                                .toString() +
                            '$appointmentId',
                        style: Clay.text(13.5, color: Clay.muted),
                      ),
                    ]),
              ),
            ]),
            const SizedBox(height: 14),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: ClayButton(
                  label: tr(context, AppString.info_call, 'Call'),
                  tone: ClayTone.white,
                  leading: const ClayIcon('call', size: 20),
                  expand: true,
                  onPressed: _showCallSheet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ClayButton(
                  label: tr(context, AppString.info_message, 'Message'),
                  tone: ClayTone.white,
                  icon: AppIcons.chatBubbleOutline,
                  expand: true,
                  onPressed: _openChat,
                ),
              ),
            ]),
            // Finds the patient's chat record for Message.
            StreamBuilder<QuerySnapshot>(
              stream: homeProvider.getStreamFireStoreSpecificUser(
                  FirestoreConstants.pathUserCollection, 1, userId.toString()),
              builder: (BuildContext context,
                  AsyncSnapshot<QuerySnapshot> snapshot) {
                if (snapshot.hasData && (snapshot.data?.docs.length ?? 0) > 0) {
                  UserChat userChat =
                      UserChat.fromDocument(snapshot.data!.docs[0]);
                  body = {
                    "peerId": userChat.id,
                    "nickName": userChat.nickname,
                    "peerAvatar": userChat.photoUrl,
                    "token": userChat.token
                  };
                }
                return const SizedBox.shrink();
              },
            ),
          ]),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: _infoTile(
                  getTranslated(context, AppString.information_amount)
                      .toString(),
                  _amountText()),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: _infoTile(
                    getTranslated(context, AppString.information_date)
                        .toString(),
                    date)),
            const SizedBox(width: 10),
            Expanded(
              child: _infoTile(
                getTranslated(context, AppString.information_appointment)
                    .toString(),
                [
                  _cap(appointmentType ?? '-'),
                  if ((appointment ?? '').isNotEmpty) _cap(appointment!)
                ].join(' · '),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  /// A status change is on its way: the status buttons wait for it, so a
  /// second tap can't send it twice.
  bool _statusBusy = false;

  Future<void> confirmStatusChange(String status) async {
    if (_statusBusy) return;
    if (await confirmAppointmentStatus(context, status) && mounted) {
      await statusChangeRequest(status);
    }
  }

  Future<BaseModel<DoctorStatusChange>> statusChangeRequest(
      String status) async {
    if (_statusBusy) return BaseModel();
    Map<String, dynamic> body = {"id": id, "status": status};

    DoctorStatusChange response;

    setState(() => _statusBusy = true);
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .doctorStatusChangeRequest(body);
      if (!mounted) return BaseModel()..data = response;
      // Only a change the server confirmed is shown; a refusal leaves the
      // status as it was.
      if (response.success != true) {
        setState(() => _statusBusy = false);
        _statusChangeFailed();
        return BaseModel()..data = response;
      }
      setState(() {
        _statusBusy = false;
        if (status == 'approve') {
          appointmentStatus = 'approve';
        } else if (status == 'complete') {
          appointmentStatus = 'complete';
        } else {
          appointmentStatus = 'cancel';
        }

        hideButton = false;
      });
      final msg = response.msg;
      if (msg != null && msg.isNotEmpty) {
        OslerToast.success(context, msg);
      }
      if (status == 'complete') {
        showSuccessMoment(context, color: AyurezeTheme.forestDeep);
      }
    } catch (error) {
      if (mounted) {
        setState(() => _statusBusy = false);
        _statusChangeFailed();
      }
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  void _statusChangeFailed() => OslerToast.error(
      context,
      tr(context, 'info_status_change_failed',
          "Couldn't update the appointment. Please try again."));

  Future<BaseModel<AllMedicines>> allMedicinesRequest() async {
    AllMedicines response;

    try {
      medicineReq.clear();

      response =
          await RestClient(await RetroApi().dioData(context)).allMedicines();
      setState(() {
        for (int i = 0; i < response.data!.length; i++) {
          medicineReq.add(response.data![i].name.toString());
        }
      });
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<AppointmentDetails>> appointmentDetails() async {
    AppointmentDetails response;

    try {
      response = await RestClient(await RetroApi().dioData(context))
          .appointmentDetails(id);
      if (!mounted) return BaseModel()..data = response;
      final data = response.data;
      if (data == null) {
        return BaseModel()..data = response;
      }
      // Parse outside setState so a bad value can't throw mid-update.
      final double? parsedAmount = double.tryParse('${data.amount ?? ''}');
      final DateTime? parsedDate = DateTime.tryParse(data.date ?? '');
      final String formattedDate =
          parsedDate != null ? DateUtil().formattedDate(parsedDate) : '';
      setState(() {
        name = data.patientName;
        age = data.age;
        amount = parsedAmount;
        date = formattedDate;
        phoneNo = data.phoneNo;
        patientAddress = data.patientAddress;
        illness = data.illnessInformation;
        note = data.note;
        appointmentId = data.appointmentId;
        drugEffect = data.drugEffect;
        time = data.time;
        fullImage = data.user?.fullImage;
        appointment = data.appointmentFor;
        appointmentType = data.appointmentType;
        appointmentStatus = data.appointmentStatus;
        userId = data.userId;
        _userFirebaseUid = data.user?.firebaseUid;
        pdf = data.pdf;
        reportImages
          ..clear()
          ..addAll(data.reportImage ?? const []);
        isInsured = data.isInsured ?? 0;
        policyInsurerName = data.policyInsurerName ?? "";
        policyNumber = data.policyNumber ?? "";
        appointmentStatus == 'Approve' ? hideButton = false : hideButton = true;
        appointmentStatus == 'pending' ? hideButton = true : hideButton = false;
      });
      // Now that the patient's phone is known, load their Astra intake.
      _loadAstraFillData();
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  /// The patient for the co-pilot: the visit's phone, else the user id.
  String? get _copilotPatient =>
      copilotPatientRef(phone: phoneNo, userId: userId);

  void _openCarePlan() {
    final patient = _copilotPatient;
    if (patient == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CarePlanScreen(
          patient: patient,
          patientName: name ?? "Patient",
          appointmentId: id?.toString(),
        ),
      ),
    );
  }

  void _openHistory() {
    final patient = _astraPatientId;
    if (patient.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PatientHistoryScreen(
          patientId: patient,
          patientName: name ?? "Patient",
        ),
      ),
    );
  }

  void _openDictation() {
    final patient = _copilotPatient;
    if (patient == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DictateNotesScreen(
          patient: patient,
          patientId: _astraPatientId,
          patientName: name ?? "Patient",
          patientPhone: phoneNo,
          appointmentId: id?.toString(),
        ),
      ),
    );
  }

  _addVideoOverlay(BuildContext context) async {
    await Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => VideoCall(
                  id: userId,
                  callEnd: false,
                  flag: "OutGoing",
                )));
    // The call ended: offer to dictate the visit notes while they're fresh.
    if (!mounted || _copilotPatient == null) return;
    ScaffoldMessenger.of(this.context).showPolishedSnackBar(SnackBar(
      content: Text(ScreenStrings.of(this.context)(ScreenStrings.callEnded)),
      duration: const Duration(seconds: 12),
      action: SnackBarAction(
          label: ScreenStrings.of(this.context)(ScreenStrings.dictateNotes),
          onPressed: _openDictation),
    ));
    // OverlayService().addVideosOverlay(
    //   context,
    //   VideoCall(
    //     id: userId,
    //     callEnd: false,
    //     flag: "OutGoing",
    //   ),
    // );
  }
}

class DataTableWidget extends StatefulWidget {
  @override
  _DataTableWidgetState createState() => _DataTableWidgetState();
}

class _DataTableWidgetState extends State<DataTableWidget> {
  @override
  Widget build(BuildContext context) {
    return DataTable(
      horizontalMargin: 15,
      columnSpacing: 20,
      columns: [
        DataColumn(
            label: Text(getTranslated(context, AppString.pdf_medicine_name)
                .toString())),
        DataColumn(
            label: Text(
                getTranslated(context, AppString.information_medicine_days)
                    .toString())),
        DataColumn(
            label: Text(getTranslated(context, AppString.pdf_medicine_morning)
                .toString())),
        DataColumn(
            label: Text(getTranslated(context, AppString.pdf_medicine_afternoon)
                .toString())),
        DataColumn(
            label: Text(getTranslated(context, AppString.pdf_medicine_night)
                .toString())),
        DataColumn(
            label: Text(getTranslated(context, AppString.pdf_medicine_status)
                .toString())),
      ],
      rows: listOfMedicine
          .map(
            ((element) => DataRow(
                  cells: <DataCell>[
                    DataCell(Text(element["name"]
                        .toString())), //Extracting from Map element the value
                    DataCell(Text(element["day"])),
                    DataCell(element["morning"]
                        ? AppIcon(AppIcons.check, size: 20)
                        : AppIcon(AppIcons.clear, size: 20)),
                    DataCell(element["afternoon"]
                        ? AppIcon(AppIcons.check, size: 20)
                        : AppIcon(AppIcons.clear, size: 20)),
                    DataCell(element["night"]
                        ? AppIcon(AppIcons.check, size: 20)
                        : AppIcon(AppIcons.clear, size: 20)),
                    DataCell(GestureDetector(
                        onTap: () {
                          setState(() {
                            listOfMedicine.remove(element);
                          });
                        },
                        child: AppIcon(AppIcons.delete, size: 20))),
                  ],
                )),
          )
          .toList(),
    );
  }
}

class DateUtil {
  static const DATE_FORMAT = 'dd-MM-yyyy';

  String formattedDate(DateTime dateTime) {
    return DateFormat(DATE_FORMAT).format(dateTime);
  }
}
