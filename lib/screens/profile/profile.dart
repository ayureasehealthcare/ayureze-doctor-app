import 'package:doctro/helpers/home_route.dart';
import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'dart:convert';
import 'dart:core';
import 'dart:io';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/Treatment.dart';
import 'package:doctro/model/UpdateProfile.dart';
import 'package:doctro/model/categories.dart';
import 'package:doctro/model/doctor_profile.dart';
import 'package:doctro/model/expertise.dart';
import 'package:doctro/model/hospital.dart';
import 'package:doctro/model/update_profile_image.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_card.dart';
import 'package:doctro/widgets/osler_input.dart';
import 'package:doctro/widgets/osler_dropdown.dart';
import 'package:doctro/widgets/osler_checkbox.dart';
import 'package:doctro/widgets/osler_modal.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:doctro/helpers/doctor_education.dart';
import 'package:doctro/helpers/doctor_certificate.dart';
import 'package:doctro/helpers/profile_rows.dart';
import 'package:doctro/screens/profile/focus_languages_screen.dart';
import 'package:doctro/services/routing_profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  _ProfileScreen createState() => _ProfileScreen();
}

//profile image
String? name = "";
String? msg = "";

//Choose Images
String? image;

class _ProfileScreen extends State<ProfileScreen> {
  Future? doctorLoader;

  //Add List Data
  // Server values as loaded and the editor columns built from them, so an
  // unchanged field is saved back exactly as it came.
  String? _loadedEducationRaw;
  List<String>? _loadedEducationColumns;
  String? _loadedCertificateRaw;
  List<String>? _loadedCertificateColumns;

  bool oldPassword = false;

  //alertdialog
  TextEditingController _degree = TextEditingController();
  TextEditingController _college = TextEditingController();
  TextEditingController _completeYear = TextEditingController();
  TextEditingController _certificate = TextEditingController();
  TextEditingController _year = TextEditingController();

  String callDegree = '';
  String callCollege = '';
  String callYear = '';
  String callCertificate = '';
  String callCertificateYear = '';
  String valueDegree = '';
  String valueCollege = '';
  String valueYear = '';
  String certificate = '';
  String certificateYear = '';

  //Select Dob
  DateTime? _selectedDate;
  String newDateApiPass = "";
  String? showFormat = '';
  var temp;
  List<String> selectedHospitals = [];

  //Set Stepper
  int _currentStep = 0;
  StepperType stepperType = StepperType.horizontal;

  //Doctor Profile Controller
  TextEditingController _pDegree = TextEditingController();
  TextEditingController _pExperience = TextEditingController();
  TextEditingController _pStartTime = TextEditingController();
  TextEditingController _pEndTime = TextEditingController();
  TextEditingController _pTimeSlot = TextEditingController();
  TextEditingController _vAppointmentFees = TextEditingController();
  TextEditingController _aAppointmentFees = TextEditingController();
  TextEditingController _pName = TextEditingController();
  TextEditingController _pDob = TextEditingController();
  TextEditingController _pDesc = TextEditingController();
  TextEditingController _pCollege = TextEditingController();
  TextEditingController _pCollegeYear = TextEditingController();
  TextEditingController _pCertificate = TextEditingController();
  TextEditingController _pCertificateYear = TextEditingController();

  //Set Open Drawer
  final GlobalKey<FormState> _formkey = GlobalKey<FormState>();
  final GlobalKey<FormState> _step1 = GlobalKey<FormState>();
  final GlobalKey<FormState> _step2 = GlobalKey<FormState>();

  //Set List Data Hospital
  List<HospitalName> hospitalReq = [];

  //Set List Data Treatment
  List<TreatmentData> treatmentReq = [];
  TreatmentData? _valueTreatment;

  //Set List Data Category
  List<CategoriesData> categoryReq = [];
  CategoriesData? _valueCategories;

  //Set List Data Expertise
  List<Expert> expertReq = [];
  Expert? _valueExpertise;

  //update user image
  File? proImage;
  final picker = ImagePicker();

  //Set DropDown Popular Field
  List<String> popular = [];
  String? _selectedPopular;

  //Set DropDown For Male/Female
  List<String> gender = [];
  String? _genderSelect;

  int? isFilled;

  //Set MediaQuery Height / Width
  double? width;
  late double height;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    gender = [
      "male",
      "female",
    ];

    popular = [
      getTranslated(context, AppString.popular_yes).toString(),
      getTranslated(context, AppString.popular_no).toString(),
    ];
  }

  /// The saved profile (and the clinic list it selects from) is loaded: the
  /// form is shown, and can be saved, only then, so a save can't overwrite
  /// the profile with empty fields.
  bool _profileLoaded = false;
  bool _profileFailed = false;

  void _retryProfile() {
    setState(() {
      _profileFailed = false;
      _profileLoaded = false;
    });
    hospital();
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration.zero, () {
      doctorLoader = treatment();
      hospital();
      name = SharedPreferenceHelper.getString(Preferences.name);
      isFilled = SharedPreferenceHelper.getInt(Preferences.is_filled);
      image = SharedPreferenceHelper.getString(Preferences.image);
    });
  }

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;
    final textScale = MediaQuery.textScalerOf(context).scale(10) / 10;
    // The step titles sit side by side only when they fit: on a narrow
    // phone or with large text the steps stack (vertical stepper).
    final stepType =
        width! / textScale < 420 ? StepperType.vertical : stepperType;

    return Scaffold(
      appBar: PreferredSize(
        // The header's text grows with the phone's text size.
        preferredSize: Size(width! * 0.3, 220 + (textScale - 1) * 110),
        child: SafeArea(
          top: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              decoration: AyurezeTheme.heroDecoration(),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // 48 dp to tap; the arrow stays where it was.
                      IconButton(
                        tooltip:
                            MaterialLocalizations.of(context).backButtonTooltip,
                        padding: EdgeInsets.zero,
                        alignment: Alignment.centerLeft,
                        constraints:
                            const BoxConstraints(minWidth: 48, minHeight: 48),
                        icon: AppIcon(
                          AppIcons.back,
                          size: 20,
                          color: Colors.white,
                        ),
                        onPressed: () {
                          if (_currentStep == 0) Navigator.pop(context);
                          if (_currentStep == 1) cancel();
                          if (_currentStep == 2) cancel();
                        },
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x29000000),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          "Profile workspace",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      // The whole photo changes it (the + alone is 28 dp).
                      GestureDetector(
                        onTap: () => chooseProfileImage(),
                        child: SizedBox(
                          height: 90,
                          width: 90,
                          child: Stack(
                            children: [
                              proImage != null
                                  ? Container(
                                      width: 82,
                                      height: 82,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppLook.rim(1.0),
                                          width: 2,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(50),
                                        child: Image.file(
                                          proImage!,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    )
                                  : PersonAvatar(
                                      name: name,
                                      imageUrl:
                                          SharedPreferenceHelper.getString(
                                              Preferences.image),
                                      size: 82),
                              Positioned(
                                top: 56,
                                left: 58,
                                // The photo around it is the tap target.
                                child: ExcludeSemantics(
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Clay.orange,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: AppLook.rim(1.0), width: 2),
                                    ),
                                    child: const AppIcon(
                                      AppIcons.add,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Doctor profile",
                              style: TextStyle(
                                fontFamily: AyurezeTheme.fontSerif,
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w500,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "$name",
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.white.withOpacity(0.88),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: FutureBuilder(
          future: doctorLoader,
          builder: (context, snapshot) {
            if (_profileFailed) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: ClayEmptyState(
                    key: const ValueKey('profile-load-failed'),
                    icon: 'doctor',
                    message: tr(context, 'load_failed',
                        "Couldn't load. Check your internet and try again."),
                    actionLabel: tr(context, 'load_retry', 'Try again'),
                    onAction: _retryProfile,
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.done &&
                _profileLoaded) {
              return Theme(
                data: Theme.of(context).copyWith(
                  // The step header sits on the page mesh, not a white band.
                  canvasColor: Colors.transparent,
                  colorScheme: Theme.of(context).colorScheme.copyWith(
                        primary: AyurezeTheme.forestDeep,
                        secondary: AyurezeTheme.healingGreen50,
                      ),
                ),
                child: Container(
                  width: width,
                  margin:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Column(
                    children: [
                      Expanded(
                        child: Stepper(
                          elevation: 0,
                          // Step circles: the default grey for steps not
                          // reached put the white number at about 3:1, and
                          // dark mode drew a black number on the active
                          // circle. Same states, AA colours.
                          connectorColor: WidgetStateProperty.resolveWith(
                              (states) => states
                                      .contains(WidgetState.selected)
                                  ? AyurezeTheme.forestDeepFill
                                  : const Color(0xFF5F6B63)),
                          stepIconBuilder: (index, state) => switch (state) {
                            StepState.complete => const Icon(Icons.check,
                                color: Colors.white, size: 18),
                            StepState.editing => const Icon(Icons.edit,
                                color: Colors.white, size: 18),
                            StepState.error => const Text('!',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.white)),
                            _ => Text('${index + 1}',
                                style: const TextStyle(
                                    fontSize: 12, color: Colors.white)),
                          },
                          type: stepType,
                          physics: ScrollPhysics(),
                          onStepCancel: null,
                          currentStep: _currentStep,
                          onStepTapped: (step) => tapped(step),
                          onStepContinue: continued,
                          steps: <Step>[
                            // Step 1 //
                            Step(
                              title: new Text(
                                getTranslated(context,
                                        AppString.profile_personal_information)
                                    .toString(),
                                // Step titles in the secondary text colour: the stepper's own
                                // grey for steps not reached was 3.5:1.
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AyurezeTheme.textSecondary),
                              ),
                              content: GestureDetector(
                                onTap: () {
                                  FocusScope.of(context)
                                      .requestFocus(new FocusNode());
                                },
                                child: Form(
                                  key: _step1,
                                  child: SingleChildScrollView(
                                    child: Container(
                                      child: Column(
                                        children: [
                                          Container(
                                            alignment: Alignment.topLeft,
                                            margin: EdgeInsets.only(
                                                top: width! * 0.01),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_doctor_name)
                                                      .toString(),
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      color: hintColor),
                                                ),
                                                TextFormField(
                                                  controller: _pName,
                                                  enableInteractiveSelection:
                                                      false,
                                                  keyboardType:
                                                      TextInputType.name,
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter
                                                        .allow(RegExp(
                                                            "[a-zA-Z ]")),
                                                  ],
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                  decoration: InputDecoration(
                                                    hintText: getTranslated(
                                                            context,
                                                            AppString
                                                                .profile_enter_name_hint)
                                                        .toString(),
                                                    hintStyle: TextStyle(
                                                        fontSize:
                                                            width! * 0.035,
                                                        color:
                                                            passwordVisibility),
                                                  ),
                                                  validator: (String? value) {
                                                    if (value!.isEmpty) {
                                                      return getTranslated(
                                                              context,
                                                              AppString
                                                                  .please_enter_profile_valid_name)
                                                          .toString();
                                                    } else if (value
                                                            .trim()
                                                            .length <
                                                        1) {
                                                      return getTranslated(
                                                              context,
                                                              AppString
                                                                  .please_enter_valid_name)
                                                          .toString();
                                                    }
                                                    return null;
                                                  },
                                                  onSaved: (String? name) {},
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            alignment: Alignment.topLeft,
                                            margin: EdgeInsets.only(
                                                top: width! * 0.01),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_date_of_birth)
                                                      .toString(),
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      color: hintColor),
                                                ),
                                                TextFormField(
                                                  textCapitalization:
                                                      TextCapitalization.words,
                                                  enableInteractiveSelection:
                                                      false,
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    color: hintColor,
                                                  ),
                                                  controller: _pDob,
                                                  readOnly: true,
                                                  decoration: InputDecoration(
                                                    hintText: getTranslated(
                                                            context,
                                                            AppString
                                                                .profile_date_of_birth_hint)
                                                        .toString(),
                                                    hintStyle: TextStyle(
                                                      fontSize: 16,
                                                      color: hintColor,
                                                    ),
                                                  ),
                                                  validator: (String? value) {
                                                    if (value!.isEmpty) {
                                                      return getTranslated(
                                                              context,
                                                              AppString
                                                                  .please_enter_birth_date)
                                                          .toString();
                                                    }
                                                    return null;
                                                  },
                                                  onTap: () {
                                                    _selectDate(context);
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                          SizedBox(height: 10),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .select_hospital)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    color: AyurezeTheme
                                                        .textSecondary),
                                              ),
                                              ListView.builder(
                                                shrinkWrap: true,
                                                physics:
                                                    NeverScrollableScrollPhysics(),
                                                itemCount: hospitalReq.length,
                                                itemBuilder: (context, index) {
                                                  return OslerCheckbox(
                                                    label: hospitalReq[index]
                                                        .name!,
                                                    value: hospitalReq[index]
                                                        .isSelected,
                                                    onChanged: (val) {
                                                      setState(
                                                        () {
                                                          hospitalReq[index]
                                                              .isSelected = val;
                                                        },
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            ],
                                          ),
                                          Divider(
                                            height: 4,
                                          ),
                                          Container(
                                            alignment: Alignment.topLeft,
                                            margin: EdgeInsets.only(
                                                top: width! * 0.02),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_gender)
                                                      .toString(),
                                                  style: TextStyle(
                                                      fontSize: 15,
                                                      color: AyurezeTheme
                                                          .textSecondary),
                                                ),
                                                StatefulBuilder(
                                                  builder: (context, myState) {
                                                    return OslerDropdown(
                                                      label: '',
                                                      hint: getTranslated(
                                                              context,
                                                              AppString
                                                                  .profile_gender_hint)
                                                          .toString(),
                                                      value: _genderSelect,
                                                      items: gender,
                                                      itemLabel: (v) =>
                                                          genderLabel(
                                                              context, v),
                                                      onChanged: (value) {
                                                        myState(() {
                                                          _genderSelect = value;
                                                        });
                                                      },
                                                      validator: (value) {
                                                        if (_genderSelect ==
                                                            null) {
                                                          return getTranslated(
                                                                  context,
                                                                  AppString
                                                                      .please_enter_profile_valid_name)
                                                              .toString();
                                                        }
                                                        return null;
                                                      },
                                                    );
                                                  },
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            alignment: Alignment.topLeft,
                                            margin: EdgeInsets.only(
                                                top: width! * 0.02),
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.start,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                // Phase C2: focus areas and consult languages
                                                // for Swastu's doctor suggestion (flag).
                                                if (RoutingProfileService
                                                    .enabled)
                                                  ListTile(
                                                    key: const ValueKey(
                                                        'profile-focus-languages'),
                                                    contentPadding:
                                                        EdgeInsets.zero,
                                                    title: Text(
                                                        DeskStrings.of(context)(
                                                            DeskStrings
                                                                .flTitle)),
                                                    subtitle: Text(
                                                        DeskStrings.of(context)(
                                                            DeskStrings
                                                                .flRowSubtitle)),
                                                    trailing: const AppIcon(
                                                        AppIcons.chevronRight),
                                                    onTap: () => Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                            builder: (_) =>
                                                                const FocusLanguagesScreen())),
                                                  ),
                                                Text(
                                                  getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_description)
                                                      .toString(),
                                                  style: TextStyle(
                                                      fontSize: 16,
                                                      color: hintColor),
                                                ),
                                                // A few lines, any language, digits and
                                                // punctuation ("15 years' experience");
                                                // only markup characters are kept out.
                                                TextFormField(
                                                  key: const ValueKey(
                                                      'profile-description'),
                                                  controller: _pDesc,
                                                  minLines: 3,
                                                  maxLines: 6,
                                                  maxLength: 1000,
                                                  keyboardType:
                                                      TextInputType.multiline,
                                                  inputFormatters: [
                                                    FilteringTextInputFormatter
                                                        .deny(RegExp(
                                                            r'[<>{}\\]')),
                                                  ],
                                                  style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                  decoration: InputDecoration(
                                                    hintText: getTranslated(
                                                            context,
                                                            AppString
                                                                .profile_description_hint)
                                                        .toString(),
                                                    hintStyle: TextStyle(
                                                        fontSize:
                                                            width! * 0.035,
                                                        color:
                                                            passwordVisibility),
                                                  ),
                                                  validator: (String? value) {
                                                    if (value!.isEmpty) {
                                                      return getTranslated(
                                                              context,
                                                              AppString
                                                                  .please_enter_description)
                                                          .toString();
                                                    } else if (value
                                                            .trim()
                                                            .length <
                                                        1) {
                                                      return getTranslated(
                                                              context,
                                                              AppString
                                                                  .please_enter_valid_description)
                                                          .toString();
                                                    }
                                                    return null;
                                                  },
                                                  onSaved: (String? name) {},
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              isActive: _currentStep >= 0,
                              state: _currentStep >= 0
                                  ? StepState.complete
                                  : StepState.disabled,
                            ),
                            // Step 2 //
                            Step(
                              title: new Text(
                                getTranslated(context,
                                        AppString.profile_education_information)
                                    .toString(),
                                // Step titles in the secondary text colour: the stepper's own
                                // grey for steps not reached was 3.5:1.
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AyurezeTheme.textSecondary),
                                textAlign: TextAlign.start,
                              ),
                              content: Form(
                                key: _step2,
                                child: SingleChildScrollView(
                                  child: Container(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.01),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_degree)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                controller: _pDegree,
                                                keyboardType:
                                                    TextInputType.text,
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_degree_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_degree)
                                                        .toString();
                                                  } else if (value
                                                          .trim()
                                                          .length <
                                                      1) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_valid_degree)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.01),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_college)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                controller: _pCollege,
                                                keyboardType:
                                                    TextInputType.text,
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_college_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_college)
                                                        .toString();
                                                  } else if (value
                                                          .trim()
                                                          .length <
                                                      1) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_valid_college)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.01),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_year_of_completion)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                controller: _pCollegeYear,
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                                inputFormatters: [
                                                  new FilteringTextInputFormatter
                                                      .allow(RegExp("[0-9]"))
                                                ],
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_year_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_year_of_completion)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () {
                                            showPolishedDialog(
                                                context: context,
                                                builder: (context) {
                                                  return AlertDialog(
                                                    insetPadding:
                                                        EdgeInsets.all(10),
                                                    title: Text(getTranslated(
                                                            context,
                                                            AppString
                                                                .profile_education_certificate)
                                                        .toString()),
                                                    content: Container(
                                                      height: height * 0.3,
                                                      width: width! * 1.0,
                                                      child: Column(
                                                        children: [
                                                          TextField(
                                                            onChanged: (value) {
                                                              setState(() {
                                                                valueDegree =
                                                                    value;
                                                              });
                                                            },
                                                            controller: _degree,
                                                            decoration: InputDecoration(
                                                                hintText: getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .profile_dialog_degree_hint)
                                                                    .toString()),
                                                          ),
                                                          TextField(
                                                            onChanged: (value) {
                                                              setState(() {
                                                                valueCollege =
                                                                    value;
                                                              });
                                                            },
                                                            controller:
                                                                _college,
                                                            decoration: InputDecoration(
                                                                hintText: getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .profile_dialog_education)
                                                                    .toString()),
                                                          ),
                                                          TextField(
                                                            onChanged: (value) {
                                                              setState(() {
                                                                valueYear =
                                                                    value;
                                                              });
                                                            },
                                                            controller:
                                                                _completeYear,
                                                            keyboardType:
                                                                TextInputType
                                                                    .numberWithOptions(
                                                                        decimal:
                                                                            true),
                                                            inputFormatters: [
                                                              new FilteringTextInputFormatter
                                                                  .allow(RegExp(
                                                                      "[0-9]"))
                                                            ],
                                                            decoration: InputDecoration(
                                                                hintText: getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .profile_dialog_year_of_completion)
                                                                    .toString()),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    actions: <Widget>[
                                                      OutlinedButton(
                                                        child: Text(getTranslated(
                                                                context,
                                                                AppString
                                                                    .profile_dialog_ok_button)
                                                            .toString()),
                                                        onPressed: () {
                                                          setState(() {
                                                            if (_degree.text
                                                                    .isNotEmpty &&
                                                                _college.text
                                                                    .isNotEmpty &&
                                                                _completeYear
                                                                    .text
                                                                    .isNotEmpty) {
                                                              String addDegree =
                                                                  "";
                                                              String
                                                                  addCollege =
                                                                  "";
                                                              String addYear =
                                                                  "";
                                                              callDegree =
                                                                  valueDegree;
                                                              callCollege =
                                                                  valueCollege;
                                                              callYear =
                                                                  valueYear;
                                                              addDegree =
                                                                  _pDegree.text +
                                                                      "," +
                                                                      _degree
                                                                          .text;
                                                              addCollege =
                                                                  _pCollege
                                                                          .text +
                                                                      "," +
                                                                      _college
                                                                          .text;
                                                              addYear =
                                                                  _pCollegeYear
                                                                          .text +
                                                                      "," +
                                                                      _completeYear
                                                                          .text;

                                                              _pDegree.text =
                                                                  addDegree;
                                                              _pCollege.text =
                                                                  addCollege;
                                                              _pCollegeYear
                                                                      .text =
                                                                  addYear;
                                                              _degree.clear();
                                                              _college.clear();
                                                              _completeYear
                                                                  .clear();
                                                              Navigator.pop(
                                                                  context);
                                                            } else {
                                                              Fluttertoast
                                                                  .showToast(
                                                                msg: getTranslated(
                                                                        context,
                                                                        AppString
                                                                            .please_fill_data)
                                                                    .toString(),
                                                                toastLength: Toast
                                                                    .LENGTH_SHORT,
                                                                gravity:
                                                                    ToastGravity
                                                                        .BOTTOM,
                                                              );
                                                            }
                                                          });
                                                        },
                                                      ),
                                                    ],
                                                  );
                                                });
                                          },
                                          child: Container(
                                            margin: EdgeInsets.only(
                                                top: height * 0.01),
                                            // At least the old size; grows
                                            // with large text.
                                            constraints: BoxConstraints(
                                                minHeight: width! * 0.10),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Card(
                                                  color: divider,
                                                  shape: CircleBorder(
                                                      side: BorderSide(
                                                          color: loginButton
                                                              .withValues(
                                                                  alpha: IconCircle
                                                                      .ringAlpha))),
                                                  child: AppIcon(
                                                      AppIcons.addCircle,
                                                      size: width! * 0.06,
                                                      color: loginButton),
                                                ),
                                                Flexible(
                                                  child: Text(getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_add_more_button)
                                                      .toString()),
                                                )
                                              ],
                                            ),
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.03),
                                          child: Column(
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_dialog_certificate)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              )
                                            ],
                                          ),
                                        ),
                                        TextFormField(
                                          controller: _pCertificate,
                                          keyboardType: TextInputType.text,
                                          style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                          decoration: InputDecoration(
                                            hintText: getTranslated(
                                                    context,
                                                    AppString
                                                        .profile_dialog_certificate_hint)
                                                .toString(),
                                            hintStyle: TextStyle(
                                                fontSize: 14,
                                                color: passwordVisibility),
                                          ),
                                          validator: (String? value) {
                                            if (value!.isEmpty) {
                                              return getTranslated(
                                                      context,
                                                      AppString
                                                          .dialog_please_enter_certificate)
                                                  .toString();
                                            } else if (value.trim().length <
                                                1) {
                                              return getTranslated(
                                                      context,
                                                      AppString
                                                          .dialog_please_enter_valid_certificate)
                                                  .toString();
                                            }
                                            return null;
                                          },
                                          onSaved: (String? name) {},
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_dialog_certificate_year)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              )
                                            ],
                                          ),
                                        ),
                                        TextFormField(
                                          controller: _pCertificateYear,
                                          keyboardType:
                                              TextInputType.numberWithOptions(
                                                  decimal: true),
                                          inputFormatters: [
                                            new FilteringTextInputFormatter
                                                .allow(RegExp("[0-9]"))
                                          ],
                                          style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                          decoration: InputDecoration(
                                            hintText: getTranslated(
                                                    context,
                                                    AppString
                                                        .profile_dialog_certificate_year_hint)
                                                .toString(),
                                            hintStyle: TextStyle(
                                                fontSize: 14,
                                                color: passwordVisibility),
                                          ),
                                          validator: (String? value) {
                                            if (value!.isEmpty) {
                                              return getTranslated(
                                                      context,
                                                      AppString
                                                          .dialog_please_enter_certificate_year)
                                                  .toString();
                                            }
                                            return null;
                                          },
                                          onSaved: (String? name) {},
                                        ),
                                        Container(
                                          margin: EdgeInsets.only(
                                              top: height * 0.02),
                                          height: width! * 0.10,
                                          width: width! * 0.35,
                                          child: GestureDetector(
                                            onTap: () {
                                              showPolishedDialog(
                                                  context: context,
                                                  builder: (context) {
                                                    return AlertDialog(
                                                      insetPadding:
                                                          EdgeInsets.all(10),
                                                      title: Text(getTranslated(
                                                              context,
                                                              AppString
                                                                  .profile_dialog_certificate)
                                                          .toString()),
                                                      content: Container(
                                                        height: height * 0.2,
                                                        width: width! * 1.0,
                                                        child: Column(
                                                          children: [
                                                            TextField(
                                                              onChanged:
                                                                  (value) {
                                                                setState(() {
                                                                  certificate =
                                                                      value;
                                                                });
                                                              },
                                                              controller:
                                                                  _certificate,
                                                              decoration: InputDecoration(
                                                                  hintText: getTranslated(
                                                                          context,
                                                                          AppString
                                                                              .profile_dialog_certificate)
                                                                      .toString()),
                                                            ),
                                                            TextField(
                                                              onChanged:
                                                                  (value) {
                                                                setState(() {
                                                                  certificateYear =
                                                                      value;
                                                                });
                                                              },
                                                              controller: _year,
                                                              keyboardType: TextInputType
                                                                  .numberWithOptions(
                                                                      decimal:
                                                                          true),
                                                              inputFormatters: [
                                                                new FilteringTextInputFormatter
                                                                    .allow(
                                                                    RegExp(
                                                                        "[0-9]"))
                                                              ],
                                                              decoration: InputDecoration(
                                                                  hintText: getTranslated(
                                                                          context,
                                                                          AppString
                                                                              .profile_dialog_year)
                                                                      .toString()),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      actions: <Widget>[
                                                        OutlinedButton(
                                                          child: Text(getTranslated(
                                                                  context,
                                                                  AppString
                                                                      .profile_dialog_ok_button)
                                                              .toString()),
                                                          onPressed: () {
                                                            setState(() {
                                                              if (_certificate
                                                                      .text
                                                                      .isNotEmpty &&
                                                                  _year.text
                                                                      .isNotEmpty) {
                                                                String
                                                                    addCertificate =
                                                                    "";
                                                                String
                                                                    addCertificateYear =
                                                                    "";
                                                                callCertificate =
                                                                    certificate;
                                                                callCertificateYear =
                                                                    certificateYear;

                                                                addCertificate =
                                                                    _pCertificate
                                                                            .text +
                                                                        "," +
                                                                        _certificate
                                                                            .text;
                                                                addCertificateYear =
                                                                    _pCertificateYear
                                                                            .text +
                                                                        "," +
                                                                        _year
                                                                            .text;
                                                                _pCertificate
                                                                        .text =
                                                                    addCertificate;
                                                                _pCertificateYear
                                                                        .text =
                                                                    addCertificateYear;

                                                                _certificate
                                                                    .clear();
                                                                _year.clear();
                                                                Navigator.pop(
                                                                    context);
                                                              } else {
                                                                Fluttertoast
                                                                    .showToast(
                                                                  msg: getTranslated(
                                                                          context,
                                                                          AppString
                                                                              .please_fill_data)
                                                                      .toString(),
                                                                  toastLength: Toast
                                                                      .LENGTH_SHORT,
                                                                  gravity:
                                                                      ToastGravity
                                                                          .BOTTOM,
                                                                );
                                                              }
                                                            });
                                                          },
                                                        ),
                                                      ],
                                                    );
                                                  });
                                            },
                                            child: Row(
                                              children: [
                                                Card(
                                                  color: divider,
                                                  shape: CircleBorder(
                                                      side: BorderSide(
                                                          color: loginButton
                                                              .withValues(
                                                                  alpha: IconCircle
                                                                      .ringAlpha))),
                                                  child: AppIcon(
                                                      AppIcons.addCircle,
                                                      size: width! * 0.06,
                                                      color: loginButton),
                                                ),
                                                Flexible(
                                                  child: Text(getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_add_more_button)
                                                      .toString()),
                                                )
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              isActive: _currentStep >= 0,
                              state: _currentStep >= 1
                                  ? StepState.complete
                                  : StepState.disabled,
                            ),
                            // Step 3 //
                            Step(
                              title: new Text(
                                getTranslated(context,
                                        AppString.profile_other_information)
                                    .toString(),
                                // Step titles in the secondary text colour: the stepper's own
                                // grey for steps not reached was 3.5:1.
                                style: TextStyle(
                                    fontSize: 12,
                                    color: AyurezeTheme.textSecondary),
                              ),
                              content: Form(
                                key: _formkey,
                                child: SingleChildScrollView(
                                  child: Container(
                                    child: Column(
                                      children: [
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_experience)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _pExperience,
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                                inputFormatters: [
                                                  new FilteringTextInputFormatter
                                                      .allow(RegExp("[0-9]")),
                                                ],
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_experience_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_experience)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                DeskStrings.of(context)(
                                                    DeskStrings.pfVideoFee),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _vAppointmentFees,
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                                inputFormatters: [
                                                  new FilteringTextInputFormatter
                                                      .allow(RegExp("[0-9]")),
                                                ],
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_appointment_fees_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_appointment_fees)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                DeskStrings.of(context)(
                                                    DeskStrings.pfAudioFee),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _aAppointmentFees,
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                                inputFormatters: [
                                                  new FilteringTextInputFormatter
                                                      .allow(RegExp("[0-9]")),
                                                ],
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_appointment_fees_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_appointment_fees)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_time_slot)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _pTimeSlot,
                                                keyboardType: TextInputType
                                                    .numberWithOptions(
                                                        decimal: true),
                                                inputFormatters: [
                                                  new FilteringTextInputFormatter
                                                      .allow(RegExp("[0-9]")),
                                                ],
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_time_slot_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_time_slot)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_start_time)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _pStartTime,
                                                readOnly: true,
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_start_time_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                onTap: () async {
                                                  final TimeOfDay? result =
                                                      await showTimePicker(
                                                          context: context,
                                                          initialTime:
                                                              TimeOfDay.now(),
                                                          builder:
                                                              (context, child) {
                                                            return MediaQuery(
                                                                data: MediaQuery.of(
                                                                        context)
                                                                    .copyWith(
                                                                  // Using 12-Hour format
                                                                  alwaysUse24HourFormat:
                                                                      false,
                                                                ),
                                                                // If you want 24-Hour format, just change alwaysUse24HourFormat to true
                                                                child: child!);
                                                          });
                                                  if (result != null) {
                                                    setState(() {
                                                      String data = result
                                                          .format(context)
                                                          .toLowerCase();
                                                      String str;
                                                      var parts;
                                                      String? startPart;

                                                      int checkData;
                                                      str = data;
                                                      parts = str.split(":");
                                                      startPart =
                                                          parts[0].trim();
                                                      checkData =
                                                          int.parse(startPart!);
                                                      if (checkData > 9) {
                                                        _pStartTime.text =
                                                            result
                                                                .format(context)
                                                                .toLowerCase();
                                                      } else {
                                                        _pStartTime.text = "0" +
                                                            result
                                                                .format(context)
                                                                .toLowerCase();
                                                      }
                                                    });
                                                  }
                                                },
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_start_time)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_end_time)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              TextFormField(
                                                enableInteractiveSelection:
                                                    false,
                                                controller: _pEndTime,
                                                readOnly: true,
                                                style: TextStyle(
                                                      fontSize: 14,
                                                      // Typed values in the ink colour (the muted grey was
                                                      // under AA on the field).
                                                      color: AyurezeTheme.textPrimary),
                                                decoration: InputDecoration(
                                                  hintText: getTranslated(
                                                          context,
                                                          AppString
                                                              .profile_end_time_hint)
                                                      .toString(),
                                                  hintStyle: TextStyle(
                                                      fontSize: 14,
                                                      color:
                                                          passwordVisibility),
                                                ),
                                                onTap: () async {
                                                  final TimeOfDay? result =
                                                      await showTimePicker(
                                                          context: context,
                                                          initialTime:
                                                              TimeOfDay.now(),
                                                          builder:
                                                              (context, child) {
                                                            return MediaQuery(
                                                                data: MediaQuery.of(
                                                                        context)
                                                                    .copyWith(
                                                                        // Using 12-Hour format
                                                                        alwaysUse24HourFormat:
                                                                            false),
                                                                // If you want 24-Hour format, just change alwaysUse24HourFormat to true
                                                                child: child!);
                                                          });
                                                  if (result != null) {
                                                    setState(() {
                                                      String data = result
                                                          .format(context)
                                                          .toLowerCase();
                                                      String str;
                                                      var parts;
                                                      String? startPart;

                                                      int checkData;
                                                      str = data;
                                                      parts = str.split(":");
                                                      startPart =
                                                          parts[0].trim();
                                                      checkData =
                                                          int.parse(startPart!);
                                                      if (checkData > 9) {
                                                        _pEndTime.text = result
                                                            .format(context)
                                                            .toLowerCase();
                                                      } else {
                                                        _pEndTime.text = "0" +
                                                            result
                                                                .format(context)
                                                                .toLowerCase();
                                                      }
                                                    });
                                                  }
                                                },
                                                validator: (String? value) {
                                                  if (value!.isEmpty) {
                                                    return getTranslated(
                                                            context,
                                                            AppString
                                                                .please_enter_end_time)
                                                        .toString();
                                                  }
                                                  return null;
                                                },
                                                onSaved: (String? name) {},
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          alignment: Alignment.topLeft,
                                          margin: EdgeInsets.only(
                                              top: width! * 0.02),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_popular)
                                                    .toString(),
                                                style: TextStyle(
                                                    fontSize: 15,
                                                    color: hintColor),
                                              ),
                                              DropdownButton(
                                                hint: Text(getTranslated(
                                                        context,
                                                        AppString
                                                            .profile_popular)
                                                    .toString()),
                                                value: _selectedPopular == '0'
                                                    ? getTranslated(
                                                            context,
                                                            AppString
                                                                .popular_no)
                                                        .toString()
                                                    : getTranslated(
                                                            context,
                                                            AppString
                                                                .popular_yes)
                                                        .toString(),
                                                isExpanded: true,
                                                iconSize: 35,
                                                onChanged: (dynamic newValue) {
                                                  setState(() {
                                                    _selectedPopular = newValue;
                                                  });
                                                },
                                                items: popular.map((popular) {
                                                  return DropdownMenuItem(
                                                    child: new Text(popular),
                                                    value: popular,
                                                  );
                                                }).toList(),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              isActive: _currentStep >= 0,
                              state: _currentStep >= 2
                                  ? StepState.complete
                                  : StepState.disabled,
                            ),
                          ],
                          controlsBuilder:
                              (BuildContext context, ControlsDetails controls) {
                            return Row(
                              mainAxisSize: MainAxisSize.max,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                SizedBox(),
                                SizedBox(),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            } else {
              return Center(
                child: CircularProgressIndicator(
                  color: AyurezeTheme.forestDeep,
                ),
              );
            }
          }),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        height: width! * 0.18,
        child: OslerButton(
          text: _currentStep < 2
              ? getTranslated(context, AppString.profile_continue_button)
                  .toString()
              : getTranslated(context, AppString.profile_submit_button)
                  .toString(),
          onPressed: () {
            if (_currentStep == 0 && _step1.currentState!.validate()) {
              for (int i = 0; i < hospitalReq.length; i++) {
                if (hospitalReq[i].isSelected == true) {
                  selectedHospitals.add(hospitalReq[i].id.toString());
                }
              }

              if (selectedHospitals.isNotEmpty) {
                continued();
              } else {
                OslerToast.warning(
                    context,
                    getTranslated(context, AppString.please_select_hospital)
                        .toString());
              }
            } else if (_currentStep == 1 && _step2.currentState!.validate()) {
              continued();
            } else {
              if (_currentStep == 2 && _formkey.currentState!.validate()) {
                updateProfile();
              }
            }
          },
        ),
      ),
    );
  }

  Future<BaseModel<UpdateProfile>> updateProfile() async {
    final eEducationList = columnsForSave(
        [_pDegree.text, _pCollege.text, _pCollegeYear.text],
        _loadedEducationColumns,
        _loadedEducationRaw,
        educationKeys);
    final cCertificateList = columnsForSave(
        [_pCertificate.text, _pCertificateYear.text],
        _loadedCertificateColumns,
        _loadedCertificateRaw,
        certificateKeys);

    //pass date formate
    if (_selectedDate != null) {
      temp = '$_selectedDate';
    } else {
      temp = '$showFormat';
    }

    String hospitalIds = '';
    List<String> data = [];
    for (int i = 0; i < hospitalReq.length; i++) {
      if (hospitalReq[i].isSelected == true) {
        data.add(hospitalReq[i].id.toString());
      }
    }

    for (int j = 0; j < data.length; j++) {
      if (data.length <= 1) {
        hospitalIds = data[j];
      } else {
        hospitalIds += data[j] + ',';
      }
    }

    if (data.length > 1) {
      String result = hospitalIds.substring(0, hospitalIds.length - 1);
      hospitalIds = result + " ";
    }

    newDateApiPass = DateFormat('yyyy-MM-dd')
        .format(DateFormat('dd-MM-yyyy').parse(_pDob.text));
    Map<String, dynamic> body = {
      "name": _pName.text,
      "treatment_id": 1, // Default value as it is removed from UI
      "category_id": 1,
      "expertise_id": 1,
      "hospital_id": hospitalIds,
      "dob": newDateApiPass,
      "gender": _genderSelect,
      "education": eEducationList,
      "certificate": cCertificateList,
      "experience": _pExperience.text,
      "appointment_fees": _aAppointmentFees.text,
      "video_appointment_fees": _vAppointmentFees.text,
      "start_time": _pStartTime.text.toLowerCase(),
      "end_time": _pEndTime.text.toLowerCase(),
      "timeslot": _pTimeSlot.text,
      "desc": _pDesc.text,
      "is_popular": _selectedPopular ==
              getTranslated(context, AppString.popular_yes).toString()
          ? 1
          : 0
    };
    UpdateProfile response;
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .updateProfile(body);
      if (!mounted) return BaseModel()..data = response;
      // Phase C: a refused update (success false) used to go home and show
      // the server's refusal as a success; a network error showed nothing.
      if (response.success != true) {
        OslerToast.error(
            context,
            (response.msg ?? '').trim().isNotEmpty
                ? response.msg!
                : ScreenStrings.of(context)(ScreenStrings.profileNotSaved));
        return BaseModel()..data = response;
      }
      SharedPreferenceHelper.setInt(Preferences.is_filled, 1);
      if ((response.msg ?? '').isNotEmpty) {
        OslerToast.success(context, response.msg!);
      }
      // Back to the home underneath, not a second home on top of it.
      popToHome(context);
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      if (mounted) {
        OslerToast.error(
            context, ScreenStrings.of(context)(ScreenStrings.profileNotSaved));
      }
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<DoctorProfile>> doctorProfile() async {
    DoctorProfile response;

    try {
      response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();

      _pName.text = response.data!.name ?? '';
      showFormat = response.data!.dob;

      _genderSelect = response.data!.gender?.toLowerCase();

      // Either shape (JSON list, plain text or URL, empty, malformed)
      // loads without throwing.
      _loadedEducationRaw = response.data!.education;
      final educationColumns =
          rowsToColumns(parseEducation(_loadedEducationRaw), educationKeys);
      _loadedEducationColumns = educationColumns;
      _pDegree.text = educationColumns[0];
      _pCollege.text = educationColumns[1];
      _pCollegeYear.text = educationColumns[2];

      _loadedCertificateRaw = response.data!.certificate;
      final certificateColumns = rowsToColumns(
          parseCertificates(_loadedCertificateRaw), certificateKeys);
      _loadedCertificateColumns = certificateColumns;
      _pCertificate.text = certificateColumns[0];
      _pCertificateYear.text = certificateColumns[1];

      if (response.data!.experience != null) {
        _pExperience.text = response.data!.experience!;
      }

      if (response.data!.appointmentFees != null) {
        _aAppointmentFees.text = response.data!.appointmentFees!;
      }
      if (response.data!.videoAppointmentFees != null) {
        _vAppointmentFees.text = response.data!.videoAppointmentFees!;
      }

      if (response.data!.desc != null) {
        _pDesc.text = response.data!.desc!;
      }

      if (response.data!.dob != null && response.data!.dob!.isNotEmpty) {
        String rawDob = response.data!.dob!;
        try {
          // If yyyy-MM-dd
          if (rawDob.contains("-") && rawDob.indexOf("-") == 4) {
            DateTime parsedDate = DateFormat('yyyy-MM-dd').parse(rawDob);
            _pDob.text = DateFormat('dd-MM-yyyy').format(parsedDate);
            _selectedDate = parsedDate;
          } else {
            _pDob.text = rawDob;
            try {
              _selectedDate = DateFormat('dd-MM-yyyy').parse(rawDob);
            } catch (e) {}
          }
        } catch (e) {
          _pDob.text = rawDob;
        }
      }

      _pTimeSlot.text = response.data!.timeslot ?? '';
      _pStartTime.text = response.data!.startTime ?? '';
      _pEndTime.text = response.data!.endTime ?? '';

      _selectedPopular = response.data!.isPopular.toString();

      if (response.data!.hospitalId != null) {
        List<String> list = response.data!.hospitalId!.split(",");
        for (int i = 0; i < hospitalReq.length; i++) {
          for (int j = 0; j < list.length; j++) {
            // Older sign-ups put the licence number here, not a clinic id:
            // skip it instead of failing the whole profile load.
            if (int.tryParse(list[j].trim()) == hospitalReq[i].id) {
              setState(() {
                hospitalReq[i].isSelected = true;
              });
            }
          }
        }
      }

      // Removed treatment settings as it is removed from UI

      if (mounted) setState(() => _profileLoaded = true);
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      if (mounted && !_profileLoaded) setState(() => _profileFailed = true);
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<Hospitals>> hospital() async {
    Hospitals response;
    try {
      hospitalReq.clear();
      response =
          await RestClient(await RetroApi().dioData(context)).hospitalRequest();
      setState(() {
        for (int i = 0; i < response.data!.length; i++) {
          hospitalReq.add(response.data![i]);
        }
        doctorProfile();
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      // Without the clinic list a save would drop the doctor's clinics.
      if (mounted) setState(() => _profileFailed = true);
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<ImageUpload>> uploadImage() async {
    Map<String, dynamic> body = {
      "image": image,
    };
    ImageUpload response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).uploadImage(body);
      setState(() {
        msg = response.data;
        SharedPreferenceHelper.setString(Preferences.image, response.data!);
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  void proImageFromGallery() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    setState(() {
      if (pickedFile != null) {
        SharedPreferenceHelper.setString(Preferences.image, pickedFile.path);
        proImage = File(SharedPreferenceHelper.getString(Preferences.image));
        List<int> imageBytes = proImage!.readAsBytesSync();
        image = base64Encode(imageBytes);
        uploadImage();
      } else {
        // print('No image selected.');
      }
    });
  }

  void proImageFromCamera() async {
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    setState(() {
      if (pickedFile != null) {
        SharedPreferenceHelper.setString(Preferences.image, pickedFile.path);
        proImage = File(SharedPreferenceHelper.getString(Preferences.image));
        List<int> imageBytes = proImage!.readAsBytesSync();
        image = base64Encode(imageBytes);
        uploadImage();
      } else {
        // print('No image selected.');
      }
    });
  }

  void chooseProfileImage() {
    showPolishedSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Container(
            child: new Wrap(
              children: <Widget>[
                new ListTile(
                    leading: AppIcon(AppIcons.photo),
                    title: new Text(
                      getTranslated(context, AppString.choose_image_gallery)
                          .toString(),
                    ),
                    onTap: () {
                      proImageFromGallery();
                      Navigator.of(context).pop();
                    }),
                new ListTile(
                  leading: AppIcon(AppIcons.camera),
                  title: new Text(
                    getTranslated(context, AppString.choose_image_camera)
                        .toString(),
                  ),
                  onTap: () {
                    proImageFromCamera();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<BaseModel> treatment() async {
    Treatment response;
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .treatmentRequest();
      setState(() {
        for (int i = 0; i < response.data!.length; i++) {
          treatmentReq.add(response.data![i]);
        }
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<Categories>> category(
      id, categoryId, int? expertiseId) async {
    Categories response;
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .categoryRequest(id);
      setState(() {
        for (int i = 0; i < response.categoriesData!.length; i++) {
          categoryReq.add(response.categoriesData![i]);
        }

        if (categoryReq.length != 0) {
          for (int i = 0; i < categoryReq.length; i++) {
            if (categoryId == categoryReq[i].id) {
              _valueCategories = categoryReq[i];
              expertise(_valueCategories!.id, expertiseId);
            }
          }
        }
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<Expertise>> expertise(id, expertiseId) async {
    Expertise response;
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .expertiseRequest(id);
      setState(() {
        for (int i = 0; i < response.expertiseData!.length; i++) {
          expertReq.add(response.expertiseData![i]);
        }
        if (expertReq.length != 0) {
          for (int i = 0; i < expertReq.length; i++) {
            if (expertiseId == expertReq[i].id) {
              _valueExpertise = expertReq[i];
            }
          }
        }
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  _selectDate(BuildContext context) async {
    DateTime? newSelectedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate != null
          ? _selectedDate!
          : DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1950, 1),
      lastDate: DateTime.now(),
    );
    if (newSelectedDate != null) {
      _selectedDate = newSelectedDate;
      _pDob
        ..text = DateFormat('dd-MM-yyyy').format(_selectedDate!)
        ..selection = TextSelection.fromPosition(
          TextPosition(
              offset: _pDob.text.length, affinity: TextAffinity.upstream),
        );
    }
  }

  tapped(int step) {
    setState(() => _currentStep = step);
  }

  continued() {
    if (_currentStep < 2) {
      setState(() => _currentStep += 1);
    }
  }

  cancel() {
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
    }
  }
}

class AlwaysDisabledFocusNode extends FocusNode {
  @override
  bool get hasFocus => false;
}

//Pass Date Like this format  in api
class DateUtilForPass {
  static const DATE_FORMAT = 'yyyy-MM-dd';

  String formattedDate(DateTime dateTime) {
    return DateFormat(DATE_FORMAT).format(dateTime);
  }
}

//Show Date like this format in User
class DateUtil {
  static const DATE_FORMAT = 'dd-MM-yyyy';

  String formattedDate(DateTime dateTime) {
    return DateFormat(DATE_FORMAT).format(dateTime);
  }
}
