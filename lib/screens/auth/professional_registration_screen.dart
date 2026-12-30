import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/core_auth.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_dropdown.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:image_picker/image_picker.dart';
import 'package:doctro/screens/auth/registration_success_screen.dart';
import 'package:doctro/screens/auth/sign_up_prompts.dart';
import 'package:doctro/services/supabase_service.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/model/register.dart';
import 'package:doctro/screens/auth/doctor_registration.dart';
import 'package:doctro/helpers/doctor_identity.dart';
import 'package:doctro/helpers/doctor_education.dart';
import 'package:intl/intl.dart';

class ProfessionalRegistrationScreen extends StatefulWidget {
  final Map<String, dynamic>? personalData;

  const ProfessionalRegistrationScreen({Key? key, this.personalData})
      : super(key: key);

  @override
  _ProfessionalRegistrationScreenState createState() =>
      _ProfessionalRegistrationScreenState();
}

class _ProfessionalRegistrationScreenState
    extends State<ProfessionalRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _licenseController = TextEditingController();
  final TextEditingController _educationController = TextEditingController();
  // Server value of `education` as loaded, so saving keeps its shape.
  String? _loadedEducationRaw;
  final TextEditingController _experienceController = TextEditingController();
  final TextEditingController _feesController = TextEditingController();
  final TextEditingController _videoFeesController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _languageController = TextEditingController();

  String? _genderSelect;
  List<String> _genders = ["Male", "Female", "Other"];

  File? _certificateImage;
  String? _existingCertificateUrl;
  File? _idProofImage;
  String? _existingIdProofUrl;

  /// The clinic already on the doctor's profile (a real clinic id only),
  /// kept so saving this screen doesn't overwrite it.
  String? _existingClinicId;

  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  // Set fixed values as they are removed from UI
  String? _selectedTreatmentId = "1"; // Default or null if backend allows
  String? _selectedCategoryId = "1"; // Default or null if backend allows

  final SupabaseService _supabaseService = SupabaseService();

  /// Short-lived links to private documents, fetched once per screen.
  final Map<String, Future<String?>> _docLinks = {};

  DateTime? _parseDobFlexible(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return null;
    final formats = [
      DateFormat('yyyy-MM-dd'),
      DateFormat('dd-MM-yyyy'),
      DateFormat('yyyy-MM-dd HH:mm:ss'),
      DateFormat('yyyy-MM-ddTHH:mm:ss'),
    ];
    for (final format in formats) {
      try {
        return format.parseStrict(value);
      } catch (_) {}
    }
    try {
      return DateTime.parse(value);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    _fetchTreatments();

    if (widget.personalData != null) {
      String rawDob = widget.personalData!['dob'] ?? "";
      if (rawDob.isNotEmpty) {
        final parsedDob = _parseDobFlexible(rawDob);
        _dobController.text = parsedDob != null
            ? DateFormat('dd-MM-yyyy').format(parsedDob)
            : rawDob;
      }
      _nameController.text = widget.personalData!['name'] ?? "";
      _emailController.text = widget.personalData!['email'] ?? "";
      _phoneController.text = widget.personalData!['phone'] ?? "";
      _genderSelect = widget.personalData!['gender'];
    }

    if (SharedPreferenceHelper.getBoolean(Preferences.is_logged_in)) {
      _fetchProfileDetails();
    }
  }

  Future<void> _fetchProfileDetails() async {
    setState(() => _isLoading = true);
    try {
      final response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();
      if (response.success == true && response.data != null) {
        final data = response.data!;
        setState(() {
          _nameController.text = data.name ?? "";
          _emailController.text = data.email ?? "";
          _phoneController.text = data.phone ?? "";

          final parsedDob = _parseDobFlexible(data.dob ?? "");
          _dobController.text = parsedDob != null
              ? DateFormat('dd-MM-yyyy').format(parsedDob)
              : (data.dob ?? "");
          _genderSelect = data.gender;

          // Older sign-ups stored the licence in hospital_id; a real
          // clinic id there is kept as the clinic, not shown as a licence.
          _existingClinicId = clinicIdOrNull(data.hospitalId);
          final savedLicence =
              SharedPreferenceHelper.getString(Preferences.registration_no);
          _licenseController.text = _existingClinicId == null &&
                  (data.hospitalId ?? "").trim().isNotEmpty
              ? data.hospitalId!.trim()
              : (savedLicence == 'N_A' ? "" : savedLicence);
          _loadedEducationRaw = data.education;
          _educationController.text = formatEducation(data.education);
          _experienceController.text = data.experience ?? "";
          _feesController.text = data.appointmentFees ?? "";
          _videoFeesController.text = data.videoAppointmentFees ?? "";
          _descController.text = data.desc ?? "";
          _languageController.text = data.language ?? "";
          _selectedTreatmentId = data.treatmentId?.toString();
          _selectedCategoryId = data.categoryId?.toString();
          _existingCertificateUrl = data.certificate;
        });

        if (_selectedTreatmentId != null) {
          _fetchCategories(_selectedTreatmentId!);
        }
      }
    } catch (e) {
      print("Error fetching profile details: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchTreatments() async {
    // Removed treatment fetching as Clinical Expertise is removed from UI
  }

  Future<void> _fetchCategories(String id) async {
    // Removed category fetching
  }

  Future<void> _pickImage(bool isCertificate) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        if (isCertificate) {
          _certificateImage = File(image.path);
          _existingCertificateUrl = null;
        } else {
          _idProofImage = File(image.path);
          _existingIdProofUrl = null;
        }
      });
    }
  }

  Future<void> _submitData() async {
    if (!_formKey.currentState!.validate() ||
        _licenseController.text.isEmpty ||
        _videoFeesController.text.isEmpty) {
      OslerToast.warning(context, _t(ScreenStrings.rgFillAll));
      return;
    }

    if ((_certificateImage == null && _existingCertificateUrl == null) ||
        (_idProofImage == null && _existingIdProofUrl == null)) {
      OslerToast.warning(context, _t(ScreenStrings.rgBothDocs));
      return;
    }

    Map<String, dynamic> combinedData =
        widget.personalData != null ? Map.from(widget.personalData!) : {};

    final int safeTreatmentId = int.tryParse(_selectedTreatmentId ?? "") ?? 1;
    final int safeCategoryId = int.tryParse(_selectedCategoryId ?? "") ?? 1;
    final String safeLanguage = _languageController.text.trim().isEmpty
        ? "English"
        : _languageController.text.trim();

    final parsedDob = _parseDobFlexible(_dobController.text);
    if (_dobController.text.isNotEmpty && parsedDob == null) {
      OslerToast.warning(context, _t(ScreenStrings.rgDob));
      return;
    }

    combinedData.addAll({
      "name": _nameController.text,
      "email": _emailController.text,
      "phone": _phoneController.text,
      "dob":
          parsedDob != null ? DateFormat('yyyy-MM-dd').format(parsedDob) : "",
      "gender": _genderSelect,
      "treatment_id": safeTreatmentId,
      "category_id": safeCategoryId,
      "treatment": safeTreatmentId.toString(),
      "category": safeCategoryId.toString(),
      "education":
          educationForSave(_educationController.text, _loadedEducationRaw),
      "experience": _experienceController.text,
      "appointment_fees": _feesController.text,
      "clinic_fee": _feesController.text, // User recommended field
      "video_appointment_fees": _videoFeesController.text,
      "video_fee": _videoFeesController.text, // User recommended field
      // Licence in its own field; hospital_id only for a real clinic
      // (sign-up has no clinic picker: the doctor adds it in Profile).
      ...doctorLicenceAndClinicFields(
        licenceNumber: _licenseController.text,
        clinicId: _existingClinicId,
      ),
      "language": safeLanguage,
      "desc": _descController.text,
      "certificate": _existingCertificateUrl ?? "",
      "id_proof": _existingIdProofUrl ?? "",
    });

    SharedPreferenceHelper.setString(
        Preferences.registration_no, _licenseController.text.trim());

    if (_certificateImage != null)
      combinedData["certificate_path"] = _certificateImage!.path;
    if (_idProofImage != null)
      combinedData["id_proof_path"] = _idProofImage!.path;

    if (widget.personalData != null) {
      _finalizeRegistration(combinedData);
    } else {
      _updateProfile(combinedData);
    }
  }

  Future<void> _finalizeRegistration(Map<String, dynamic> combinedData) async {
    setState(() => _isLoading = true);
    try {
      // 1. Generate Unique ID
      String uniqueId = await _supabaseService.newDoctorId();

      // 2. Upload Documents to Supabase
      String? certUrl;
      String? idUrl;

      if (combinedData['certificate_path'] != null) {
        certUrl = await _supabaseService.uploadDocument(
            File(combinedData['certificate_path']),
            DoctorUploadKind.certificate);
      }
      if (combinedData['id_proof_path'] != null) {
        idUrl = await _supabaseService.uploadDocument(
            File(combinedData['id_proof_path']), DoctorUploadKind.idProof);
      }

      // 3. Prepare Final Data
      Map<String, dynamic> finalData = Map.from(combinedData);
      finalData.addAll({
        "unique_id": uniqueId,
        "is_face_verified": 1, // Face verification bypassed as requested
        "certificate": certUrl ?? "",
        "id_proof": idUrl ?? "",
        "is_filled": 1,
      });

      // G6 (core_auth_enabled): core's doctor sign-up with the doctor's own
      // Firebase sign-in; no Laravel doctor_register.
      if (await CoreAuth.enabled()) {
        await _registerWithCore(finalData, combinedData, uniqueId);
        return;
      }

      // 4. Register in Legacy MySQL Backend
      final response = await RestClient(await RetroApi().dioData(context))
          .registerRequest(finalData);

      // The server has answered success:false with "Successfully
      // registered" for an account it did create.
      if (doctorRegistrationSucceeded(response)) {
        // 5. Save the sign-in first: the gate accepts the AyurEze login
        // token, so the Astra copy and the document uploads below can go.
        _savePreferences(response);
        final signedIn = (response.token ?? '').isNotEmpty;
        if (signedIn && !hasBothDocuments(finalData)) {
          await _addDocumentsAfterSignUp(finalData, combinedData);
        }

        // 6. Sync to Supabase
        try {
          await _supabaseService.saveDoctorProfile(
            doctorId: uniqueId,
            name: combinedData['name'] ?? '',
            email: combinedData['email'] ?? '',
            phone: combinedData['phone'] ?? '',
            gender: combinedData['gender'] ?? '',
            dob: combinedData['dob'] ?? '',
            photoUrl: "", // No photo captured without face scan
          );
        } catch (e) {
          debugPrint("Supabase Sync Error: $e");
        }

        // 7. Navigate
        if (signedIn) {
          final client = RestClient(await RetroApi().dioData(context));
          await refreshDoctorIdFromProfile(client.doctorProfile);
        }
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => RegistrationSuccessScreen(
              doctorName: combinedData['name'] ?? '',
              doctorId: response.data?.uniqueId ?? uniqueId,
              email: combinedData['email'] ?? '',
              subtitle: afterSignupMessage(
                hasClinic: combinedData['hospital_id'] != null,
                hasDocuments: hasBothDocuments(finalData),
              ),
            ),
          ),
          (route) => false,
        );
      } else {
        OslerToast.error(context, response.msg ?? _t(ScreenStrings.rgFailed));
      }
    } catch (e, stack) {
      if (e is DioException) {
        debugPrint("Registration Request Data: ${e.requestOptions.data}");
        debugPrint("Registration Error Status: ${e.response?.statusCode}");
        debugPrint("Registration Error Response: ${e.response?.data}");

        String errorMsg = _t(ScreenStrings.rgFailed);
        if (e.response?.data is Map) {
          errorMsg = e.response?.data['msg'] ??
              e.response?.data['message'] ??
              errorMsg;
        }
        OslerToast.error(context, errorMsg);
      } else {
        debugPrint("Non-Dio Error during registration: $e");
        debugPrint("Stacktrace: $stack");
        OslerToast.error(context,
            CopilotStrings.fill(_t(ScreenStrings.rgUnexpected), {'error': e}));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// G6 sign-up: a Firebase account (the Google one already signed in, or
  /// a new e-mail + password one), a verified e-mail, then core's
  /// `auth/doctor_register`. The account waits for approval; the doctor
  /// signs in once approved.
  Future<void> _registerWithCore(Map<String, dynamic> finalData,
      Map<String, dynamic> combinedData, String uniqueId) async {
    final auth = FirebaseAuth.instance;
    final email = '${finalData['email'] ?? ''}'.trim();
    try {
      var user = auth.currentUser;
      if (user == null ||
          (user.email ?? '').toLowerCase() != email.toLowerCase()) {
        if (user != null) await auth.signOut();
        final password = '${finalData['password'] ?? ''}';
        // An e-mail that already has a sign-in (an earlier sign-up that
        // stopped before the doctor account was made) is opened with the
        // entered password and the sign-up carries on.
        final made = await signUpFirebase(
          create: () => auth.createUserWithEmailAndPassword(
              email: email, password: password),
          signIn: () =>
              auth.signInWithEmailAndPassword(email: email, password: password),
        );
        if (!mounted) return;
        switch (made) {
          case SignUpFirebaseResult.created:
          case SignUpFirebaseResult.existing:
            break;
          case SignUpFirebaseResult.wrongPassword:
            await showExistingSignInDialog(context);
            return;
          case SignUpFirebaseResult.weakPassword:
            OslerToast.error(context, _d(DeskStrings.prWeakPassword));
            return;
          case SignUpFirebaseResult.badEmail:
            OslerToast.error(context, _d(DeskStrings.prBadEmail));
            return;
          case SignUpFirebaseResult.tooManyTries:
            OslerToast.error(context, CoreAuthException.waitMessage(null));
            return;
          case SignUpFirebaseResult.failed:
            OslerToast.error(context, _t(ScreenStrings.rgFailed));
            return;
        }
        user = auth.currentUser;
      }
      if (user == null) return;
      // Documents go through the gate, which needs a sign-in: send the ones
      // that couldn't go before this account existed.
      await _uploadMissingDocuments(finalData, combinedData);
      final signUp = CoreDoctorSignUp();
      var sent = false;
      DoctorSignUpResult result;
      while ((result = await signUp.register(finalData)) ==
          DoctorSignUpResult.verifyEmail) {
        if (!sent) {
          await user.sendEmailVerification().catchError((_) {});
          sent = true;
        }
        if (!mounted || !await _askToVerifyEmail(email)) return;
        await user.reload();
      }
      // A retried sign-up whose doctor account core already made: no second
      // profile copy either, just the same "waiting for approval" screen.
      if (result == DoctorSignUpResult.created) {
        try {
          await _supabaseService.saveDoctorProfile(
            doctorId: uniqueId,
            name: combinedData['name'] ?? '',
            email: email,
            phone: combinedData['phone'] ?? '',
            gender: combinedData['gender'] ?? '',
            dob: combinedData['dob'] ?? '',
            photoUrl: "",
          );
        } catch (e) {
          debugPrint("Supabase Sync Error: $e");
        }
      }
      // Not approved yet: nothing to sign in to until the console approves.
      await auth.signOut();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => RegistrationSuccessScreen(
            doctorName: combinedData['name'] ?? '',
            doctorId: uniqueId,
            email: email,
            subtitle: DeskStrings.of(context)(DeskStrings.rsAwaiting),
          ),
        ),
        (route) => false,
      );
    } on CoreAuthException catch (e) {
      if (mounted) OslerToast.error(context, e.message);
    }
  }

  /// Legacy sign-up: the documents couldn't go before the account existed.
  /// Now signed in, upload them through the gate and add their URLs to the
  /// new profile. Never throws: a failure leaves them for Profile.
  Future<void> _addDocumentsAfterSignUp(
      Map<String, dynamic> finalData, Map<String, dynamic> combinedData) async {
    final before = Map<String, dynamic>.from(finalData);
    try {
      await _uploadMissingDocuments(finalData, combinedData);
      if (finalData['certificate'] == before['certificate'] &&
          finalData['id_proof'] == before['id_proof']) {
        return;
      }
      final client = RestClient(await RetroApi().dioData(context));
      final res = await client.updateProfile(documentsUpdateBody(finalData));
      if (res.success != true) {
        debugPrint('Documents not added to the profile: ${res.msg}');
        finalData['certificate'] = before['certificate'];
        finalData['id_proof'] = before['id_proof'];
      }
    } catch (e) {
      debugPrint('Documents not added after sign-up: $e');
      finalData['certificate'] = before['certificate'];
      finalData['id_proof'] = before['id_proof'];
    }
  }

  /// Uploads a picked certificate / ID proof not uploaded yet (no sign-in
  /// before the account was created) and puts its URL in [finalData].
  Future<void> _uploadMissingDocuments(
      Map<String, dynamic> finalData, Map<String, dynamic> combinedData) async {
    for (final (field, pathKey, kind) in const [
      ('certificate', 'certificate_path', DoctorUploadKind.certificate),
      ('id_proof', 'id_proof_path', DoctorUploadKind.idProof),
    ]) {
      final path = combinedData[pathKey];
      if (path is String && '${finalData[field] ?? ''}'.isEmpty) {
        final url = await _supabaseService.uploadDocument(File(path), kind);
        if (url != null) finalData[field] = url;
      }
    }
  }

  Future<bool> _askToVerifyEmail(String email) async =>
      await showPolishedDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(_d(DeskStrings.prVerifyTitle)),
          content: Text(CopilotStrings.fill(
              _d(DeskStrings.prVerifyBody), {'email': email})),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(_d(DeskStrings.cancel))),
            TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(_d(DeskStrings.continueLabel))),
          ],
        ),
      ) ==
      true;

  void _savePreferences(Register response) {
    if (response.data == null) return;
    final data = response.data!;

    SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
    SharedPreferenceHelper.setString(
        Preferences.auth_token, response.token ?? "");
    SharedPreferenceHelper.setString(
        Preferences.refresh_token, response.refreshToken ?? "");
    SharedPreferenceHelper.setString(Preferences.name, data.name ?? "");
    SharedPreferenceHelper.setString(Preferences.email, data.email ?? "");
    SharedPreferenceHelper.setString(Preferences.phone_no, data.phone ?? "");
    SharedPreferenceHelper.setString(Preferences.gender, data.gender ?? "");
    SharedPreferenceHelper.setString(Preferences.dob, data.dob ?? "");
    SharedPreferenceHelper.setString(Preferences.uniqueId, data.uniqueId ?? "");
    SharedPreferenceHelper.setString(Preferences.image, data.image ?? "");
    // data.id is the new *user* id (e.g. 79), not the doctor id (e.g. 27):
    // the doctor id comes from doctor_profile.
    saveAccountUserId(data.id);
  }

  Future<void> _updateProfile(Map<String, dynamic> profileData) async {
    setState(() => _isLoading = true);
    try {
      String? certUrl = _existingCertificateUrl;
      String? idProofUrl = _existingIdProofUrl;

      if (_certificateImage != null) {
        certUrl = await _supabaseService.uploadDocument(
            _certificateImage!, DoctorUploadKind.certificate);
      }
      if (_idProofImage != null) {
        idProofUrl = await _supabaseService.uploadDocument(
            _idProofImage!, DoctorUploadKind.idProof);
      }

      Map<String, dynamic> body = Map.from(profileData);
      body["certificate"] = certUrl ?? "";
      body["id_proof"] = idProofUrl ?? "";
      body["is_filled"] = 1;

      final response = await RestClient(await RetroApi().dioData(context))
          .updateProfile(body);

      if (response.success == true) {
        OslerToast.success(context, _t(ScreenStrings.rgUpdated));
        Navigator.pop(context);
      } else {
        OslerToast.error(
            context, response.msg ?? _t(ScreenStrings.rgUpdateFailed));
      }
    } catch (e, stack) {
      if (e is DioException) {
        debugPrint("Update Request Data: ${e.requestOptions.data}");
        debugPrint("Update Error Status: ${e.response?.statusCode}");
        debugPrint("Update Error Response: ${e.response?.data}");

        String errorMsg = _t(ScreenStrings.rgProfileFailed);
        if (e.response?.data is Map) {
          errorMsg = e.response?.data['msg'] ??
              e.response?.data['message'] ??
              errorMsg;
        }
        OslerToast.error(context, errorMsg);
      } else {
        debugPrint("Non-Dio Error during update: $e");
        debugPrint("Stacktrace: $stack");
        OslerToast.error(context,
            CopilotStrings.fill(_t(ScreenStrings.rgError), {'error': e}));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(ScreenStrings.rgTitle)),
        leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: AppIcon(AppIcons.arrowBackIosNew,
                color: AyurezeTheme.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                  color: AyurezeTheme.healingGreen100))
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(
                        _t(ScreenStrings.rgPersonal), AppIcons.person),
                    const SizedBox(height: 15),
                    widget.personalData != null
                        ? _buildPersonalSummaryCard()
                        : Column(
                            children: [
                              _buildTextField(_t(ScreenStrings.rgFullName),
                                  _nameController, AppIcons.badge),
                              _buildTextField(_t(ScreenStrings.rgEmail),
                                  _emailController, AppIcons.email),
                              _buildTextField(_t(ScreenStrings.rgPhone),
                                  _phoneController, AppIcons.phone,
                                  isNumber: true),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _buildLabel(_t(ScreenStrings.rgGender)),
                                        _buildGenericDropdown(
                                            _genders,
                                            (val) => setState(
                                                () => _genderSelect = val),
                                            _genderSelect),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 15),
                                  Expanded(
                                      child: _buildTextField(
                                          _t(ScreenStrings.rgDobLabel),
                                          _dobController,
                                          AppIcons.cake,
                                          isReadOnly: true,
                                          onTap: () => _selectDate(context))),
                                ],
                              ),
                            ],
                          ),
                    const SizedBox(height: 10),
                    const SizedBox(height: 35),
                    _buildSectionHeader(
                        _t(ScreenStrings.rgCredentials), AppIcons.badge),
                    const SizedBox(height: 15),
                    _buildTextField(_t(ScreenStrings.rgLicence),
                        _licenseController, AppIcons.verifiedUser),
                    _buildTextField(_t(ScreenStrings.rgEducation),
                        _educationController, AppIcons.school),
                    _buildTextField(_t(ScreenStrings.rgExperience),
                        _experienceController, AppIcons.history,
                        isNumber: true),
                    const SizedBox(height: 35),
                    _buildSectionHeader(_t(ScreenStrings.rgRates),
                        AppIcons.accountBalanceWallet),
                    const SizedBox(height: 15),
                    Row(
                      children: [
                        Expanded(
                            child: _buildTextField(_t(ScreenStrings.rgAudioFee),
                                _feesController, AppIcons.phoneAndroid,
                                isNumber: true)),
                        const SizedBox(width: 15),
                        Expanded(
                            child: _buildTextField(_t(ScreenStrings.rgVideoFee),
                                _videoFeesController, AppIcons.videocam,
                                isNumber: true)),
                      ],
                    ),
                    const SizedBox(height: 35),
                    _buildSectionHeader(_t(ScreenStrings.rgPractice),
                        AppIcons.description),
                    const SizedBox(height: 15),
                    _buildTextField(_t(ScreenStrings.rgLanguages),
                        _languageController, AppIcons.translate),
                    _buildTextField(_t(ScreenStrings.rgBio), _descController,
                        AppIcons.article,
                        maxLines: 3),
                    const SizedBox(height: 35),
                    _buildSectionHeader(
                        _t(ScreenStrings.rgDocs), AppIcons.cloudUpload),
                    const SizedBox(height: 15),
                    _buildLabel(_t(ScreenStrings.rgCertificate)),
                    _buildUploadBox(
                      onTap: () => _pickImage(true),
                      file: _certificateImage,
                      url: _existingCertificateUrl,
                      placeholder: _t(ScreenStrings.rgUploadCertificate),
                    ),
                    const SizedBox(height: 25),
                    _buildLabel(_t(ScreenStrings.rgIdProof)),
                    _buildUploadBox(
                      onTap: () => _pickImage(false),
                      file: _idProofImage,
                      url: _existingIdProofUrl,
                      placeholder: _t(ScreenStrings.rgUploadId),
                    ),
                    const SizedBox(height: 45),
                    SizedBox(
                      width: double.infinity,
                      height: 58,
                      child: OslerButton(
                        text: widget.personalData != null
                            ? _t(ScreenStrings.rgComplete)
                            : _t(ScreenStrings.rgSave),
                        onPressed: _submitData,
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildUploadBox(
      {required VoidCallback onTap,
      File? file,
      String? url,
      required String placeholder}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AyurezeTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: AyurezeTheme.healingGreen50.withOpacity(0.35), width: 2),
          boxShadow: [
            BoxShadow(
                color: AyurezeTheme.shadow.withOpacity(0.08),
                blurRadius: 10,
                spreadRadius: 0)
          ],
        ),
        child: file != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(file, fit: BoxFit.cover),
              )
            : url != null && url.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    // S3: a private certificate / ID proof opens through a
                    // short-lived link from the gate.
                    child: SupabaseService.isPrivateDocument(url)
                        ? FutureBuilder<String?>(
                            future: _docLinks[url] ??=
                                _supabaseService.documentLink(url),
                            builder: (context, snap) => snap.data == null
                                ? Center(
                                    child: AppIcon(AppIcons.lock,
                                        size: 40,
                                        color: AyurezeTheme.healingGreen50))
                                : Image.network(snap.data!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Center(
                                        child: AppIcon(AppIcons.description,
                                            size: 40,
                                            color:
                                                AyurezeTheme.healingGreen50))))
                        : Image.network(url, fit: BoxFit.cover),
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppIcon(AppIcons.addAPhoto,
                          size: 40,
                          color: AyurezeTheme.healingGreen50.withOpacity(0.65)),
                      const SizedBox(height: 10),
                      Text(placeholder,
                          style: TextStyle(
                              color: AyurezeTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(_t(ScreenStrings.rgTapToSelect),
                          style: TextStyle(
                              color: AyurezeTheme.textSecondary, fontSize: 12)),
                    ],
                  ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        AppIcon(icon, color: AyurezeTheme.healingGreen100, size: 22),
        const SizedBox(width: 10),
        // Wraps at big text on a narrow phone instead of overflowing.
        Expanded(
          child: Text(title,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AyurezeTheme.textPrimary)),
        ),
      ],
    );
  }

  String _t(String key) => ScreenStrings.of(context)(key);
  String _d(String key) => DeskStrings.of(context)(key);

  /// The label of a dropdown value; the value itself ("Male") is what the
  /// server gets.
  String _optionLabel(String value) => switch (value.toLowerCase()) {
        'male' ||
        'female' ||
        'other' =>
          genderLabel(context, value.toLowerCase()),
        _ => value,
      };

  Widget _buildLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(label,
          style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AyurezeTheme.textSecondary,
              fontSize: 13)),
    );
  }

  Widget _buildGenericDropdown(
      List<String> items, Function(String?) onChanged, String? value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: AyurezeTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AyurezeTheme.border.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
              color: AyurezeTheme.shadow.withOpacity(0.06),
              blurRadius: 5,
              spreadRadius: 0)
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: matchingDropdownItem(items, value),
          isExpanded: true,
          icon: AppIcon(AppIcons.keyboardArrowDown,
              color: AyurezeTheme.textSecondary),
          hint: Text(_t(ScreenStrings.rgSelect),
              style:
                  TextStyle(fontSize: 14, color: AyurezeTheme.textSecondary)),
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(_optionLabel(item),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildTextField(
      String label, TextEditingController controller, IconData icon,
      {bool isNumber = false,
      int maxLines = 1,
      bool isReadOnly = false,
      VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel(label),
          TextFormField(
            controller: controller,
            maxLines: maxLines,
            readOnly: isReadOnly,
            onTap: onTap,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AyurezeTheme.textPrimary),
            decoration: InputDecoration(
              prefixIcon:
                  AppIcon(icon, color: AyurezeTheme.textSecondary, size: 20),
              filled: true,
              fillColor: AyurezeTheme.surface,
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide:
                      BorderSide(color: AyurezeTheme.border.withOpacity(0.6))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                      color: AyurezeTheme.healingGreen100, width: 1.5)),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: AyurezeTheme.remoteRed50)),
            ),
            validator: (value) => value == null || value.isEmpty
                ? _t(ScreenStrings.rgRequired)
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dobController.text.isNotEmpty
          ? DateFormat('dd-MM-yyyy').parse(_dobController.text)
          : DateTime.now().subtract(const Duration(days: 365 * 25)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dobController.text = DateFormat('dd-MM-yyyy').format(picked);
      });
    }
  }

  Widget _buildPersonalSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AyurezeTheme.healingGreen10,
        borderRadius: BorderRadius.circular(15),
        border:
            Border.all(color: AyurezeTheme.healingGreen50.withOpacity(0.35)),
      ),
      child: Column(
        children: [
          _buildSummaryRow(AppIcons.person, _t(ScreenStrings.rgName),
              _nameController.text),
          const Divider(height: 20),
          _buildSummaryRow(AppIcons.email, _t(ScreenStrings.rgEmailShort),
              _emailController.text),
          const Divider(height: 20),
          _buildSummaryRow(AppIcons.cake, _t(ScreenStrings.rgDobShort),
              _dobController.text),
          const Divider(height: 20),
          _buildSummaryRow(
              AppIcons.wc,
              _t(ScreenStrings.rgGender),
              _genderSelect == null
                  ? _t(ScreenStrings.rgNotSelected)
                  : _optionLabel(_genderSelect!)),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String label, String value) {
    return Row(
      children: [
        AppIcon(icon, size: 18, color: AyurezeTheme.healingGreen100),
        const SizedBox(width: 12),
        Text("$label: ",
            style: TextStyle(color: AyurezeTheme.textSecondary, fontSize: 13)),
        // A long value (an email) wraps inside the card instead of running
        // past the screen edge (phone check, 30 Dec).
        Expanded(
          child: Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ),
      ],
    );
  }
}
