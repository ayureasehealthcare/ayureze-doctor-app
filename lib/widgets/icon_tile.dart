import 'package:flutter/material.dart';

import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/theme/lively.dart';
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

  /// The Lively block for this tone (alerts keep the red tile: red means
  /// urgent).
  LivelyBlock? get _block => switch (this) {
        patients || appointments => LivelyBlock.paleBlue,
        prescriptions => LivelyBlock.mint,
        therapy => LivelyBlock.yellow,
        records => LivelyBlock.lavender,
        chat => LivelyBlock.lime,
        alerts => null,
        neutral => LivelyBlock.mint,
      };

  /// The tile behind the icon.
  Color get tile => LivelyUi.on && _block != null ? _block!.fill : _tile;
  Color get _tile => switch (this) {
        patients || appointments => AyurezeTheme.toneBlueTile,
        prescriptions => AyurezeTheme.toneGreenTile,
        therapy => AyurezeTheme.toneSaffronTile,
        records => AyurezeTheme.toneLavenderTile,
        chat => AyurezeTheme.toneTealTile,
        alerts => AyurezeTheme.toneRedTile,
        neutral => AyurezeTheme.toneNeutralTile,
      };

  /// The icon's outline: 4.5:1 or more on [tile].
  Color get ink => LivelyUi.on && _block != null ? _block!.ink : _ink;
  Color get _ink => switch (this) {
        patients || appointments => AyurezeTheme.toneBlueInk,
        prescriptions => AyurezeTheme.toneGreenInk,
        therapy => AyurezeTheme.toneSaffronInk,
        records => AyurezeTheme.toneLavenderInk,
        chat => AyurezeTheme.toneTealInk,
        alerts => AyurezeTheme.toneRedInk,
        neutral => AyurezeTheme.toneNeutralInk,
      };

  /// The two-tone body under the outline: the outline stays 3:1 on it.
  Color get body => LivelyUi.on && _block != null
      ? Color.lerp(_block!.fill, Colors.white, AppLook.dark ? 0.15 : 0.55)!
      : _body;
  Color get _body => switch (this) {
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

/// The one shape every icon holder uses: a soft circle. A light diagonal
/// gradient of the tint (lighter at the top left), a thin 1 px ring in the
/// icon's colour at low opacity, and, only for raised buttons, a soft
/// shadow. Selected: the ring turns solid in the icon's colour.
class IconCircle {
  IconCircle._();

  /// The ring at rest: [ink] at this opacity.
  static const double ringAlpha = 0.14;

  /// The solid ring's width when selected.
  static const double selectedRing = 1.6;

  /// The light gradient's top-left stop: [tint] this much toward the
  /// surface.
  static const double sheen = 0.45;

  /// A soft lift for raised buttons (menu, profile, close).
  static List<BoxShadow> get raisedShadow => [
        BoxShadow(
            color: AppLook.pick(
                const Color(0x1A1D4A36), const Color(0x66000000)),
            blurRadius: 14,
            offset: const Offset(0, 5)),
        BoxShadow(
            color: AppLook.pick(
                const Color(0x0F1D4A36), const Color(0x33000000)),
            blurRadius: 3,
            offset: const Offset(0, 1)),
      ];

  /// The circle for an icon drawn in [ink] on [tint].
  static BoxDecoration decoration({
    required Color tint,
    required Color ink,
    bool selected = false,
    bool raised = false,
    Color? sheenTo,
  }) {
    if (LivelyUi.on) {
      // Lively: a flat block circle; a solid ring only when selected.
      return BoxDecoration(
        shape: BoxShape.circle,
        color: tint,
        border: selected ? Border.all(color: ink, width: selectedRing) : null,
        boxShadow: raised ? Lively.lift : null,
      );
    }
    // A see-through tint stays as see-through: only its colour lightens.
    final top = Color.lerp(tint,
        (sheenTo ?? AyurezeTheme.surface).withValues(alpha: tint.a), sheen)!;
    return BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, tint]),
      border: Border.all(
          color: selected ? ink : ink.withValues(alpha: ringAlpha),
          width: selected ? selectedRing : 1),
      boxShadow: raised ? raisedShadow : null,
    );
  }

  /// The circle in [tone]'s colours.
  static BoxDecoration of(IconTone tone,
          {bool selected = false, bool raised = false}) =>
      decoration(
          tint: tone.tile, ink: tone.ink, selected: selected, raised: raised);
}

/// An icon on a soft tinted circle ([IconCircle]): the tint, the outline
/// and the two-tone body come from [tone] (default: from what the icon
/// means, [IconTone.of]). A tap bounces the icon and [selected] turns an
/// outline icon two-tone and the ring solid (see [AnimatedAppIcon]). It
/// only listens: taps still reach the row or card around it. Decorative
/// unless [semanticLabel] is given (the row's text says what it is).
class IconTile extends StatefulWidget {
  final IconData icon;
  final IconTone? tone;

  /// The circle's diameter.
  final double size;

  /// The icon's size (default: a little over half the circle).
  final double? iconSize;
  final bool selected;

  /// A soft shadow under the circle (raised buttons only).
  final bool raised;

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
    this.selected = false,
    this.raised = false,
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
    return Listener(
      onPointerUp: (_) => setState(() => _taps++),
      child: AnimatedContainer(
        duration: MotionPolish.moves(context)
            ? MotionTokens.press
            : Duration.zero,
        width: s,
        height: s,
        alignment: Alignment.center,
        decoration: IconCircle.of(tone,
            selected: widget.selected, raised: widget.raised),
        child: AnimatedAppIcon(
          widget.icon,
          size: widget.iconSize ?? (s * 0.52).roundToDouble(),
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
