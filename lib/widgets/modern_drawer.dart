import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/helpers/home_route.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/lively.dart';
import 'package:provider/provider.dart';
import 'package:doctro/chat/providers/auth_provider.dart' as chat;
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/screens/auth/professional_registration_screen.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/app_icon.dart';

class ModernDrawer extends StatelessWidget {
  const ModernDrawer({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final String? dName = SharedPreferenceHelper.getString(Preferences.name);
    final String? dFullImage =
        SharedPreferenceHelper.getString(Preferences.image);
    final String? phone =
        SharedPreferenceHelper.getString(Preferences.phone_no);

    final lively = LivelyUi.on;
    var row = 0;
    // Lively: calm colour blocks down the list, as on the other screens.
    LivelyBlock? nextBlock() => lively ? Lively.cycle(row++) : null;
    final column = Column(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 260),
              width: double.infinity,
              // Lively: a rounded block under the sky, not a full-bleed band.
              margin: lively
                  ? EdgeInsets.fromLTRB(
                      12, MediaQuery.paddingOf(context).top + 12, 12, 0)
                  : null,
              padding: EdgeInsets.only(
                  top: lively ? 22 : 54, left: 22, right: 22, bottom: 22),
              decoration: AyurezeTheme.heroDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0x29000000),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppLook.rim(0.16)),
                    ),
                    child: Text(
                      DeskStrings.of(context)(DeskStrings.dwDesk),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PersonAvatar(
                      name: dName,
                      imageUrl: dFullImage,
                      size: 76,
                      onBlock: true),
                  const SizedBox(height: 16),
                  Text(
                    DeskStrings.doctorDisplayName(
                        dName, DeskStrings.of(context)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontFamily: AyurezeTheme.fontSerif,
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    phone ?? "",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        // 0.74 white was 4.1-4.4:1 on the header.
                        color: Colors.white.withOpacity(0.92), fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  ProfileStatusBadge(
                    filled:
                        SharedPreferenceHelper.getInt(Preferences.is_filled) ==
                            1,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
                children: [
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.home,
                      getTranslated(context, AppString.drawer_home).toString(),
                      () => popToHome(context)),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.appointment,
                      getTranslated(context, AppString.drawer_appointments)
                          .toString(),
                      () => Navigator.popAndPushNamed(
                          context, 'AppointmentHistoryScreen')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.eventBusy,
                      getTranslated(
                              context, AppString.drawer_canceled_appointment)
                          .toString(),
                      () => Navigator.popAndPushNamed(
                          context, 'cancelAppoitmentRoutes')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.payment,
                      getTranslated(context, AppString.drawer_payments)
                          .toString(),
                      () => Navigator.popAndPushNamed(context, 'payment')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.star,
                      getTranslated(context, AppString.drawer_review)
                          .toString(),
                      () => Navigator.popAndPushNamed(
                          context, 'rateAndReviewRoutes')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.notifications,
                      getTranslated(context, AppString.drawer_notification)
                          .toString(),
                      () => Navigator.popAndPushNamed(context, 'notifications'),
                      tone: IconTone.therapy),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.chatBubble,
                      tr(context, AppString.chats, 'Chats'),
                      () => Navigator.popAndPushNamed(context, 'ChatHome'),
                      key: const ValueKey('drawer-messages')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.history,
                      tr(context, AppString.drawer_callHistory, 'Call History'),
                      () => Navigator.popAndPushNamed(
                          context, 'VideoCallHistory'),
                      key: const ValueKey('drawer-call-history'),
                      tone: IconTone.chat),
                  _drawerItem(context, block: nextBlock(), AppIcons.badge,
                      DeskStrings.of(context)(DeskStrings.dwProfileReg), () {
                    Navigator.pop(context);
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) =>
                                ProfessionalRegistrationScreen()));
                  }),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.clock,
                      getTranslated(context, AppString.drawer_schedule_timing)
                          .toString(),
                      () => Navigator.popAndPushNamed(
                          context, 'Schedule Timings')),
                  _drawerItem(
                      context,
                      block: nextBlock(),
                      AppIcons.settings,
                      getTranslated(context, AppString.drawer_setting)
                          .toString(),
                      () => Navigator.popAndPushNamed(context, 'Settings')),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    child: Divider(color: AyurezeTheme.border),
                  ),
                  _drawerItem(
                      context,
                      AppIcons.logout,
                      getTranslated(context, AppString.drawer_logout)
                          .toString(),
                      () => _showLogoutDialog(context),
                      isDestructive: true),
                ],
              ),
            ),
          ],
        );
    return Drawer(
      backgroundColor: lively ? Lively.cream : null,
      child: lively
          ? ClayBackground(child: column)
          : Container(color: AyurezeTheme.canvas, child: column),
    );
  }

  Widget _drawerItem(
      BuildContext context, IconData icon, String label, VoidCallback onTap,
      {bool isDestructive = false,
      Key? key,
      IconTone? tone,
      LivelyBlock? block}) {
    // Lively rows are colour blocks (never red: logout stays a white card
    // with red text). Text and icons take the block's ink (AA or more).
    final b = isDestructive ? null : block;
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: b == null
          ? AyurezeTheme.panelDecoration()
          : BoxDecoration(
              color: b.fill,
              borderRadius: BorderRadius.circular(Lively.radiusTile)),
      child: ListTile(
        leading: b == null
            ? IconTile(icon,
                size: 38,
                iconSize: 20,
                tone: isDestructive ? IconTone.alerts : tone)
            : Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration:
                    BoxDecoration(color: Lively.card, shape: BoxShape.circle),
                child: AppIcon(icon, size: 20, color: Lively.pineInk),
              ),
        title: Text(
          label,
          style: TextStyle(
            color: isDestructive
                ? AyurezeTheme.remoteRed50
                : (b?.ink ?? AyurezeTheme.textPrimary),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        trailing: AppIcon(
          AppIcons.chevronRight,
          size: 21,
          color: isDestructive
              ? AyurezeTheme.remoteRed50.withOpacity(0.7)
              : (b?.ink ?? AyurezeTheme.textSecondary),
        ),
        onTap: onTap,
        dense: true,
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showPolishedDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(getTranslated(context, AppString.drawer_logout).toString()),
        content: Text(
            getTranslated(context, AppString.are_you_sure_logout).toString()),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                  getTranslated(context, AppString.cancel_button).toString())),
          TextButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final authProvider =
                  Provider.of<chat.AuthProvider>(context, listen: false);
              // Sign out of Firebase/Google too, or the next Google sign-in
              // silently reuses this account.
              await authProvider.handleSignOut();
              await SharedPreferenceHelper.clearPref();
              navigator.pushNamedAndRemoveUntil('SignIn', (route) => false);
            },
            child: Text(
                getTranslated(context, AppString.logout_button).toString(),
                style: TextStyle(color: AyurezeTheme.remoteRed50)),
          ),
        ],
      ),
    );
  }
}

/// The drawer header's badge. It used to call every doctor verified, whether
/// they were or not; it now says whether the professional profile is filled
/// in (`is_filled`), which the admin needs before the doctor is listed to
/// patients.
class ProfileStatusBadge extends StatelessWidget {
  const ProfileStatusBadge({super.key, required this.filled});

  final bool filled;

  @override
  Widget build(BuildContext context) {
    final t = ScreenStrings.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: filled
            ? AyurezeTheme.healingGreen10
            : AppLook.adapt(const Color(0xFFFFF1D6)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        t(filled ? ScreenStrings.dwProfileDone : ScreenStrings.dwProfileTodo),
        style: TextStyle(
          color: filled
              ? AyurezeTheme.forestDeep
              : AppLook.pick(const Color(0xFF8A5A00), const Color(0xFFE9B96A)),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
