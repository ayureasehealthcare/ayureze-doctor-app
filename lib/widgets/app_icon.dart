import 'package:flutter/material.dart';
import '../theme/lively.dart' show LivelyUi;
import '../theme/lively_glyphs.dart' show LivelyGlyphIcon, livelyGlyphForIcon;
import 'package:flutter_svg/flutter_svg.dart';

import 'package:doctro/constant/app_icons.dart';

export 'package:doctro/constant/app_icons.dart';
export 'package:doctro/widgets/icon_tile.dart';

/// The AyurEze icon set (assets/icons/ayureze, made by
/// tools/ayureze_icons/gen_icons.py, shared with the patient app): 24 px
/// grid, 2 px padding, 1.75 px rounded strokes, tinted here so light and
/// dark both work. Each icon has three files: the outline, a `_filled` file
/// (the same strokes over a 30 % body) and a `_body` file (the body alone,
/// solid) that two-tone drawing tints with a second colour under the
/// outline. Every icon the app draws is one of these. See DESIGN.md.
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
  chat,
  clock,
  stop,
  today,
  lotus,
  flame,
  scale,
  mind,
  scroll,
  heart,
  waves,
  snow,
  sunrise,
  personAdd,
  personRemove,
  speak,
  hand,
  tap,
  thumbUp,
  thumbDown,
  moodGreat,
  moodGood,
  moodOkay,
  moodLow,
  moodBad,
  male,
  female,
  idCard,
  fingerprint,
  key,
  syringe,
  flask,
  bandage,
  cup,
  foodOff,
  cake,
  image,
  micOff,
  volumeOff,
  videoOff,
  callEnd,
  waveform,
  music,
  play,
  pause,
  mobile,
  mobileOff,
  keyboard,
  battery,
  offline,
  broadcast,
  cloud,
  linkOff,
  eyeOff,
  textSize,
  addCircle,
  minusCircle,
  radioOn,
  radioOff,
  calendarOff,
  trophy,
  trend,
  inbox,
  hourglass,
  undo,
  gauge,
  checklist,
  checkDouble,
  flag,
  tag,
  idea,
  package,
  sparkle,
  more,
  moreVert,
  drag,
  rupee,
  contrast,
  bolt,
  backspace,
  arrowUp,
  arrowDown,
  wallet,
  login,
  watch,
  prescription,
  at,
  chart,
  trendDown,
  translate,
  globe,
  thermometer,
  graduation,
  cameraFlip,
  cloudUpload,
  cloudOff,
  grid,
  filter,
  attach,
  wifi,
  menu,
  list,
  block,
  images,
  mobileUpdate;

  /// The file name: `myCare` -> `my_care`.
  String get file =>
      name.replaceAllMapped(RegExp('[A-Z]'), (m) => '_${m[0]!.toLowerCase()}');
}

/// Where an AyurEze icon's picture is.
String ayurIconAsset(AyurIcon icon, {bool filled = false}) =>
    'assets/icons/ayureze/${icon.file}${filled ? '_filled' : ''}.svg';

/// Where an AyurEze icon's body layer (for two-tone drawing) is.
String ayurIconBodyAsset(AyurIcon icon) =>
    'assets/icons/ayureze/${icon.file}_body.svg';

/// One AyurEze icon. Size and colour default to the surrounding
/// [IconTheme], like [Icon]. [filled] picks the selected variant (strokes
/// over a 30 % body in the same colour); [duotone] draws the body in
/// [accent] (default: [color] at 30 %) under the outline in [color], the
/// two-tone look for icons in tinted tiles.
class AyurIconView extends StatelessWidget {
  final AyurIcon icon;
  final double? size;
  final Color? color;
  final bool filled;
  final bool duotone;
  final Color? accent;
  final String? semanticLabel;

  const AyurIconView(this.icon,
      {super.key,
      this.size,
      this.color,
      this.filled = false,
      this.duotone = false,
      this.accent,
      this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? const Color(0xFF000000);
    Widget svg(String asset, Color tint) => SvgPicture.asset(asset,
        width: s,
        height: s,
        fit: BoxFit.contain,
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn));
    final variant = duotone ? '-duo' : (filled ? '-filled' : '');
    // Like [Icon]: the box asks for size x size, and when the parent forces
    // a bigger box (an InkWell filling a 50 px button, say) the picture
    // stays at its size in the middle instead of stretching to fill it.
    final picture = SizedBox(
      key: ValueKey('ayur-${icon.file}$variant'),
      width: s,
      height: s,
      child: Center(
        child: duotone
            ? SizedBox.square(
                dimension: s,
                child: Stack(children: [
                  svg(ayurIconBodyAsset(icon),
                      accent ?? c.withValues(alpha: c.a * 0.3)),
                  svg(ayurIconAsset(icon), c),
                ]),
              )
            : svg(ayurIconAsset(icon, filled: filled), c),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: picture)
        : Semantics(label: semanticLabel, image: true, child: picture);
  }
}

/// Drop-in for [Icon]: draws an [AppIcons] icon with its AyurEze picture
/// (outline; [filled] or [duotone] for the selected looks). Any other
/// [IconData] (a Material icon from a test, say) falls back to [Icon].
class AppIcon extends StatelessWidget {
  /// Null draws an empty box of the icon's size, as [Icon] does.
  final IconData? icon;
  final double? size;
  final Color? color;
  final bool filled;
  final bool duotone;
  final Color? accent;
  final String? semanticLabel;

  const AppIcon(this.icon,
      {super.key,
      this.size,
      this.color,
      this.filled = false,
      this.duotone = false,
      this.accent,
      this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final ayur = icon == null ? null : ayurIconFor(icon!);
    if (ayur == null) {
      return Icon(icon, size: size, color: color, semanticLabel: semanticLabel);
    }
    // Lively (flag doctor_lively_ui_enabled): the small chrome icons are
    // the Lively rounded-stroke glyphs. Filled or two-tone icons and every
    // other icon keep their picture; flag off: as before.
    if (!filled && !duotone && LivelyUi.on) {
      final glyph = livelyGlyphForIcon(ayur.name);
      if (glyph != null) {
        return LivelyGlyphIcon(glyph,
            size: size, color: color, semanticLabel: semanticLabel);
      }
    }
    return AyurIconView(ayur,
        size: size,
        color: color,
        filled: filled,
        duotone: duotone,
        accent: accent,
        semanticLabel: semanticLabel);
  }
}

/// The AyurEze icon that draws [icon] (every [AppIcons] icon has one).
AyurIcon? ayurIconFor(IconData icon) =>
    icon is AppIconData ? icon.ayur : null;
