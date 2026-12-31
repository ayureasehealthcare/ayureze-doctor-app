import 'package:doctro/constant/desk_strings.dart';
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

import '../../model/UpdateProfile.dart';
import '../../model/doctor_profile.dart';
import '../../model/setting.dart';
import '../../retrofit/api_header.dart';
import '../../retrofit/network_api.dart';
import 'ChangePassword.dart';
import 'changeLanguage.dart';
import 'legal_page.dart';

class SettingScreen extends StatefulWidget {
  /// Sends the patient video-call setting (1 on, 0 off) and says whether
  /// the server took it. Tests pass a fake; null uses the server.
  final Future<bool> Function(int value)? videoCallUpdater;

  /// Loads the current setting (null: unknown). Tests pass a fake.
  final Future<bool?> Function()? videoCallLoader;

  /// Loads the server's privacy policy and terms HTML (null: couldn't).
  /// Tests pass a fake; null uses `GET setting`.
  final Future<LegalTexts?> Function()? legalLoader;

  /// Draws a legal page's HTML; null uses the in-app web view. Tests pass
  /// a fake (web views don't run in widget tests).
  final Widget Function(String html)? legalHtmlView;

  const SettingScreen({
    super.key,
    this.videoCallUpdater,
    this.videoCallLoader,
    this.legalLoader,
    this.legalHtmlView,
  });

  @override
  _SettingScreenState createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  bool isCallEnable = false;
  bool isDarkMode = false;
  bool isNotificationEnabled = true;

  /// What the server published; rows for pages it didn't send stay hidden.
  LegalTexts? _legal;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadVideoCalls();
    _loadLegal();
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
                  icon: AppIcons.darkMode,
                  title: getTranslated(
                    context,
                    AppString.settings_dark_mode,
                  ).toString(),
                  value: isDarkMode,
                  tone: IconTone.neutral,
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
                  tone: IconTone.chat,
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
                  tone: IconTone.therapy,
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
                  tone: IconTone.chat,
                  switchKey: const ValueKey('settings-video-call'),
                  onChanged: _setVideoCalls,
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
                  tone: IconTone.neutral,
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
                  tone: IconTone.chat,
                  onTap: _contactSupport,
                ),
                // Only pages the server published (admin panel HTML); the
                // app has no policy text of its own.
                if (_legal?.hasPrivacyPolicy ?? false)
                  _buildNavigationItem(
                    icon: AppIcons.privacyTip,
                    title: getTranslated(
                      context,
                      AppString.settings_privacy_policy,
                    ).toString(),
                    tone: IconTone.neutral,
                    rowKey: const ValueKey('settings-privacy-policy'),
                    onTap: () => _openLegal(
                      AppString.settings_privacy_policy,
                      (t) => t?.privacyPolicy,
                    ),
                  ),
                if (_legal?.hasTerms ?? false)
                  _buildNavigationItem(
                    icon: AppIcons.description,
                    title: getTranslated(
                      context,
                      AppString.settings_terms_conditions,
                    ).toString(),
                    tone: IconTone.records,
                    rowKey: const ValueKey('settings-terms'),
                    onTap: () => _openLegal(
                      AppString.settings_terms_conditions,
                      (t) => t?.termsAndConditions,
                    ),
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
            style: TextStyle(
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
    required IconTone tone,
    required ValueChanged<bool> onChanged,
    Key? switchKey,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: OslerTooltip(
        message: title,
        child: IconTile(icon, tone: tone),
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
        key: switchKey,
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
    required IconTone tone,
    required VoidCallback onTap,
    Key? rowKey,
  }) {
    return ListTile(
      key: rowKey,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: OslerTooltip(
        message: title,
        child: IconTile(icon, tone: tone),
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

  Future<void> _loadLegal() async {
    LegalTexts? legal;
    try {
      legal = await (widget.legalLoader ?? _fetchLegal)();
    } catch (_) {
      legal = null;
    }
    if (legal != null && mounted) setState(() => _legal = legal);
  }

  /// Opens one legal page; it fetches the text again so it is current and
  /// can offer Retry when offline.
  void _openLegal(String titleKey, String? Function(LegalTexts?) pick) {
    final loader = widget.legalLoader ?? _fetchLegal;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LegalPage(
          title: getTranslated(context, titleKey).toString(),
          loader: () async => pick(await loader()),
          htmlView: widget.legalHtmlView,
          initial: pick(_legal),
        ),
      ),
    );
  }

  Future<LegalTexts?> _fetchLegal() async {
    try {
      final Setting response =
          await RestClient(await RetroApi().dioData(context)).settingRequest();
      final d = response.data;
      if (d == null) return null;
      return LegalTexts(
        privacyPolicy: d.privacyPolicy,
        termsAndConditions: d.termsAndConditions,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadVideoCalls() async {
    final on = await (widget.videoCallLoader ?? _fetchVideoCalls)();
    if (on != null && mounted) setState(() => isCallEnable = on);
  }

  /// Flips the switch at once, then puts it back with an error when the
  /// server didn't take the change, so it never shows a setting that
  /// isn't saved.
  bool _videoCallBusy = false;
  Future<void> _setVideoCalls(bool val) async {
    if (_videoCallBusy) return;
    final before = isCallEnable;
    setState(() {
      isCallEnable = val;
      _videoCallBusy = true;
    });
    final ok = await (widget.videoCallUpdater ?? _sendVideoCalls)(val ? 1 : 0);
    if (!mounted) return;
    setState(() {
      _videoCallBusy = false;
      if (!ok) isCallEnable = before;
    });
    if (!ok) {
      OslerToast.error(
          context, DeskStrings.of(context)(DeskStrings.stVideoFailed));
    }
  }

  Future<bool?> _fetchVideoCalls() async {
    try {
      final DoctorProfile response =
          await RestClient(await RetroApi().dioData(context)).doctorProfile();
      final v = response.data?.patientVCall;
      return v == null ? null : v == 1;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _sendVideoCalls(int value) async {
    try {
      final UpdateProfile response =
          await RestClient(await RetroApi().dioData(context))
              .updatePatientVcallRequest({"patient_vcall": value});
      if (response.success != true) return false;
      if (mounted && (response.msg ?? '').isNotEmpty) {
        OslerToast.success(context, response.msg!);
      }
      return true;
    } catch (_) {
      return false;
    }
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
