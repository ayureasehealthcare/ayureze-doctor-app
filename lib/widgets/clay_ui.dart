import 'package:doctro/theme/motion.dart';
import 'package:cached_network_image/cached_network_image.dart';
// Flutter 3.50 moved CupertinoPageTransitionsBuilder out of material.dart.
// ignore: unused_import, unnecessary_import
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The AyurEze look shared with the patient app: a warm mesh background,
/// glass cards, raised ("clay") buttons with a darker edge, a segmented
/// switch with a sliding green thumb, clay object icons, Manrope for text and
/// Lora for headings.
///
/// Swastu (the character) appears only where Swastu speaks or acts (the
/// co-pilot); everything else uses the object icons in assets/clay/.
class Clay {
  Clay._();

  static Color get ink =>
      AppLook.pick(const Color(0xFF1D2722), const Color(0xFFE6EFE9));
  static Color get deep =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  // Top of the raised green face: white text on it passes AA, 4.7:1 (the
  // old 0xFF3D9468 was 3.7:1). Same as the patient app.
  static const Color green1 = Color(0xFF2E8257);
  static const Color green2 = Color(0xFF22603F);

  /// Tabular figures for times, fees and counts, so digits line up and
  /// don't shift as they change.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];
  static const Color edge = Color(0xFF143B27);
  static Color get muted =>
      AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
  static Color get accent => AppLook.pick(
      const Color(0xFFA3531B), const Color(0xFFE9A86A)); // AA (was B4602B)
  static const Color orange = Color(0xFFF08A4B);
  static const Color red = Color(0xFFC2413A);
  static Color get mint =>
      AppLook.pick(const Color(0xFFEAF3EC), const Color(0xFF213A2E));
  static Color get base =>
      AppLook.pick(const Color(0xFFF7F2E9), const Color(0xFF121915));

  /// [deep] as a fill under white text: deep in both looks.
  static Color get deepFill =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF22603F));

  static const String sans = 'Manrope';
  static const String serif = 'Lora';

  /// A Lora heading.
  static TextStyle heading(double size,
          {Color? color, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
          fontFamily: serif,
          fontSize: size,
          height: 1.15,
          color: (color ?? ink),
          fontWeight: weight,
          letterSpacing: -0.3);

  /// Manrope body text.
  static TextStyle text(double size,
          {Color? color,
          FontWeight weight = FontWeight.w500,
          double? height}) =>
      TextStyle(
          fontFamily: sans,
          fontSize: size,
          color: (color ?? ink),
          fontWeight: weight,
          height: height);

  /// Small spaced capitals ("NEXT · 7:45 PM").
  static TextStyle label({Color? color, double size = 12}) => TextStyle(
      fontFamily: sans,
      fontSize: size,
      color: (color ?? accent),
      fontWeight: FontWeight.w700,
      letterSpacing: 1.3);

  static const LinearGradient greenFace = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [green1, green2]);

  static List<BoxShadow> softShadow = const [
    BoxShadow(color: Color(0x0F1D4A36), blurRadius: 18, offset: Offset(0, 6)),
  ];
}

/// The warm mesh behind every main screen.
class ClayBackground extends StatelessWidget {
  final Widget child;
  const ClayBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    Widget blob(Alignment at, Color c, double r) => Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  center: at, radius: r, colors: [c, c.withValues(alpha: 0)]),
            ),
          ),
        );
    return DecoratedBox(
      decoration: BoxDecoration(color: Clay.base),
      child: Stack(children: [
        blob(const Alignment(-1.1, -1.0),
            AppLook.adapt(const Color(0xFFFDDDC0)), 1.0),
        blob(const Alignment(1.1, -0.7), AppLook.adapt(const Color(0xFFFFF0CF)),
            0.9),
        blob(const Alignment(0.9, 1.1), AppLook.adapt(const Color(0xFFDDEEDD)),
            1.1),
        blob(const Alignment(-1.0, 0.5), AppLook.adapt(const Color(0xFFF2EFE4)),
            0.8),
        Positioned.fill(child: child),
      ]),
    );
  }
}

/// A frosted card: white glass, a bright rim and a soft green shadow.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Gradient? tint;
  final double radius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.tint,
    this.radius = 26,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: tint == null ? AppLook.glass(0.80) : null,
        gradient: tint,
        borderRadius: r,
        border: Border.all(color: AppLook.rim(1.0), width: 1.4),
        boxShadow: Clay.softShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

enum ClayTone { green, white, orange, danger }

/// A raised button: a gradient face over a darker edge; pressing pushes the
/// face down onto the edge.
class ClayButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// A leading picture instead of [icon] (a clay icon, for instance).
  final Widget? leading;
  final ClayTone tone;
  final bool small;

  /// Take the full width when the parent allows it.
  final bool expand;
  final bool loading;

  const ClayButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.tone = ClayTone.green,
    this.small = false,
    this.expand = false,
    this.loading = false,
  });

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> {
  bool _down = false;

  bool get _enabled => widget.onPressed != null && !widget.loading;

  ({Gradient face, Color edge, Color fg, Color disc, bool shine}) get _look {
    switch (widget.tone) {
      case ClayTone.green:
        return (
          face: Clay.greenFace,
          edge: Clay.edge,
          fg: Colors.white,
          disc: const Color(0x38FFFFFF),
          shine: true
        );
      case ClayTone.orange:
        return (
          face: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              // White text passes AA over the whole face (the old top,
              // 0xFFF39A5B, was 2.2:1). Same as the patient app.
              colors: [Color(0xFFC2581F), Color(0xFFA9501A)]),
          edge: const Color(0xFF7E3A12),
          fg: Colors.white,
          disc: const Color(0x38FFFFFF),
          shine: true
        );
      case ClayTone.white:
      case ClayTone.danger:
        return (
          // Dark: a raised green-grey face a step above the cards.
          face: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppLook.dark
                  ? const [Color(0xFF2A3A31), Color(0xFF24322A)]
                  : const [Colors.white, Color(0xFFF3F5F0)]),
          edge: AppLook.pick(const Color(0xFFD7DDD3), const Color(0xFF0F1612)),
          fg: widget.tone == ClayTone.danger ? Clay.red : Clay.deep,
          disc: widget.tone == ClayTone.danger
              ? AppLook.adapt(const Color(0xFFFBE7E5))
              : Clay.mint,
          shine: false
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final look = _look;
    final small = widget.small;
    final edgeH = small ? 3.0 : 4.0;
    final radius = BorderRadius.circular(small ? 15 : 18);
    final hasLead =
        widget.leading != null || widget.icon != null || widget.loading;
    final discSize = small ? 24.0 : 30.0;

    Widget lead() {
      if (widget.loading) {
        return SizedBox(
          width: discSize,
          height: discSize,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: CircularProgressIndicator(strokeWidth: 2, color: look.fg),
          ),
        );
      }
      return Container(
        width: discSize,
        height: discSize,
        // A circle, like every icon holder (IconCircle).
        decoration: BoxDecoration(
            color: look.disc,
            shape: BoxShape.circle,
            border: Border.all(
                color: look.fg.withValues(alpha: IconCircle.ringAlpha))),
        alignment: Alignment.center,
        child: widget.leading ??
            (widget.icon == null
                ? const SizedBox.shrink()
                : AppIcon(widget.icon!, size: small ? 15 : 18, color: look.fg)),
      );
    }

    // No LayoutBuilder here: a dialog sizes its buttons by asking their
    // intrinsic width, which a LayoutBuilder can't answer (the dialog then
    // never lays out and the screen is left dimmed). _ClayWidth gives the
    // row a bounded width in every case instead.
    {
      final style =
          Clay.text(small ? 13.5 : 15, color: look.fg, weight: FontWeight.w700);
      // One word never breaks mid-word: it shrinks to fit instead.
      final oneWord = !widget.label.trim().contains(' ');
      final Widget text = oneWord
          ? FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(widget.label, maxLines: 1, style: style))
          : Text(widget.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: style);
      final row = Row(
        // Fills the width _ClayWidth settled on (the label's own width
        // when the button isn't stretched), so the label stays centred.
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (hasLead) ...[lead(), SizedBox(width: small ? 7 : 9)],
          Flexible(child: text),
        ],
      );
      final pad = hasLead
          ? EdgeInsets.fromLTRB(
              small ? 8 : 11, small ? 8 : 11, small ? 14 : 18, small ? 8 : 11)
          : EdgeInsets.symmetric(
              horizontal: small ? 14 : 18, vertical: small ? 9 : 13);
      final pressed = _down && _enabled;
      return _ClayWidth(
        fill: widget.expand,
        // Press feedback (flag on): 0.97 for 120 ms; nothing else moves.
        child: PressScale(
            child: Semantics(
          button: true,
          enabled: _enabled,
          label: widget.label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _enabled ? (_) => setState(() => _down = true) : null,
            onTapCancel: () => setState(() => _down = false),
            onTapUp: (_) => setState(() => _down = false),
            onTap: _enabled ? widget.onPressed : null,
            child: Opacity(
              opacity: widget.onPressed == null ? 0.5 : 1,
              child: Padding(
                padding: EdgeInsets.only(bottom: edgeH),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 90),
                  transform:
                      Matrix4.translationValues(0, pressed ? edgeH : 0, 0),
                  decoration: BoxDecoration(
                    gradient: look.face,
                    borderRadius: radius,
                    boxShadow: [
                      BoxShadow(
                          color: look.edge,
                          offset: Offset(0, pressed ? 0 : edgeH)),
                      if (!pressed)
                        BoxShadow(
                            color: look.edge.withValues(alpha: 0.22),
                            blurRadius: 16,
                            offset: const Offset(0, 9)),
                    ],
                  ),
                  child: Stack(children: [
                    if (look.shine)
                      Positioned(
                        left: 10,
                        right: 10,
                        top: 3,
                        height: small ? 12 : 16,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(14),
                                bottom: Radius.circular(30)),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [AppLook.glass(0.30), AppLook.glass(0)],
                            ),
                          ),
                        ),
                      ),
                    Padding(padding: pad, child: row),
                  ]),
                ),
              ),
            ),
          ),
        )),
      );
    }
  }
}

/// Lays a clay button out at the full width it is given when [fill] is set
/// and that width is bounded; otherwise at its own width (its label, capped
/// by what is given). Unlike a LayoutBuilder it answers intrinsic sizes, so
/// the button works inside an AlertDialog or IntrinsicWidth.
class _ClayWidth extends SingleChildRenderObjectWidget {
  final bool fill;
  const _ClayWidth({required this.fill, required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderClayWidth(fill);

  @override
  void updateRenderObject(BuildContext context, _RenderClayWidth r) =>
      r.fill = fill;
}

class _RenderClayWidth extends RenderProxyBox {
  _RenderClayWidth(this._fill);

  bool _fill;
  set fill(bool v) {
    if (v == _fill) return;
    _fill = v;
    markNeedsLayout();
  }

  BoxConstraints _childConstraints(BoxConstraints c) {
    if (_fill && c.hasBoundedWidth) return c.tighten(width: c.maxWidth);
    final own = child!.getMaxIntrinsicWidth(
        c.hasBoundedHeight ? c.maxHeight : double.infinity);
    final w = c.constrainWidth(own);
    return c.copyWith(minWidth: w, maxWidth: w);
  }

  @override
  void performLayout() {
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child!.layout(_childConstraints(constraints), parentUsesSize: true);
    size = constraints.constrain(child!.size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    if (child == null) return constraints.smallest;
    return constraints
        .constrain(child!.getDryLayout(_childConstraints(constraints)));
  }
}

/// A raised round icon button (menu, bell, profile): a soft circle with a
/// thin ring and a soft shadow ([IconCircle]).
class ClayIconButton extends StatelessWidget {
  final IconData? icon;
  final Widget? child;
  final VoidCallback? onTap;
  final String tooltip;
  final bool dot;
  final double size;

  const ClayIconButton({
    super.key,
    this.icon,
    this.child,
    required this.onTap,
    required this.tooltip,
    this.dot = false,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppLook.dark
                      ? const [Color(0xFF2E4036), Color(0xFF22302A)]
                      : const [Colors.white, Color(0xFFEFF3EC)]),
              border: Border.all(
                  color: Clay.deep.withValues(alpha: IconCircle.ringAlpha)),
              boxShadow: IconCircle.raisedShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(alignment: Alignment.center, children: [
              child ??
                  (icon == null
                      ? const SizedBox.shrink()
                      : AppIcon(icon!,
                          size: 21,
                          color: Clay.deep,
                          duotone: true,
                          accent: IconTone.neutral.body)),
              if (dot)
                Positioned(
                  top: size * 0.16,
                  right: size * 0.18,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                        color: Clay.orange,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppLook.rim(1.0), width: 2)),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// A two-way pill switch with a sliding raised green thumb.
class ClaySegmented extends StatelessWidget {
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onChanged;

  const ClaySegmented({
    super.key,
    required this.labels,
    required this.icons,
    required this.index,
    required this.onChanged,
  }) : assert(labels.length == 2 && icons.length == 2);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: AppLook.card.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppLook.rim(1.0), width: 1.2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x101D4A36), blurRadius: 10, offset: Offset(0, 3))
        ],
      ),
      child: Stack(children: [
        Positioned.fill(
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment:
                index == 0 ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: Clay.greenFace,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(color: Clay.edge, offset: Offset(0, 3)),
                      BoxShadow(
                          color: Color(0x40143B27),
                          blurRadius: 12,
                          offset: Offset(0, 6)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Row(children: [
          for (var i = 0; i < 2; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  // At least 48 dp tall to tap.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(6, 7, 6, 10),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Selected: two-tone on a soft light circle
                            // with a solid ring (IconCircle on green).
                            AnimatedContainer(
                              duration: MotionPolish.moves(context)
                                  ? MotionTokens.press
                                  : Duration.zero,
                              width: 26,
                              height: 26,
                              alignment: Alignment.center,
                              decoration: i == index
                                  ? BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white
                                          .withValues(alpha: 0.16),
                                      border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.55),
                                          width: 1.2))
                                  : const BoxDecoration(
                                      shape: BoxShape.circle),
                              child: AnimatedAppIcon(icons[i],
                                  size: 16,
                                  selected: i == index,
                                  accent:
                                      Colors.white.withValues(alpha: 0.35),
                                  color:
                                      i == index ? Colors.white : Clay.muted),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Clay.text(14,
                                    color:
                                        i == index ? Colors.white : Clay.muted,
                                    weight: FontWeight.w700),
                              ),
                            ),
                          ]),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

/// One of the clay object icons in assets/clay/ (doctor, capsule, records,
/// call, coins, star, mortar, lotus, moon, bowl, move, calendar, bell,
/// wallet, chat, video, clinic, settings).
class ClayIcon extends StatelessWidget {
  final String name;
  final double size;
  const ClayIcon(this.name, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) =>
      SvgPicture.asset('assets/clay/$name.svg',
          width: size, height: size, excludeFromSemantics: true);
}

/// Swastu, for the places where Swastu speaks or acts (the co-pilot).
class SwastuAvatar extends StatelessWidget {
  /// thinking | talking | happy | concerned
  final String mood;
  final double size;
  const SwastuAvatar({super.key, this.mood = 'thinking', this.size = 52});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // A circle, like every icon holder (IconCircle).
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(AppLook.adapt(const Color(0xFFE3F1E6)),
                  AyurezeTheme.surface, IconCircle.sheen)!,
              AppLook.adapt(const Color(0xFFE3F1E6)),
            ]),
        border: Border.all(
            color: Clay.deep.withValues(alpha: IconCircle.ringAlpha)),
      ),
      padding: EdgeInsets.all(size * 0.1),
      child: Image.asset('assets/swastu/swastu_$mood.png',
          fit: BoxFit.contain, semanticLabel: 'Swastu'),
    );
  }
}

/// Initials for a person: "Asha Rao" -> "AR", "dr. meena" -> "M".
String initialsOf(String? name) {
  final words = (name ?? '')
      .replaceAll(
          RegExp(r'^\s*(dr\.?|mr\.?|mrs\.?|ms\.?)\s+', caseSensitive: false),
          '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && RegExp(r'[A-Za-zऀ-ൿ]').hasMatch(w[0]))
      .toList();
  if (words.isEmpty) return '?';
  final first = words.first[0];
  final last = words.length > 1 ? words.last[0] : '';
  return (first + last).toUpperCase();
}

/// Whether [url] is a real photo, not the server's default placeholder.
bool isRealPhoto(String? url) {
  final u = (url ?? '').trim();
  if (u.isEmpty || u == 'null') return false;
  return !RegExp(
          r'(defaultUser|default_user|no_image|noimage|placeholder)\.(png|jpe?g)$',
          caseSensitive: false)
      .hasMatch(u);
}

/// A person's photo, or their initials on a soft colour.
class PersonAvatar extends StatelessWidget {
  final String? name;
  final String? imageUrl;
  final double size;
  const PersonAvatar(
      {super.key, required this.name, this.imageUrl, this.size = 48});

  static List<(Color, Color)> get _palette => [
        (
          AppLook.adapt(const Color(0xFFDCE8F8)),
          AppLook.adapt(const Color(0xFF2F66A8))
        ),
        (
          AppLook.adapt(const Color(0xFFF9E0D2)),
          AppLook.adapt(const Color(0xFFB5602A))
        ),
        (
          AppLook.adapt(const Color(0xFFDCEFE2)),
          AppLook.adapt(const Color(0xFF2F7A53))
        ),
        (
          AppLook.adapt(const Color(0xFFEDE4FA)),
          AppLook.adapt(const Color(0xFF6A4BB8))
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final initials = initialsOf(name);
    final colors = _palette[
        (name ?? '').codeUnits.fold<int>(0, (a, b) => a + b) % _palette.length];
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.$1,
        shape: BoxShape.circle,
        border: Border.all(color: AppLook.rim(1.0), width: 2),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Text(initials,
              style: Clay.text(size * 0.36,
                  color: colors.$2, weight: FontWeight.w700)),
        ),
      ),
    );
    if (!isRealPhoto(imageUrl)) return Semantics(label: name, child: fallback);
    return Semantics(
      label: name,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppLook.rim(1.0), width: 2)),
        child: ClipOval(
          child: CachedNetworkImage(
            imageUrl: imageUrl!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            placeholder: (_, __) => fallback,
            errorWidget: (_, __, ___) => fallback,
          ),
        ),
      ),
    );
  }
}

/// A small rounded chip ("Thu 19 Nov").
class ClayChip extends StatelessWidget {
  final String text;
  final IconData? icon;
  const ClayChip(this.text, {super.key, this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: AppLook.card.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppLook.rim(1.0)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          AppIcon(icon!, size: 15, color: Clay.deep),
          const SizedBox(width: 6)
        ],
        Flexible(
            child: Text(text,
                style:
                    Clay.text(13.5, color: Clay.ink, weight: FontWeight.w600))),
      ]),
    );
  }
}

/// A section label with an optional action ("COMING UP        See all").
class ClaySectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const ClaySectionTitle(this.text, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Row(children: [
        Expanded(
            child: Text(text.toUpperCase(),
                style: Clay.label(color: Clay.muted, size: 12.5))),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Text(action!,
                style:
                    Clay.text(14, color: Clay.deep, weight: FontWeight.w700)),
          ),
      ]),
    );
  }
}

/// Page routes paint the warm mesh behind their page, so every screen gets
/// the home screen's background (pages themselves are transparent).
class ClayPageTransitionsBuilder extends PageTransitionsBuilder {
  const ClayPageTransitionsBuilder();

  static const _android = ZoomPageTransitionsBuilder();
  static const _ios = CupertinoPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    final platform = Theme.of(context).platform;
    // Motion polish (flag doctor_motion_polish_enabled, off): a fade with
    // an 8 % rise on Android; iOS keeps its own push and back swipe.
    if (MotionPolish.flagOn &&
        platform != TargetPlatform.iOS &&
        platform != TargetPlatform.macOS) {
      return MotionPolishTransition.build(
          context, animation, ClayBackground(child: child));
    }
    final base =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS
            ? _ios
            : _android;
    return base.buildTransitions(route, context, animation, secondaryAnimation,
        ClayBackground(child: child));
  }
}

/// An empty list: a clay object icon on a glass card with a short line.
class ClayEmptyState extends StatelessWidget {
  /// A clay icon name (assets/clay/<icon>.svg).
  final String icon;
  final String message;

  /// Sit on a glass card (lists) or plainly (inside a card already).
  final bool card;

  /// An optional button under the message (e.g. "Try again" after a
  /// failed load).
  final String? actionLabel;
  final VoidCallback? onAction;
  const ClayEmptyState(
      {super.key,
      required this.icon,
      required this.message,
      this.card = true,
      this.actionLabel,
      this.onAction});

  @override
  Widget build(BuildContext context) {
    final body = Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 84,
        height: 84,
        alignment: Alignment.center,
        decoration: IconCircle.decoration(tint: Clay.mint, ink: Clay.deep),
        child: ClayIcon(icon, size: 50),
      ),
      const SizedBox(height: 14),
      Text(message,
          textAlign: TextAlign.center,
          style: Clay.text(14.5, color: Clay.muted, weight: FontWeight.w600)),
      if (actionLabel != null && onAction != null) ...[
        const SizedBox(height: 16),
        ClayButton(
            key: const ValueKey('empty-state-action'),
            label: actionLabel!,
            icon: AppIcons.refresh,
            small: true,
            onPressed: onAction),
      ],
    ]);
    if (!card) {
      return Padding(
          padding: const EdgeInsets.symmetric(vertical: 28),
          child: Center(child: body));
    }
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      child: SizedBox(width: double.infinity, child: body),
    );
  }
}
