import 'package:flutter/material.dart';

import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';

/// What an icon stands for, which picks its tile colours: patients and
/// appointments blue, prescriptions and medicines green, therapy saffron,
/// records and reports lavender, chat and calls teal, alerts red, the rest
/// forest ([neutral]). Colours are the `tone*` tokens in [AyurezeTheme].
enum IconTone {
  patients,
  appointments,
  prescriptions,
  therapy,
  records,
  chat,
  alerts,
  neutral;

  /// The tile behind the icon.
  Color get tile => switch (this) {
        patients || appointments => AyurezeTheme.toneBlueTile,
        prescriptions => AyurezeTheme.toneGreenTile,
        therapy => AyurezeTheme.toneSaffronTile,
        records => AyurezeTheme.toneLavenderTile,
        chat => AyurezeTheme.toneTealTile,
        alerts => AyurezeTheme.toneRedTile,
        neutral => AyurezeTheme.toneNeutralTile,
      };

  /// The icon's outline: 4.5:1 or more on [tile].
  Color get ink => switch (this) {
        patients || appointments => AyurezeTheme.toneBlueInk,
        prescriptions => AyurezeTheme.toneGreenInk,
        therapy => AyurezeTheme.toneSaffronInk,
        records => AyurezeTheme.toneLavenderInk,
        chat => AyurezeTheme.toneTealInk,
        alerts => AyurezeTheme.toneRedInk,
        neutral => AyurezeTheme.toneNeutralInk,
      };

  /// The two-tone body under the outline: the outline stays 3:1 on it.
  Color get body => switch (this) {
        patients || appointments => AyurezeTheme.toneBlueBody,
        prescriptions => AyurezeTheme.toneGreenBody,
        therapy => AyurezeTheme.toneSaffronBody,
        records => AyurezeTheme.toneLavenderBody,
        chat => AyurezeTheme.toneTealBody,
        alerts => AyurezeTheme.toneRedBody,
        neutral => AyurezeTheme.toneNeutralBody,
      };

  /// The usual tone for [icon], from what its picture means.
  static IconTone of(IconData icon) {
    final a = ayurIconFor(icon);
    if (a == null) return neutral;
    return switch (a) {
      AyurIcon.profile ||
      AyurIcon.family ||
      AyurIcon.personAdd ||
      AyurIcon.personRemove ||
      AyurIcon.doctor ||
      AyurIcon.idCard ||
      AyurIcon.male ||
      AyurIcon.female =>
        patients,
      AyurIcon.appointment ||
      AyurIcon.calendarOff ||
      AyurIcon.clock ||
      AyurIcon.reminder ||
      AyurIcon.history ||
      AyurIcon.hourglass ||
      AyurIcon.today ||
      AyurIcon.watch =>
        appointments,
      AyurIcon.medicines ||
      AyurIcon.prescription ||
      AyurIcon.leaf ||
      AyurIcon.flask ||
      AyurIcon.syringe ||
      AyurIcon.food ||
      AyurIcon.drop ||
      AyurIcon.cart ||
      AyurIcon.truck ||
      AyurIcon.package =>
        prescriptions,
      AyurIcon.therapy ||
      AyurIcon.lotus ||
      AyurIcon.breath ||
      AyurIcon.walk ||
      AyurIcon.programme ||
      AyurIcon.mind ||
      AyurIcon.sparkle ||
      AyurIcon.star ||
      AyurIcon.heart ||
      AyurIcon.heartPulse ||
      AyurIcon.thermometer ||
      AyurIcon.myCare =>
        therapy,
      AyurIcon.records ||
      AyurIcon.document ||
      AyurIcon.receipt ||
      AyurIcon.chart ||
      AyurIcon.trend ||
      AyurIcon.trendDown ||
      AyurIcon.checklist ||
      AyurIcon.scroll ||
      AyurIcon.image ||
      AyurIcon.images ||
      AyurIcon.download ||
      AyurIcon.upload ||
      AyurIcon.cloudUpload ||
      AyurIcon.card ||
      AyurIcon.wallet ||
      AyurIcon.graduation ||
      AyurIcon.shieldCheck =>
        records,
      AyurIcon.chat ||
      AyurIcon.call ||
      AyurIcon.callEnd ||
      AyurIcon.videoCall ||
      AyurIcon.videoOff ||
      AyurIcon.headset ||
      AyurIcon.mail ||
      AyurIcon.at ||
      AyurIcon.mic ||
      AyurIcon.send ||
      AyurIcon.swastu ||
      AyurIcon.speak ||
      AyurIcon.translate ||
      AyurIcon.globe =>
        chat,
      AyurIcon.alert ||
      AyurIcon.warning ||
      AyurIcon.emergency ||
      AyurIcon.cancel ||
      AyurIcon.block ||
      AyurIcon.delete ||
      AyurIcon.logout ||
      AyurIcon.notifications =>
        alerts,
      _ => neutral,
    };
  }
}

/// An [AppIcon] that turns two-tone when [selected] (outline otherwise) and
/// gives a light bounce as it does. The swap itself always happens; the
/// cross-fade and bounce are motion polish (the
/// `doctor_motion_polish_enabled` flag), dropped under reduce motion
/// (`MediaQuery.disableAnimations`). [bounce] replays the bounce (a tap).
class AnimatedAppIcon extends StatefulWidget {
  final IconData icon;
  final bool selected;
  final double? size;
  final Color? color;
  final Color? accent;
  final String? semanticLabel;

  /// Two-tone also when not selected (the tile look); [selected] then only
  /// bounces.
  final bool alwaysDuotone;

  /// Change this (a counter, say) to replay the bounce.
  final int bounce;

  const AnimatedAppIcon(
    this.icon, {
    super.key,
    this.selected = false,
    this.size,
    this.color,
    this.accent,
    this.semanticLabel,
    this.alwaysDuotone = false,
    this.bounce = 0,
  });

  @override
  State<AnimatedAppIcon> createState() => _AnimatedAppIconState();
}

class _AnimatedAppIconState extends State<AnimatedAppIcon>
    with SingleTickerProviderStateMixin {
  // 1 -> 1.12 -> 0.98 -> 1: a light bounce, about a quarter second, from
  // full size (nothing grows from nothing).
  late final AnimationController _c;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 260));
    _scale = TweenSequence<double>([
      TweenSequenceItem(
          tween: Tween(begin: 1.0, end: 1.12)
              .chain(CurveTween(curve: MotionTokens.easeOutStrong)),
          weight: 40),
      TweenSequenceItem(
          tween: Tween(begin: 1.12, end: 0.98)
              .chain(CurveTween(curve: MotionTokens.easeInOutStrong)),
          weight: 35),
      TweenSequenceItem(
          tween: Tween(begin: 0.98, end: 1.0)
              .chain(CurveTween(curve: MotionTokens.easeOutStrong)),
          weight: 25),
    ]).animate(_c);
  }

  bool get _moves => MotionPolish.moves(context);

  @override
  void didUpdateWidget(AnimatedAppIcon old) {
    super.didUpdateWidget(old);
    final turnedOn = widget.selected && !old.selected;
    if ((turnedOn || widget.bounce != old.bounce) && _moves) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final duo = widget.selected || widget.alwaysDuotone;
    final icon = AppIcon(widget.icon,
        key: ValueKey(duo),
        size: widget.size,
        color: widget.color,
        duotone: duo,
        accent: widget.accent,
        semanticLabel: widget.semanticLabel);
    if (!_moves) return icon;
    return ScaleTransition(
      scale: _scale,
      child: AnimatedSwitcher(
        duration: MotionTokens.press,
        switchInCurve: MotionTokens.easeOutStrong,
        switchOutCurve: MotionTokens.exit,
        child: icon,
      ),
    );
  }
}

/// An icon on a soft tinted squircle (or circle): the tile colour, the
/// outline and the two-tone body come from [tone] (default: from what the
/// icon means, [IconTone.of]). A tap bounces the icon and [selected] turns
/// an outline icon two-tone (see [AnimatedAppIcon]). It only listens: taps
/// still reach the row or card around it. Decorative unless
/// [semanticLabel] is given (the row's text says what it is).
class IconTile extends StatefulWidget {
  final IconData icon;
  final IconTone? tone;

  /// The tile's side.
  final double size;

  /// The icon's size (default: a little over half the tile).
  final double? iconSize;
  final bool circle;
  final bool selected;

  /// Two-tone at rest (the default); false draws the outline until
  /// [selected].
  final bool duotone;
  final String? semanticLabel;

  const IconTile(
    this.icon, {
    super.key,
    this.tone,
    this.size = 42,
    this.iconSize,
    this.circle = false,
    this.selected = false,
    this.duotone = true,
    this.semanticLabel,
  });

  @override
  State<IconTile> createState() => _IconTileState();
}

class _IconTileState extends State<IconTile> {
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final tone = widget.tone ?? IconTone.of(widget.icon);
    final s = widget.size;
    final tile = tone.tile;
    // A soft light from the top left: the tile a shade lighter there.
    final top = Color.lerp(tile, AyurezeTheme.surface, 0.45)!;
    final shape = widget.circle
        ? const CircleBorder()
        : RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(s * 0.34));
    return Listener(
      onPointerUp: (_) => setState(() => _taps++),
      child: Container(
        width: s,
        height: s,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          shape: shape.copyWith(
              side: BorderSide(
                  color: tone.ink.withValues(alpha: 0.10), width: 1)),
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [top, tile]),
        ),
        child: AnimatedAppIcon(
          widget.icon,
          size: widget.iconSize ?? (s * 0.54).roundToDouble(),
          color: tone.ink,
          accent: tone.body,
          selected: widget.selected,
          alwaysDuotone: widget.duotone,
          bounce: _taps,
          semanticLabel: widget.semanticLabel,
        ),
      ),
    );
  }
}
