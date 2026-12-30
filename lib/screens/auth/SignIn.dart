import 'package:doctro/constant/desk_strings.dart';
import 'dart:core';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/core_auth.dart';
import 'dart:io' show Platform;

import 'package:dio/dio.dart';
import 'package:doctro/chat/providers/auth_provider.dart' as chat;
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/common_function.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/login.dart';
import 'package:doctro/model/otp_verify.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/screens/auth/signup.dart';
import 'package:doctro/screens/auth/forgotpassword.dart';
import 'package:doctro/screens/auth/sign_up_prompts.dart';
import 'package:doctro/screens/auth/phoneverification.dart';
import 'package:doctro/screens/home%20page/login_home.dart';
import 'package:doctro/model/setting.dart';
import 'package:doctro/services/doctor_google_sign_in.dart';
import 'package:doctro/services/supabase_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
import 'package:doctro/widgets/osler_button.dart';
import 'package:doctro/widgets/osler_input.dart';
import 'package:doctro/widgets/osler_alert.dart';
import 'package:doctro/widgets/osler_tooltip.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:doctro/utils/email_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/helpers/doctor_identity.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';

class SignIn extends StatefulWidget {
  @override
  _SignInState createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  late double width;
  late double height;

  final GlobalKey<FormState> _formkey = GlobalKey<FormState>();

  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();

  bool _isHidden = true;
  // After the first Sign In tap, errors update as the doctor types, so a
  // corrected email clears its message at once.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  String? deviceToken;

  late chat.AuthProvider authProvider;

  int? verify;

  String messageImage = '';
  String messageName = '';
  String messageId = '';
  String token = '';
  String userToken = '';

  @override
  void initState() {
    super.initState();
    if (Platform.isAndroid) {
      SharedPreferenceHelper.setString(Preferences.device_platform, "Android");
    }
    settingRequest();
    getToken();
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> getToken() async {
    try {
      String? token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        SharedPreferenceHelper.setString(Preferences.messageToken, token);
      }
    } catch (e) {
      debugPrint("Error getting FCM token: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    authProvider = Provider.of<chat.AuthProvider>(context);

    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        // Scrolled content stops below the status bar (TestMu UI check U3).
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            child: Form(
              key: _formkey,
              autovalidateMode: _autovalidate,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: height - 52),
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: AyurezeTheme.heroDecoration(lively: LivelyBlock.indigo),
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
                              DeskStrings.of(context)(DeskStrings.siChip),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(height: 18),
                          LayoutBuilder(builder: (context, box) {
                            final heading = getTranslated(
                                    context, AppString.login_heading)
                                .toString();
                            final headingStyle = TextStyle(
                                fontFamily: AyurezeTheme.fontSerif,
                                fontSize: 32,
                                height: 1.1,
                                fontWeight: FontWeight.w500,
                                color: Colors.white);
                            final word = signInLongestWordWidth(
                                heading,
                                DefaultTextStyle.of(context)
                                    .style
                                    .merge(headingStyle),
                                MediaQuery.textScalerOf(context));
                            // Decorative: the photo stays only while the
                            // heading's longest word fits beside it.
                            final photo = MediaQuery.textScalerOf(context)
                                        .scale(1) <=
                                    1.3 &&
                                word <= box.maxWidth - 116;
                            final words = Text(heading, style: headingStyle);
                            return Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // A word never breaks in two; at the
                                      // largest sizes the heading shrinks.
                                      word <= box.maxWidth
                                          ? words
                                          : FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: words),
                                      const SizedBox(height: 10),
                                      Text(
                                        DeskStrings.of(context)(
                                            DeskStrings.siLead),
                                        style: TextStyle(
                                            fontSize: 14,
                                            height: 1.4,
                                            color: Colors.white
                                                .withOpacity(0.92)),
                                      ),
                                    ],
                                  ),
                                ),
                                if (photo) ...[
                                  const SizedBox(width: 16),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: Image.asset(
                                      "assets/images/confident-doctor-half.png",
                                      height: 150,
                                      width: 100,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      decoration: AyurezeTheme.panelDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            getTranslated(
                                    context, AppString.login_to_your_account)
                                .toString(),
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AyurezeTheme.textSecondary),
                          ),
                          const SizedBox(height: 18),
                          OslerInput(
                            label: getTranslated(
                                    context, AppString.login_email_hint)
                                .toString(),
                            hint: "example@email.com",
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            prefixIcon: AppIcon(AppIcons.alternateEmail,
                                size: 20, color: AyurezeTheme.healingGreen100),
                            validator: (String? value) {
                              if (value!.trim().isEmpty) {
                                return getTranslated(
                                        context, AppString.please_enter_email)
                                    .toString();
                              }
                              if (!isValidEmail(value)) {
                                return getTranslated(context,
                                        AppString.please_enter_valid_email)
                                    .toString();
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          OslerInput(
                            label: getTranslated(
                                    context, AppString.login_password_hint)
                                .toString(),
                            hint: "••••••••",
                            controller: password,
                            isPassword: _isHidden,
                            prefixIcon: AppIcon(AppIcons.lockOutline,
                                size: 20, color: AyurezeTheme.healingGreen100),
                            suffixIcon: IconButton(
                              tooltip: _isHidden
                                  ? tr(context, 'a11y_show_password', 'Show password')
                                  : tr(context, 'a11y_hide_password', 'Hide password'),
                              icon: AppIcon(
                                  _isHidden
                                      ? AppIcons.visibilityOff
                                      : AppIcons.visibility,
                                  size: 20,
                                  color: AyurezeTheme.healingGreen100),
                              onPressed: () =>
                                  setState(() => _isHidden = !_isHidden),
                            ),
                            validator: (String? value) {
                              if (value!.isEmpty) {
                                return getTranslated(context,
                                        AppString.please_enter_password)
                                    .toString();
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => Navigator.pushNamed(
                                  context, 'ForgotPasswordScreen'),
                              child: Text(
                                getTranslated(context,
                                        AppString.login_forgot_password)
                                    .toString(),
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AyurezeTheme.healingGreen100),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          OslerButton(
                            text: getTranslated(context, AppString.login_button)
                                .toString(),
                            onPressed: () {
                              // Close the keyboard so it can't hide the result.
                              FocusManager.instance.primaryFocus?.unfocus();
                              if (_formkey.currentState!.validate()) {
                                _signIn();
                              } else if (_autovalidate ==
                                  AutovalidateMode.disabled) {
                                setState(() => _autovalidate =
                                    AutovalidateMode.onUserInteraction);
                              }
                            },
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                  child: Divider(
                                      color: AyurezeTheme.textSecondary
                                          .withOpacity(0.1))),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  DeskStrings.of(context)(DeskStrings.siOr),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      // Solid: at half opacity it was 2-3:1.
                                      color: AyurezeTheme.textSecondary),
                                ),
                              ),
                              Expanded(
                                  child: Divider(
                                      color: AyurezeTheme.textSecondary
                                          .withOpacity(0.1))),
                            ],
                          ),
                          const SizedBox(height: 20),
                          // The glass (white) raised button; Google's own
                          // mark stays in its brand colours.
                          ClayButton(
                            label:
                                ScreenStrings.of(context)(ScreenStrings.google),
                            tone: ClayTone.white,
                            expand: true,
                            leading: SvgPicture.string(
                              '<svg viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/><path fill="none" d="M0 0h48v48H0z"/></svg>',
                              height: 18,
                              width: 18,
                            ),
                            onPressed: _handleGoogleSignIn,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: AyurezeTheme.mutedPanelDecoration(),
                      // Wraps under large text instead of running off.
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            getTranslated(
                                    context, AppString.login_dont_have_account)
                                .toString(),
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AyurezeTheme.textSecondary),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, 'signup'),
                            child: Text(
                              getTranslated(context, AppString.login_sign_up)
                                  .toString(),
                              style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AyurezeTheme.forestDeep),
                            ),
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
      ),
    );
  }

  Future<void> _handleGoogleSignIn() async {
    User? user = await authProvider.signInWithGoogle();
    if (user != null) {
      void openSignUp() {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CreateAccount(
              prefillData: {
                "name": user.displayName,
                "email": user.email,
              },
            ),
          ),
        );
      }

      bool loading = false;
      try {
        CommonFunction.onLoading(context);
        loading = true;
        // The server checks the Google sign-in itself; no shared password.
        final idToken = await user.getIdToken();
        final response = await doctorGoogleSignIn(idToken ?? '',
            deviceToken:
                SharedPreferenceHelper.getString(Preferences.messageToken));
        // Store the server's doctor id before the chat record is written.
        await _saveUserData(response);
        await SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
        if (!mounted) return;
        CommonFunction.hideDialog(context);
        loading = false;
        Navigator.pushNamedAndRemoveUntil(
          context,
          'loginHome',
          (route) => false,
        );
      } on DoctorGoogleSignInException catch (e) {
        if (loading && mounted) CommonFunction.hideDialog(context);
        await SharedPreferenceHelper.clearDoctroSession();
        // Doctro refused: don't leave Firebase/Google signed in.
        await authProvider.handleSignOut();
        if (e.reason == DoctorGoogleRefusal.noAccount) {
          // Doctro doesn't know this Google account as a doctor yet.
          openSignUp();
        } else if (mounted) {
          ScaffoldMessenger.of(context).showPolishedSnackBar(SnackBar(
            content: Text(e.message),
            backgroundColor: AyurezeTheme.remoteRed100,
          ));
        }
      } catch (e) {
        if (loading && mounted) CommonFunction.hideDialog(context);
        await SharedPreferenceHelper.clearDoctroSession();
        await authProvider.handleSignOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showPolishedSnackBar(SnackBar(
            content: Text(
                DeskStrings.of(context)(DeskStrings.siOffline)),
            backgroundColor: AyurezeTheme.remoteRed100,
          ));
        }
      }
    } else {
      if (!mounted) return;
      final t = DeskStrings.of(context);
      String errorText = t(DeskStrings.siGoogleFailed);
      if (authProvider.status == chat.Status.authenticateError) {
        errorText = t(DeskStrings.siGoogleError);
      } else if (authProvider.status == chat.Status.authenticateCanceled) {
        errorText = t(DeskStrings.siGoogleCancelled);
      }
      // Show error using OslerAlert in the build context
      if (mounted) {
        ScaffoldMessenger.of(context).showPolishedSnackBar(
          SnackBar(
            content: Text(errorText),
            backgroundColor: AyurezeTheme.remoteRed100,
          ),
        );
      }
    }
  }

  Future<void> _saveUserData(LoginResponse response) async {
    SharedPreferenceHelper.setString(
        Preferences.name, response.data!.name ?? '');
    SharedPreferenceHelper.setString(
      Preferences.phone_no,
      response.data!.phone ?? '',
    );
    SharedPreferenceHelper.setString(
        Preferences.email, response.data!.email ?? '');
    SharedPreferenceHelper.setString(
        Preferences.image, response.data!.image ?? '');
    SharedPreferenceHelper.setInt(
      Preferences.is_filled,
      response.data!.isFilled ?? 0,
    );

    if (response.token != null) {
      SharedPreferenceHelper.setString(
        Preferences.auth_token,
        response.token!,
      );
    }
    if (response.refreshToken != null) {
      SharedPreferenceHelper.setString(
        Preferences.refresh_token,
        response.refreshToken!,
      );
    }
    if (response.expiresIn != null) {
      SharedPreferenceHelper.setInt(
        Preferences.expiresIn,
        int.parse('${response.expiresIn}'),
      );
      SharedPreferenceHelper.setInt(
        'token_saved_at',
        DateTime.now().millisecondsSinceEpoch,
      );
    }
    SharedPreferenceHelper.setString(
      Preferences.chat_profile,
      response.data!.fullImage ?? '',
    );
    SharedPreferenceHelper.setString(
      Preferences.user_name,
      response.data!.name ?? '',
    );
    // The login reply's id is the user id (e.g. 79), not the doctor id
    // (e.g. 27); the doctor id comes from doctor_profile.
    await saveAccountUserId(response.data!.id);
    await refreshDoctorIdFromProfile(() async =>
        RestClient(await RetroApi().dioData(context)).doctorProfile());

    // Writes the chat record with the doctor id saved above.
    await authProvider.handleSignIn();
  }

  /// G6 (core_auth_enabled, read from the gate's auth/config): Firebase
  /// sign-in (an old password account moves once through core), then the
  /// doctor account from astra-payments' doctor-signin. No Laravel login;
  /// the password is never kept. Off: the server's login as before.
  Future<void> _signIn() async {
    if (await CoreAuth.enabled()) {
      if (mounted) await _coreSignIn();
      return;
    }
    if (mounted) callApiForLogin();
  }

  Future<void> _coreSignIn() async {
    CommonFunction.onLoading(context);
    var loading = true;
    void done() {
      if (loading && mounted) CommonFunction.hideDialog(context);
      loading = false;
    }

    try {
      await CoreAuthService().signInWithEmail(email.text, password.text);
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      final response = await doctorGoogleSignIn(idToken ?? '',
          deviceToken:
              SharedPreferenceHelper.getString(Preferences.messageToken),
          path: doctorSignInPath);
      SharedPreferenceHelper.setString(
          Preferences.user_email, email.text.trim());
      await _saveUserData(response);
      await SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
      if (!mounted) return;
      done();
      password.clear();
      Navigator.pushNamedAndRemoveUntil(context, 'loginHome', (route) => false);
    } on CoreAuthException catch (e) {
      done();
      if (mounted) OslerToast.error(context, e.message);
    } on DoctorGoogleSignInException catch (e) {
      // Signed in to Firebase, but not an (approved) doctor account.
      done();
      await SharedPreferenceHelper.clearDoctroSession();
      await authProvider.handleSignOut();
      if (mounted) {
        if (e.reason == DoctorGoogleRefusal.noAccount) {
          // No doctor account uses this sign-in yet: straight to sign-up,
          // the e-mail filled in.
          await showNoDoctorAccountDialog(context, email.text);
        } else {
          OslerToast.error(
              context,
              e.message.isEmpty
                  ? DeskStrings.of(context)(DeskStrings.siNoAccount)
                  : e.message);
        }
      }
    } catch (e) {
      done();
      await SharedPreferenceHelper.clearDoctroSession();
      await authProvider.handleSignOut();
      if (mounted) {
        OslerToast.error(
            context, DeskStrings.of(context)(DeskStrings.siOffline));
      }
    }
  }

  Future<BaseModel<LoginResponse>> callApiForLogin() async {
    Map<String, dynamic> body = {
      "email": email.text.trim(),
      "password": password.text,
      "device_token": SharedPreferenceHelper.getString(Preferences.messageToken)
    };

    SharedPreferenceHelper.setString(Preferences.user_email, email.text.trim());

    LoginResponse response;

    try {
      CommonFunction.onLoading(context);
      response = await RestClient(await RetroApi().dioData(context))
          .loginRequest(body);
      CommonFunction.hideDialog(context);

      if (response.success == true) {
        await _saveUserData(response);
        OslerToast.success(context, response.msg!);

        if (response.data!.verify == 0) {
          final data = OtpData(id: response.data!.id);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PhoneVerificationScreen(data: data),
            ),
          );
        } else {
          SharedPreferenceHelper.setBoolean(Preferences.is_logged_in, true);
          Navigator.pushReplacementNamed(context, 'loginHome');
        }
      } else {
        if (response.data != null && response.data!.verify == 0) {
          final data = OtpData(id: response.data!.id);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PhoneVerificationScreen(data: data),
            ),
          );
        } else {
          OslerToast.error(context, response.msg!);
        }
      }
    } catch (error, stacktrace) {
      CommonFunction.hideDialog(context);
      // The login body is never logged: Laravel's doctor_login can carry the
      // OTP, which must not reach device logs.
      // ServerError.withError below shows the server's message as a toast.
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<Setting>> settingRequest() async {
    Setting response;

    try {
      response =
          await RestClient(await RetroApi2().dioData2()).settingRequest();

      if (SharedPreferenceHelper.getBoolean(Preferences.is_logged_in) == true) {
        // Payment secret keys never stay on the phone (B1/M-8): any kept
        // from an older build are removed.
        SharedPreferenceHelper.forgetPaymentSecrets();

        if (response.data!.currencySymbol != null) {
          SharedPreferenceHelper.setString(
            Preferences.currency_symbol,
            response.data!.currencySymbol!,
          );
        }

        if (response.data!.currencyCode != null) {
          SharedPreferenceHelper.setString(
            Preferences.currency_code,
            response.data!.currencyCode!,
          );
        }

        if (response.data!.doctorAppId != null) {
          setState(() {
            SharedPreferenceHelper.setString(
              Preferences.doctorAppId,
              response.data!.doctorAppId!,
            );
          });
        }
      } else {
        if (response.data!.currencySymbol != null) {
          SharedPreferenceHelper.setString(
            Preferences.currency_symbol,
            response.data!.currencySymbol!,
          );
        }

        if (response.data!.currencyCode != null) {
          SharedPreferenceHelper.setString(
            Preferences.currency_code,
            response.data!.currencyCode!,
          );
        }

        if (response.data!.doctorAppId != null) {
          setState(() {
            SharedPreferenceHelper.setString(
              Preferences.doctorAppId,
              response.data!.doctorAppId!,
            );
          });
        }
      }
    } catch (error) {
      debugPrint("Exception in settingRequest: $error");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}

/// The width of the widest word of [text] drawn in [style] at [scaler].
@visibleForTesting
double signInLongestWordWidth(
    String text, TextStyle style, TextScaler scaler) {
  var widest = 0.0;
  for (final w in text.split(RegExp(r'\s+'))) {
    if (w.isEmpty) continue;
    final tp = TextPainter(
        text: TextSpan(text: w, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1)
      ..layout();
    if (tp.width > widest) widest = tp.width;
    tp.dispose();
  }
  return widest.ceilToDouble();
}
