import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:doctro/constant/app_icons.dart';

export 'package:doctro/constant/app_icons.dart';

/// The AyurEze line icon set (assets/icons/ayureze, made by
/// tools/ayureze_icons/gen_icons.py): 24 px grid, 2 px padding, 1.75 px
/// rounded strokes, single colour (tinted here, so light and dark both
/// work). Each icon has an outline file and a `_filled` file (the same
/// strokes over a 30 % body) for selected states. See DESIGN.md §6.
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
  centre,
  chevronRight,
  chevronDown,
  chevronUp,
  forward,
  minus,
  info,
  help,
  alert,
  checkCircle,
  cancel,
  refresh,
  history,
  receipt,
  leaf,
  moon,
  sun,
  walk,
  shieldCheck,
  send,
  camera,
  call,
  headset,
  card,
  heartPulse,
  mic,
  lock,
  volume,
  document,
  external,
  location,
  edit,
  download,
  upload,
  delete,
  breath,
  food,
  mail,
  truck,
  link,
  share,
  eye,
  star,
  drop,
  logout,
  copy,
  stop,
  chat,
  clock;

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
    // Like [Icon]: the box asks for size x size, and when the parent forces
    // a bigger box (an InkWell filling a 50 px button, say) the picture
    // stays at its size in the middle instead of stretching to fill it.
    final picture = SizedBox(
      key: ValueKey('ayur-${icon.file}${filled ? '-filled' : ''}'),
      width: s,
      height: s,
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
/// one ([ayurIconFor]), else the Phosphor icon (Regular, or Fill when
/// [filled]).
class AppIcon extends StatelessWidget {
  /// Null draws an empty box of the icon's size, as [Icon] does.
  final IconData? icon;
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
    final ayur = icon == null ? null : ayurIconFor(icon!);
    if (ayur == null) {
      return Icon(filled && icon != null ? filledIcon(icon!) : icon,
          size: size, color: color, semanticLabel: semanticLabel);
    }
    return AyurIconView(ayur,
        size: size, color: color, filled: filled, semanticLabel: semanticLabel);
  }
}

/// The AyurEze icon that stands for [icon], when there is one.
AyurIcon? ayurIconFor(IconData icon) =>
    icon is AppIconData ? icon.ayur : null;
