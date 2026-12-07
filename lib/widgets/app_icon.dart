import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The AyurEze line icon set (assets/icons/ayureze, made by
/// tools/ayureze_icons/gen_icons.py): 24 px grid, 2 px padding, 1.75 px
/// rounded strokes, single colour (tinted here, so light and dark both
/// work). Each icon has an outline file and a `_filled` file (the same
/// strokes over a 30 % body) for selected states. The same set as the
/// patient app (Patientapp DESIGN.md §6); keep the two copies in step.
enum AyurIcon {
  home,
  myCare,
  swastu,
  medicines,
  reminder,
  appointment,
  doctor,
  videoCall,
  therapy,
  programme,
  cart,
  records,
  family,
  settings,
  notifications,
  search,
  add,
  back,
  close,
  check,
  warning,
  emergency,
  profile,
  centre;

  /// The file name: `myCare` -> `my_care`.
  String get file =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}

/// Where an AyurEze icon's picture is.
String ayurIconAsset(AyurIcon icon, {bool filled = false}) =>
    'assets/icons/ayureze/${icon.file}${filled ? '_filled' : ''}.svg';

/// One AyurEze icon. Size and colour default to the surrounding
/// [IconTheme], like [Icon]. [filled] picks the selected (duotone) variant.
class AyurIconView extends StatelessWidget {
  final AyurIcon icon;
  final double? size;
  final Color? color;
  final bool filled;
  final String? semanticLabel;

  const AyurIconView(this.icon,
      {super.key,
      this.size,
      this.color,
      this.filled = false,
      this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? const Color(0xFF000000);
    final picture = SizedBox(
      key: ValueKey('ayur-${icon.file}${filled ? '-filled' : ''}'),
      width: s,
      height: s,
      // Like [Icon]: when the parent forces a bigger box (an InkWell
      // filling a button, say) the picture stays at its size in the middle
      // instead of stretching to fill it.
      child: Center(
        child: SvgPicture.asset(ayurIconAsset(icon, filled: filled),
            width: s,
            height: s,
            fit: BoxFit.contain,
            colorFilter: ColorFilter.mode(c, BlendMode.srcIn)),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: picture)
        : Semantics(label: semanticLabel, image: true, child: picture);
  }
}

/// Drop-in for [Icon]: the AyurEze icon standing for [icon] when there is
/// one ([ayurIconFor]), else the Material Rounded icon itself.
class AppIcon extends StatelessWidget {
  final IconData icon;
  final double? size;
  final Color? color;
  final bool filled;
  final String? semanticLabel;

  const AppIcon(this.icon,
      {super.key,
      this.size,
      this.color,
      this.filled = false,
      this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final ayur = ayurIconFor(icon);
    if (ayur == null) {
      return Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
    }
    return AyurIconView(ayur,
        size: size, color: color, filled: filled, semanticLabel: semanticLabel);
  }
}

/// The AyurEze icon that stands for a Material icon, when there is one.
AyurIcon? ayurIconFor(IconData icon) => _ayurFor[icon];

final Map<IconData, AyurIcon> _ayurFor = {
  for (final i in [Icons.home_rounded, Icons.home_outlined]) i: AyurIcon.home,
  for (final i in [
    Icons.favorite_outline_rounded,
    Icons.volunteer_activism_rounded,
  ])
    i: AyurIcon.myCare,
  for (final i in [
    Icons.chat_rounded,
    Icons.chat_bubble_outline_rounded,
    Icons.chat_bubble_rounded,
    Icons.forum_rounded,
  ])
    i: AyurIcon.swastu,
  for (final i in [
    Icons.medication_rounded,
    Icons.medication_liquid_rounded,
    Icons.local_pharmacy_rounded,
  ])
    i: AyurIcon.medicines,
  for (final i in [Icons.alarm_rounded, Icons.schedule_rounded])
    i: AyurIcon.reminder,
  for (final i in [
    Icons.calendar_month_rounded,
    Icons.event_available_rounded,
    Icons.event_rounded,
    Icons.calendar_today_rounded,
  ])
    i: AyurIcon.appointment,
  for (final i in [
    Icons.medical_services_rounded,
    Icons.local_hospital_rounded,
  ])
    i: AyurIcon.doctor,
  for (final i in [Icons.videocam_rounded, Icons.video_call_rounded])
    i: AyurIcon.videoCall,
  for (final i in [Icons.spa_rounded, Icons.self_improvement_rounded])
    i: AyurIcon.therapy,
  for (final i in [Icons.flag_rounded, Icons.timeline_rounded])
    i: AyurIcon.programme,
  for (final i in [
    Icons.shopping_cart_rounded,
    Icons.shopping_bag_rounded,
    Icons.shopping_basket_rounded,
  ])
    i: AyurIcon.cart,
  for (final i in [
    Icons.folder_rounded,
    Icons.folder_open_rounded,
    Icons.description_rounded,
  ])
    i: AyurIcon.records,
  for (final i in [
    Icons.family_restroom_rounded,
    Icons.people_rounded,
    Icons.people_alt_rounded,
  ])
    i: AyurIcon.family,
  for (final i in [Icons.settings_rounded, Icons.tune_rounded])
    i: AyurIcon.settings,
  for (final i in [
    Icons.notifications_rounded,
    Icons.notifications_none_rounded,
    Icons.notifications_active_rounded,
  ])
    i: AyurIcon.notifications,
  Icons.search_rounded: AyurIcon.search,
  Icons.add_rounded: AyurIcon.add,
  for (final i in [Icons.arrow_back_rounded, Icons.arrow_back_ios_new_rounded])
    i: AyurIcon.back,
  Icons.close_rounded: AyurIcon.close,
  for (final i in [Icons.check_rounded, Icons.check_circle_rounded])
    i: AyurIcon.check,
  Icons.warning_amber_rounded: AyurIcon.warning,
  Icons.emergency_rounded: AyurIcon.emergency,
  for (final i in [Icons.person_outline_rounded, Icons.person_rounded])
    i: AyurIcon.profile,
  for (final i in [
    Icons.storefront_rounded,
    Icons.store_rounded,
    Icons.business_rounded,
  ])
    i: AyurIcon.centre,
};
