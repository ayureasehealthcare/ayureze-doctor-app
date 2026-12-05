import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';

class AppIcons {
  // Getters, so they follow light/dark when it changes. Deep green is a
  // text/icon colour here, so it gets a pale green in dark (adapt() keeps
  // deep greens, which suits fills, not icons).
  static Color get iconPrimary =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  static Color get iconSecondary =>
      AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
  static Color get iconAccent =>
      AppLook.pick(const Color(0xFF2F7A53), const Color(0xFF7CC4A0));

  static IconData get home => Icons.home_rounded;
  static IconData get homeFilled => Icons.home_rounded;

  static IconData get calendar => Icons.calendar_month_rounded;
  static IconData get calendarFilled => Icons.calendar_month_rounded;

  static IconData get chat => Icons.chat_bubble_rounded;
  static IconData get chatFilled => Icons.chat_bubble_rounded;

  static IconData get profile => Icons.person_rounded;
  static IconData get profileFilled => Icons.person_rounded;

  static IconData get settings => Icons.settings_rounded;
  static IconData get settingsFilled => Icons.settings_rounded;

  static IconData get notifications => Icons.notifications_rounded;
  static IconData get notificationsFilled => Icons.notifications_rounded;

  static IconData get search => Icons.search_rounded;

  static IconData get menu => Icons.menu_rounded;

  static IconData get back => Icons.arrow_back_ios_new_rounded;

  static IconData get forward => Icons.chevron_right_rounded;

  static IconData get add => Icons.add_circle_rounded;
  static IconData get addFilled => Icons.add_circle_rounded;

  static IconData get edit => Icons.edit_rounded;

  static IconData get delete => Icons.delete_rounded;

  static IconData get call => Icons.call_rounded;
  static IconData get callEnd => Icons.call_end_rounded;

  static IconData get mic => Icons.mic_rounded;

  static IconData get micOff => Icons.mic_off_rounded;

  static IconData get videoCall => Icons.videocam_rounded;
  static IconData get videoCallOff => Icons.videocam_off_rounded;

  static IconData get camera => Icons.camera_alt_rounded;

  static IconData get photo => Icons.photo_library_rounded;

  static IconData get medical => Icons.medical_services_rounded;

  static IconData get prescription => Icons.description_rounded;

  static IconData get patient => Icons.people_rounded;

  static IconData get appointment => Icons.event_rounded;

  static IconData get payment => Icons.payment_rounded;

  static IconData get subscription => Icons.card_membership_rounded;

  static IconData get language => Icons.language_rounded;

  static IconData get password => Icons.lock_rounded;

  static IconData get logout => Icons.logout_rounded;

  static IconData get check => Icons.check_circle_rounded;

  static IconData get warning => Icons.warning_amber_rounded;

  static IconData get error => Icons.error_rounded;

  static IconData get info => Icons.info_rounded;

  static IconData get time => Icons.access_time_rounded;

  static IconData get date => Icons.calendar_today_rounded;

  static IconData get send => Icons.send_rounded;

  static IconData get attach => Icons.attach_file_rounded;

  static IconData get document => Icons.insert_drive_file_rounded;

  static IconData get folder => Icons.folder_rounded;

  static IconData get star => Icons.star_rounded;
  static IconData get starFilled => Icons.star_rounded;

  static IconData get filter => Icons.filter_list_rounded;

  static IconData get more => Icons.more_vert_rounded;

  static IconData get close => Icons.close_rounded;

  static IconData get visibility => Icons.visibility_rounded;
  static IconData get visibilityOff => Icons.visibility_off_rounded;

  static IconData get email => Icons.email_rounded;

  static IconData get phone => Icons.phone_rounded;

  static IconData get location => Icons.location_on_rounded;

  static IconData get doctor => Icons.local_hospital_rounded;

  static IconData get hospital => Icons.business_rounded;

  static IconData get wallet => Icons.account_balance_wallet_rounded;

  static IconData get share => Icons.share_rounded;

  static IconData get download => Icons.download_rounded;

  static IconData get upload => Icons.cloud_upload_rounded;

  static IconData get image => Icons.image_rounded;

  static IconData get help => Icons.help_rounded;

  static IconData get privacy => Icons.privacy_tip_rounded;

  static IconData get terms => Icons.article_rounded;

  static IconData get about => Icons.info_rounded;

  static IconData get shield => Icons.shield_rounded;

  static IconData get verified => Icons.verified_rounded;

  static IconData get clock => Icons.schedule_rounded;

  static IconData get mail => Icons.mail_rounded;

  static IconData get sms => Icons.sms_rounded;

  static IconData get wifi => Icons.wifi_rounded;

  static IconData get refresh => Icons.refresh_rounded;

  static IconData get list => Icons.list_rounded;

  static IconData get grid => Icons.grid_view_rounded;

  static IconData get analytics => Icons.analytics_rounded;

  static IconData get language2 => Icons.translate_rounded;
}
