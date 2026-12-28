import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/helpers/account_deletion.dart';
import 'package:doctro/services/gate_token.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/theme/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/osler_modal.dart';
import 'package:doctro/widgets/osler_alert.dart';
import 'package:doctro/widgets/osler_card.dart';
import 'package:doctro/widgets/osler_tooltip.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../model/UpdateProfile.dart';
import '../../model/doctor_profile.dart';
import '../../retrofit/api_header.dart';
import '../../retrofit/base_model.dart';
import '../../retrofit/network_api.dart';
import '../../retrofit/server_error.dart';
import 'ChangePassword.dart';
import 'changeLanguage.dart';

/// Show the Privacy policy and Terms rows. Off: no published policy or
/// terms URL is known to the app yet. Turn on once the pages exist and the
/// rows open them.
const bool kShowLegalLinks = false;

class SettingScreen extends StatefulWidget {
  @override
  _SettingScreenState createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  bool isCallEnable = false;
  bool isDarkMode = false;
  bool isNotificationEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    doctorProfile();
  }

  void _loadSettings() {
    setState(() {
      isDarkMode = AppLook.dark;
      isNotificationEnabled = SharedPreferenceHelper.notificationsEnabled();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: AppIcon(
            AppIcons.back,
            color: AyurezeTheme.forestDeep,
            size: 20,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          getTranslated(context, AppString.drawer_setting).toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: AyurezeTheme.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeroCard(),
            const SizedBox(height: 18),
            _buildSection(
              title: getTranslated(context, AppString.settings_appearance)
                  .toString(),
              items: [
                _buildToggleItem(
                  icon: AppIcons.settings,
                  title: getTranslated(
                    context,
                    AppString.settings_dark_mode,
                  ).toString(),
                  value: isDarkMode,
                  color: AppLook.adapt(const Color(0xFF7E8D9B)),
                  onChanged: (val) async {
                    setState(() => isDarkMode = val);
                    // Use ThemeProvider for instant theme change
                    await context.read<ThemeProvider>().setDarkMode(val);
                    if (!context.mounted) return;
                    OslerToast.success(
                        context,
                        ScreenStrings.of(context)(val
                            ? ScreenStrings.stDarkOn
                            : ScreenStrings.stDarkOff));
                  },
                ),
                _buildNavigationItem(
                  icon: AppIcons.language2,
                  title: getTranslated(
                    context,
                    AppString.drawer_change_language,
                  ).toString(),
                  color: AppLook.adapt(const Color(0xFFE0B65A)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ChangeLanguage()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildSection(
              title: getTranslated(
                context,
                AppString.settings_notifications_section,
              ).toString(),
              items: [
                _buildToggleItem(
                  icon: AppIcons.notifications,
                  title: getTranslated(
                    context,
                    AppString.settings_push_notifications,
                  ).toString(),
                  value: isNotificationEnabled,
                  color: AppLook.adapt(const Color(0xFFE37C61)),
                  onChanged: (val) {
                    setState(() => isNotificationEnabled = val);
                    SharedPreferenceHelper.setBoolean(
                      Preferences.is_notification_enabled,
                      val,
                    );
                  },
                ),
                _buildToggleItem(
                  icon: AppIcons.videoCall,
                  title:
                      getTranslated(context, AppString.video_call).toString(),
                  subtitle: getTranslated(
                    context,
                    AppString.settings_video_call_desc,
                  ).toString(),
                  value: isCallEnable,
                  color: AppLook.adapt(const Color(0xFF84A98C)),
                  onChanged: (val) {
                    setState(() => isCallEnable = val);
                    updateVCall(val ? 1 : 0);
                  },
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildSection(
              title: getTranslated(
                context,
                AppString.settings_security_section,
              ).toString(),
              items: [
                _buildNavigationItem(
                  icon: AppIcons.password,
                  title: getTranslated(
                    context,
                    AppString.drawer_change_password,
                  ).toString(),
                  color: AppLook.adapt(const Color(0xFF5B7F6A)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => ChangePassword()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _buildSection(
              title: getTranslated(
                context,
                AppString.settings_support_section,
              ).toString(),
              items: [
                _buildNavigationItem(
                  icon: AppIcons.supportAgent,
                  title: ScreenStrings.of(context)(ScreenStrings.stContact),
                  color: AppLook.adapt(const Color(0xFF7AA6D8)),
                  onTap: _contactSupport,
                ),
                // Hidden until real policy pages exist (see
                // [kShowLegalLinks]): a row that opens nothing misleads.
                if (kShowLegalLinks)
                  _buildNavigationItem(
                    icon: AppIcons.privacyTip,
                    title: getTranslated(
                      context,
                      AppString.settings_privacy_policy,
                    ).toString(),
                    color: AppLook.adapt(const Color(0xFF84A98C)),
                    onTap: () {},
                  ),
                if (kShowLegalLinks)
                  _buildNavigationItem(
                    icon: AppIcons.description,
                    title: getTranslated(
                      context,
                      AppString.settings_terms_conditions,
                    ).toString(),
                    color: AppLook.adapt(const Color(0xFF9A8F6A)),
                    onTap: () {},
                  ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _showDeleteAccountDialog,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AyurezeTheme.danger,
                  side: BorderSide(color: AyurezeTheme.danger),
                ),
                child: Text(
                  getTranslated(context, AppString.settings_delete_account)
                      .toString(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard() {
    final t = ScreenStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AyurezeTheme.heroDecoration(),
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
              t(ScreenStrings.stChip),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t(ScreenStrings.stHeadline),
            style: const TextStyle(
              fontFamily: AyurezeTheme.fontSerif,
              color: Colors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(ScreenStrings.stLead),
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AyurezeTheme.textSecondary,
              letterSpacing: 1.1,
            ),
          ),
        ),
        Container(
          decoration: AyurezeTheme.panelDecoration(),
          child: Column(
            children: List.generate(items.length, (index) {
              return Column(
                children: [
                  items[index],
                  if (index != items.length - 1)
                    Divider(
                      height: 1,
                      indent: 68,
                      endIndent: 18,
                      color: AyurezeTheme.border,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildToggleItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required Color color,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: OslerTooltip(
        message: title,
        child: _iconBadge(icon, color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AyurezeTheme.textPrimary,
        ),
      ),
      subtitle: subtitle != null
          ? Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AyurezeTheme.textSecondary,
                ),
              ),
            )
          : null,
      trailing: Switch.adaptive(
        value: value,
        activeColor: AyurezeTheme.forestDeep,
        activeTrackColor: AyurezeTheme.healingGreen50,
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildNavigationItem({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: OslerTooltip(
        message: title,
        child: _iconBadge(icon, color),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AyurezeTheme.textPrimary,
        ),
      ),
      trailing: AppIcon(
        AppIcons.chevronRight,
        size: 21,
        color: AyurezeTheme.textSecondary,
      ),
    );
  }

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: AppIcon(icon, color: color, size: 22),
    );
  }

  /// Doctor accounts are closed by the AyurEze team, not by the patient
  /// `delete-account` endpoint (see [DoctorAccountDeletion]). The doctor types
  /// DELETE exactly, then the request goes to the team (email as fallback).
  void _showDeleteAccountDialog() {
    final t = ScreenStrings.of(context);
    OslerModal.show(
      context: context,
      title: t(ScreenStrings.stDelReqTitle),
      message: t(ScreenStrings.stDelReqBody),
      content: _DeletionRequestForm(onSend: _sendDeletionRequest),
      primaryText: t(ScreenStrings.stCancel),
      isDanger: true,
    );
  }

  /// Files the deletion request with the gate (staff run it from the admin
  /// console); when that isn't possible, opens the request email instead.
  /// Nothing is deleted here and the doctor stays signed in.
  Future<void> _sendDeletionRequest() async {
    final t = ScreenStrings.of(context);
    final filed = await DoctorAccountDeletion.fileWithGate(await gateToken());
    if (!mounted) return;
    if (filed == DeletionRequestResult.filed) {
      OslerToast.success(context, t(ScreenStrings.stDelReqFiled));
      return;
    }
    String? pref(String key) {
      final v = SharedPreferenceHelper.getString(key);
      return v == 'N_A' ? null : v;
    }

    final uri = DoctorAccountDeletion.requestEmail(
      name: pref(Preferences.name),
      email: pref(Preferences.email),
      phone: pref(Preferences.phone_no),
    );
    bool opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (opened) {
      OslerToast.success(context, t(ScreenStrings.stDelReqOpened));
    } else {
      OslerToast.error(context, t(ScreenStrings.stDelReqNoMail));
    }
  }

  /// Opens an email to support@ayureze.in; with no mail app, says where
  /// to write instead.
  Future<void> _contactSupport() async {
    bool opened = false;
    try {
      opened = await launchUrl(DoctorAccountDeletion.supportRequest(),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted || opened) return;
    OslerToast.info(
        context, ScreenStrings.of(context)(ScreenStrings.stContactNoMail));
  }

  Future<BaseModel<DoctorProfile>> doctorProfile() async {
    DoctorProfile response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();
      if (response.data?.patientVCall != null) {
        setState(() => isCallEnable = response.data?.patientVCall == 1);
      }
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<UpdateProfile>> updateVCall(vCallData) async {
    UpdateProfile response;
    Map<String, dynamic> body = {"patient_vcall": vCallData};
    try {
      response = await RestClient(await RetroApi().dioData(context))
          .updatePatientVcallRequest(body);
      if (response.success == true) {
        OslerToast.success(context, response.msg!);
      }
    } catch (error) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }
}

/// The typed confirmation for a deletion request: the send button stays
/// disabled until the doctor has typed DELETE exactly.
class _DeletionRequestForm extends StatefulWidget {
  const _DeletionRequestForm({required this.onSend});

  final Future<void> Function() onSend;

  @override
  State<_DeletionRequestForm> createState() => _DeletionRequestFormState();
}

class _DeletionRequestFormState extends State<_DeletionRequestForm> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = ScreenStrings.of(context);
    final ok = DoctorAccountDeletion.confirmed(_typed.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('delete_request_confirm'),
          controller: _typed,
          autocorrect: false,
          enableSuggestions: false,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: t(ScreenStrings.stDelReqHint)),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('delete_request_send'),
          style: FilledButton.styleFrom(backgroundColor: AyurezeTheme.danger),
          onPressed: ok
              ? () async {
                  Navigator.of(context).pop();
                  await widget.onSend();
                }
              : null,
          child: Text(t(ScreenStrings.stDelReqSend)),
        ),
      ],
    );
  }
}
