import 'dart:async';

// import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:doctro/helpers/appointment_time.dart';
import 'package:doctro/chat/constants/firestore_constants.dart';
import 'package:doctro/chat/pages/chat_page.dart';
import 'package:doctro/chat/providers/auth_provider.dart' as provider;
import 'package:doctro/chat/providers/home_provider.dart';
import 'package:doctro/constant/app_icons.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/today_appointment.dart';
import 'package:doctro/model/payment.dart';
import 'package:doctro/model/review.dart';

import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/screens/auth/SignIn.dart';
import 'package:doctro/screens/home%20page/patient_information.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:doctro/screens/astra/astra_ai_chat_screen.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:doctro/widgets/followup_queue.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/doctor_home.dart';
import 'package:doctro/helpers/appointment_filters.dart';
import 'package:doctro/helpers/doctor_identity.dart';
import 'package:doctro/model/appointment_history.dart'
    show AppointmentHistory, PastAppointment;
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/screens/videoCall/video_Call.dart';

import '../../model/setting.dart';

class LoginHomeScreen extends StatefulWidget {
  final String? chat;

  LoginHomeScreen({
    this.chat,
  });

  @override
  _LoginHomeScreenState createState() => _LoginHomeScreenState();
}

class _LoginHomeScreenState extends State<LoginHomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  var appointment;

  //Set Loader
  Future? todayAppointment;
  Timer? timer;

  //Set Open Drawer
  final GlobalKey<ScaffoldState> _scaffoldKey = new GlobalKey<ScaffoldState>();

  //Set Preferences Data
  String? dName;
  String? dFullImage;
  int? isFilled;
  int? subscription;
  String? phone;

  late HomeProvider homeProvider;
  late provider.AuthProvider authProvider;

  String messageImage = '';
  String messageName = '';
  String messageId = '';
  String token = '';
  String userToken = '';

  //Search Data
  TextEditingController _search = TextEditingController();
  List<Today> _searchResult = [];
  List<Tomorrow> _tomorrowSearchResult = [];
  List<Upcoming> _upcomingSearchResult = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _initializeData();
  }

  void _initializeData() {
    _initializeAuthAndMessage();
  }

  void _initializeAuthAndMessage() {
    Future.delayed(Duration.zero, () async {
      final isLoggedIn =
          SharedPreferenceHelper.getBoolean(Preferences.is_logged_in);

      if (isLoggedIn) {
        settingRequest();
        todayAppointment = todayAppointmentsFunction();
        // Repairs installs that saved the user id as the doctor id.
        refreshDoctorIdFromProfile(() async =>
            RestClient(await RetroApi().dioData(context)).doctorProfile());
      }

      dName = SharedPreferenceHelper.getString(Preferences.name);
      dFullImage = SharedPreferenceHelper.getString(Preferences.image);
      isFilled = SharedPreferenceHelper.getInt(Preferences.is_filled);
      subscription =
          SharedPreferenceHelper.getInt(Preferences.subscription_status);
      phone = SharedPreferenceHelper.getString(Preferences.phone_no);
    });

    Future.delayed(const Duration(seconds: 5), () {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null && currentUser.uid.isNotEmpty) {
        homeProvider.updateDataFirestore(
            FirestoreConstants.pathUserCollection, currentUser.uid, {
          'pushToken':
              SharedPreferenceHelper.getString(Preferences.messageToken)
        });
      }
    });

    FirebaseMessaging.instance
        .getInitialMessage()
        .then((RemoteMessage? message) {
      if (!mounted) return;
      if (message != null) {
        Map<String, dynamic> dataValue = message.data;
        messageImage = dataValue['userImage'].toString();
        messageName = dataValue['userName'].toString();
        messageId = dataValue['userId'].toString();
        userToken = dataValue['userToken'].toString();

        if (widget.chat == "") {
          if (SharedPreferenceHelper.getString(Preferences.email).isNotEmpty) {
            Navigator.of(context).pushReplacement(MaterialPageRoute(
                builder: (context) => ChatPage(
                      peerNickname: messageName,
                      peerAvatar: messageImage,
                      peerId: messageId,
                      token: userToken,
                      isNavigate: '',
                    )));
          } else {
            Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (context) => SignIn()));
          }
        }
      }
    });

    authProvider = Provider.of<provider.AuthProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _search.dispose();
    timer?.cancel();
    super.dispose();
  }

  //Set Double Tap to exit value //
  DateTime? currentBackPressTime;

  //Set Double Tap exit //
  void _handlePopInvoked(bool didPop, dynamic result) {
    if (didPop) return;
    // Back from the Patients tab goes to Today first, like a tab bar.
    if (_tab != 0) {
      setState(() => _tab = 0);
      return;
    }
    DateTime now = DateTime.now();
    if (currentBackPressTime == null ||
        now.difference(currentBackPressTime!) > Duration(seconds: 2)) {
      currentBackPressTime = now;
      OslerToast.info(context,
          getTranslated(context, AppString.tap_again_to_exit_app).toString());
    } else {
      Navigator.of(context).pop();
    }
  }

  // Add List Data //
  List<Today> todayAppointments = [];
  List<Tomorrow> tomorrowAppointments = [];
  List<Upcoming> upcomingAppointments = [];
  double totalEarnings = 0;
  int reviewCount = 0;
  int patientCount = 0;

  Future<void> _refreshHome() async {
    setState(() => _noticedRefresh++);
    await todayAppointmentsFunction();
  }

  // Today | Patients
  int _tab = 0;
  bool _loading = true;

  // Visits the history marks cancelled (the today/upcoming list still has
  // them) and past visits, for the Patients tab.
  Set<int> _cancelledIds = {};
  List<HomeVisit> _pastVisits = [];

  // Bumped on pull-to-refresh so "Swastu noticed" loads again.
  int _noticedRefresh = 0;

  // Set MediaQuery Size //
  late double width;
  late double height;

  HomeVisit _visit(dynamic a) => HomeVisit(
        id: a.id,
        userId: a.userId,
        name: (a.patientName ?? '').toString().trim().isEmpty
            ? 'Patient'
            : a.patientName,
        photo: a.user?.fullImage,
        date: a.date,
        time: a.time,
        status: a.appointmentStatus,
        type: a.appointmentType,
        age: a.age,
      );

  void _openVisit(int? id) {
    if (id == null) return;
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => patientDetailsScreen(id: id)));
  }

  void _contact(FollowupPatient p) {
    showModalBottomSheet(
      context: context,
      builder: (sheet) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const ClayIcon('call', size: 28),
            title: Text(CopilotStrings.fill(
                ScreenStrings.of(context)(ScreenStrings.callName),
                {'name': p.name})),
            onTap: () {
              Navigator.pop(sheet);
              launchUrl(Uri.parse("tel:${p.phone}"));
            },
          ),
          ListTile(
            leading: const Icon(Icons.sms_rounded),
            title: Text(CopilotStrings.fill(
                ScreenStrings.of(context)(ScreenStrings.messageName),
                {'name': p.name})),
            onTap: () {
              Navigator.pop(sheet);
              launchUrl(Uri.parse("sms:${p.phone}"));
            },
          ),
        ]),
      ),
    );
  }

  void _openFollowups() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Clay.base,
          appBar: AppBar(
            backgroundColor: Clay.base,
            title: Text(
                tr(context, AppString.home_swastu_noticed, 'Swastu noticed')),
          ),
          body: ClayBackground(
            child: ListView(padding: const EdgeInsets.all(16), children: [
              FollowupQueueCard(
                onOpen: (p) => _openVisit(p.appointmentId),
                onContact: _contact,
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    final now = DateTime.now();
    final today = todayAppointments.map(_visit).toList();
    final comingUp = [
      ...tomorrowAppointments.map(_visit),
      ...upcomingAppointments.map(_visit),
    ];
    final patients =
        patientsFromVisits([...today, ...comingUp, ..._pastVisits], now);
    final symbol =
        SharedPreferenceHelper.getString(Preferences.currency_symbol);
    final currency = (symbol.isEmpty || symbol == 'N_A') ? '₹' : symbol;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handlePopInvoked,
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: Clay.base,
        drawer: const ModernDrawer(),
        body: DoctorHomeView(
          tab: _tab,
          onTab: (i) => setState(() => _tab = i),
          doctorName: dName,
          doctorPhoto: dFullImage,
          now: now,
          loading: _loading,
          today: today,
          comingUp: comingUp,
          patients: patients,
          earnings: "$currency${totalEarnings.toInt()}",
          patientCount: patientCount,
          reviewCount: reviewCount,
          swastuNoticed: SwastuNoticedCard(
            key: ValueKey('noticed-$_noticedRefresh'),
            onOpen: (p) => _openVisit(p.appointmentId),
            onSeeAll: (_) => _openFollowups(),
          ),
          onRefresh: _refreshHome,
          onMenu: () => _scaffoldKey.currentState?.openDrawer(),
          onProfile: () => Navigator.pushNamed(context, "profile"),
          onOpenVisit: (v) => _openVisit(v.id),
          onJoinCall: (v) => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (context) =>
                    VideoCall(id: v.userId, callEnd: false, flag: "OutGoing")),
          ),
          onOpenPatient: (p) => _openVisit(p.appointmentId),
          onSeeAllVisits: () =>
              Navigator.pushNamed(context, 'AppointmentHistoryScreen'),
          loadProgramme: (ref) => CopilotService().programme(ref),
          quickActions: [
            HomeQuickAction(
                getTranslated(context, AppString.drawer_schedule_timing) ??
                    'Schedule',
                AppIcons.clock,
                () => Navigator.pushNamed(context, 'Schedule Timings')),
            HomeQuickAction(
                getTranslated(
                        context, AppString.profile_personal_information) ??
                    'Profile',
                AppIcons.profile,
                () => Navigator.pushNamed(context, 'profile')),
            HomeQuickAction(
                getTranslated(context, AppString.drawer_setting) ?? 'Settings',
                AppIcons.settings,
                () => Navigator.pushNamed(context, 'Settings')),
          ],
        ),
        floatingActionButton: ScaleTransition(
          scale: _pulseAnimation,
          child: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const AstraAIChatScreen()),
              );
            },
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            label: const Text("Astra AI",
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.white)),
            icon: Icon(AppIcons.analytics, color: Colors.white),
            backgroundColor: AyurezeTheme.clayGreen,
          ),
        ),
      ),
    );
  }

  Future<BaseModel<TodayAppointment>> todayAppointmentsFunction() async {
    TodayAppointment response;

    try {
      final client = RestClient(await RetroApi().dioData(context));

      final futures = await Future.wait<Object?>([
        client.todayAppointments(),
        client
            .paymentRequest()
            .catchError((_) => Payment(success: false, paymentData: [])),
        client
            .reviewRequest()
            .catchError((_) => Review(success: false, data: [])),
        // Carries each visit's status (the list above doesn't), so cancelled
        // visits can be dropped; and the past visits for the Patients tab.
        client
            .appointmentHistoryScreenRequest()
            .then<AppointmentHistory?>((h) => h)
            .catchError((_) => null),
      ]);

      response = futures[0] as TodayAppointment;
      final payments = futures[1] as Payment;
      final reviews = futures[2] as Review;
      final history = futures[3] as AppointmentHistory?;

      double earnings = 0;
      if (payments.paymentData != null) {
        for (var p in payments.paymentData!) {
          earnings += double.tryParse(p.amount.toString()) ?? 0;
        }
      }

      if (!mounted) return BaseModel()..data = response;
      setState(() {
        totalEarnings = earnings;
        if (reviews.data != null) {
          reviewCount = reviews.data!.length;
        }
        _cancelledIds = cancelledAppointmentIds(history);
        _pastVisits = [
          for (final a
              in history?.data?.pastAppointment ?? const <PastAppointment>[])
            if (!isCancelledStatus(a.appointmentStatus))
              HomeVisit(
                id: a.id,
                userId: a.userId,
                name: (a.patientName ?? '').trim().isEmpty
                    ? 'Patient'
                    : a.patientName!,
                photo: a.user?.fullImage,
                date: a.date,
                time: a.time,
                status: a.appointmentStatus,
              ),
        ];

        // The server still lists cancelled visits here: drop them.
        final todayList = withoutCancelled(response.data?.today ?? <Today>[],
            status: (a) => a.appointmentStatus,
            id: (a) => a.id,
            cancelledIds: _cancelledIds);
        final tomorrowList = withoutCancelled(
            response.data?.tomorrow ?? <Tomorrow>[],
            status: (a) => a.appointmentStatus,
            id: (a) => a.id,
            cancelledIds: _cancelledIds);
        final upcomingList = withoutCancelled(
            response.data?.upcoming ?? <Upcoming>[],
            status: (a) => a.appointmentStatus,
            id: (a) => a.id,
            cancelledIds: _cancelledIds);

        // Sort by full date + time: upcoming spans several days.
        todayList.sort((a, b) => appointmentDateTime(a.date, a.time)
            .compareTo(appointmentDateTime(b.date, b.time)));
        tomorrowList.sort((a, b) => appointmentDateTime(a.date, a.time)
            .compareTo(appointmentDateTime(b.date, b.time)));
        upcomingList.sort((a, b) => appointmentDateTime(a.date, a.time)
            .compareTo(appointmentDateTime(b.date, b.time)));
        todayAppointments
          ..clear()
          ..addAll(todayList);
        tomorrowAppointments
          ..clear()
          ..addAll(tomorrowList);
        upcomingAppointments
          ..clear()
          ..addAll(upcomingList);

        // Active patients: unique patients across all categories.
        final uniquePatients = <String>{
          for (final a in todayAppointments)
            a.userId?.toString() ?? a.patientName ?? '',
          for (final a in tomorrowAppointments)
            a.userId?.toString() ?? a.patientName ?? '',
          for (final a in upcomingAppointments)
            a.userId?.toString() ?? a.patientName ?? '',
        }..remove('');
        patientCount = uniquePatients.length;
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() => _loading = false);
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Widget dialog() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: width * 0.1),
      decoration: BoxDecoration(
        color: AyurezeTheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 1.4),
      ),
      width: width * 0.8,
      child: Container(
        height: 280,
        child: Align(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ClayIcon('coins', size: 64),
              SizedBox(
                height: 10,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  getTranslated(context, AppString.home_subscription_deActive)
                      .toString(),
                  style: TextStyle(
                      fontFamily: AyurezeTheme.fontSerif,
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: AyurezeTheme.textPrimary,
                      decoration: TextDecoration.none),
                  textAlign: TextAlign.center,
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pushReplacementNamed(context, "subscription");
                },
                child: Container(
                  margin: EdgeInsets.only(top: height * 0.02),
                  child: Text(
                    getTranslated(context, AppString.home_please_active_plan)
                        .toString(),
                    style: TextStyle(
                        fontSize: 14,
                        color: AyurezeTheme.textSecondary,
                        decoration: TextDecoration.none),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () {
                  Navigator.pushReplacementNamed(context, "subscription");
                },
                child: Container(
                  margin: EdgeInsets.only(top: height * 0.02),
                  child: Text(
                    getTranslated(context, AppString.home_please_active_plan)
                        .toString(),
                    style: TextStyle(
                        fontSize: 14,
                        color: AyurezeTheme.textSecondary,
                        decoration: TextDecoration.none),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              SizedBox(
                height: 10,
              ),
              Container(
                margin: EdgeInsets.only(left: 12, right: 12),
                child: OslerButton(
                    text: getTranslated(
                            context, AppString.home_activate_subscription)
                        .toString(),
                    onPressed: () => Navigator.pushReplacementNamed(
                        context, "subscription")),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Future<void> getOneSingleToken() async {
  //   try {
  //     OneSignal.Notifications.addClickListener((event) async {
  //       if (event.result.actionId == "") {
  //       } else if (event.result.actionId == "decline") {
  //         setState(() {
  //           Navigator.push(
  //             context,
  //             MaterialPageRoute(
  //               builder: (context) => VideoCall(
  //                 callEnd: true,
  //                 id: event.notification.additionalData!["id"],
  //               ),
  //             ),
  //           );
  //         });
  //
  //         setState(() {});
  //       } else if (event.result.actionId == "accept") {
  //         Navigator.push(
  //           context,
  //           MaterialPageRoute(
  //             builder: (context) => VideoCall(
  //               callEnd: false,
  //               id: event.notification.additionalData!["id"],
  //             ),
  //           ),
  //         );
  //       } else {
  //         Navigator.pushReplacement(
  //           context,
  //           MaterialPageRoute(
  //               builder: (context) =>
  //                   PhoneScreen(event.notification.additionalData)),
  //         );
  //       }
  //     });
  //   } catch (error) {
  //     // print(error);
  //   }
  // }

  onSearchTextChanged(String text) async {
    _searchResult.clear();
    _tomorrowSearchResult.clear();
    _upcomingSearchResult.clear();
    if (text.isEmpty) {
      setState(() {});
      return;
    }

    todayAppointments.forEach((appointmentData) {
      if ((appointmentData.patientName ?? "")
          .toLowerCase()
          .contains(text.toLowerCase())) {
        _searchResult.add(appointmentData);
      }
    });

    tomorrowAppointments.forEach((tomorrowData) {
      if ((tomorrowData.patientName ?? "")
          .toLowerCase()
          .contains(text.toLowerCase())) {
        _tomorrowSearchResult.add(tomorrowData);
      }
    });
    upcomingAppointments.forEach((upcomingData) {
      if ((upcomingData.patientName ?? "")
          .toLowerCase()
          .contains(text.toLowerCase())) {
        _upcomingSearchResult.add(upcomingData);
      }
    });

    setState(() {});
  }

  Future<BaseModel<Setting>> settingRequest() async {
    Setting response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).settingRequest();
      if (!mounted) return BaseModel()..data = response;
      setState(() {
        if (response.data?.agoraAppId != null) {
          SharedPreferenceHelper.setString(
              Preferences.agoraAppId, response.data!.agoraAppId!);
        }
        if (SharedPreferenceHelper.getBoolean(Preferences.is_logged_in) ==
            true) {
          if (response.data!.stripeSecretKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.stripeSecretKey, response.data!.stripeSecretKey!);
          }

          if (response.data!.stripePublicKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.stripPublicKey, response.data!.stripePublicKey!);
          }

          if (response.data!.flutterwaveEncryptionKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.flutterWave_encryption_key,
                response.data!.flutterwaveEncryptionKey!);
          }

          if (response.data!.flutterwaveKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.flutterWave_key, response.data!.flutterwaveKey!);
          }

          if (response.data!.paystackPublicKey != null) {
            SharedPreferenceHelper.setString(Preferences.payStack_public_key,
                response.data!.paystackPublicKey!);
          }

          if (response.data!.razorKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.razor_key, response.data!.razorKey!);
          }

          if (response.data!.paypalProducationKey != null) {
            SharedPreferenceHelper.setString(Preferences.payPal_production_key,
                response.data!.paypalProducationKey!);
          }

          if (response.data!.paypalSandboxKey != null) {
            SharedPreferenceHelper.setString(Preferences.payPal_sandbox_key,
                response.data!.paypalSandboxKey!);
          }

          if (response.data!.paypalClientId != null) {
            SharedPreferenceHelper.setString(
                Preferences.paypal_client_key, response.data!.paypalClientId!);
          }

          if (response.data!.paypalSecretKey != null) {
            SharedPreferenceHelper.setString(
                Preferences.paypal_secret_key, response.data!.paypalSecretKey!);
          }

          if (response.data!.currencySymbol != null) {
            SharedPreferenceHelper.setString(
                Preferences.currency_symbol, response.data!.currencySymbol!);
          }

          if (response.data!.currencyCode != null) {
            SharedPreferenceHelper.setString(
                Preferences.currency_code, response.data!.currencyCode!);
          }

          if (response.data!.doctorAppId != null) {
            setState(() {
              SharedPreferenceHelper.setString(
                  Preferences.doctorAppId, response.data!.doctorAppId!);
            });
          }
        }
      });
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}
