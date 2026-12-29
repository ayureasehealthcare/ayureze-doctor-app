// lib/theme/lively.dart
//
// The Lively look (flag `doctor_lively_ui_enabled`, off unless the gate
// says on; a test build can force it with
// `--dart-define=TEST_BUILD_FLAGS=doctor_lively_ui_enabled`). The owner's
// Lively design for the patient app, carried to the doctor app: bold
// colour-block cards, a sunny sky with green hills behind each page, heavy
// grotesque headings (Bricolage Grotesque), dark-green pill buttons and
// switches, white rounded chips and large radii.
//
// Look only: no screen, flow, API or data changes. Flag off, nothing here
// is used and every screen is exactly the Doctor New Design. Shared pieces
// (AyurezeTheme, Clay, GlassCard, ClayButton, IconCircle, the page
// background) branch on [LivelyUi.on]; screens are not duplicated.
//
// Red keeps its clinical meaning (urgent, cancel, end call): no block is
// red, and red is never used for decoration.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/core_flags.dart';
import 'app_look.dart';

/// Whether the Lively look is on.
abstract class LivelyUi {
  static bool? _locked;
  static bool? _override;

  /// On for this run. Read live until [lock] (app start, after the kept
  /// flags load), so the look never changes under an open screen: a new
  /// answer from the gate applies from the next start.
  static bool get on =>
      _override ?? _locked ?? CoreFlags.isFeatureOn(CoreFlags.livelyUi);

  /// Fixes [on] for the rest of the run (main.dart, once the kept flags
  /// are loaded).
  static void lock() => _locked = CoreFlags.isFeatureOn(CoreFlags.livelyUi);

  /// Tests and the gallery: force the look on or off (null: the flag).
  @visibleForTesting
  static set debugOverride(bool? value) => _override = value;

  @visibleForTesting
  static void reset() {
    _locked = null;
    _override = null;
  }
}

/// The Lively palette, type and shapes. Colours pass through
/// [AppLook.adapt], so the dark look gets deep tints and light inks.
abstract class Lively {
  Lively._();

  /// Headings: a heavy grotesque (Latin; other scripts fall back to the
  /// system font).
  static const String display = 'BricolageGrotesque';

  /// The dark green of pills, switches and primary buttons.
  static Color get pine =>
      AppLook.pick(const Color(0xFF0F3D2E), const Color(0xFF1F6B47));

  /// Dark green as text or an icon on the page or a white card: the pine
  /// in the light look, a light green on dark cards (pine itself is only
  /// 2:1 there).
  static Color get pineInk =>
      AppLook.pick(const Color(0xFF0F3D2E), const Color(0xFF9AD3B6));

  /// Text.
  static Color get ink =>
      AppLook.pick(const Color(0xFF10291F), const Color(0xFFE6F2EA));

  /// Secondary text: 7:1 or more on the cream page and on white.
  static Color get muted =>
      AppLook.pick(const Color(0xFF3B5246), const Color(0xFFB4C8BC));

  /// The page below the sky.
  static Color get cream =>
      AppLook.pick(const Color(0xFFFEFCF1), const Color(0xFF121915));

  /// Cards that are not colour blocks.
  static Color get card =>
      AppLook.pick(const Color(0xFFFFFFFF), const Color(0xFF1C2721));

  /// A quiet fill (secondary pills, tracks).
  static Color get soft =>
      AppLook.pick(const Color(0xFFE6EEE8), const Color(0xFF26352D));

  /// A hairline on white.
  static Color get line =>
      AppLook.pick(const Color(0xFFE4E9DF), const Color(0xFF2F3D35));

  /// Urgent only (SOS-style round buttons, cancel, end call).
  static Color get urgent =>
      AppLook.pick(const Color(0xFFC62B20), const Color(0xFFFF8F84));

  /// Labels like "Earliest open time": a warm brown, AA on white.
  static Color get eyebrow =>
      AppLook.pick(const Color(0xFFA2410F), const Color(0xFFF2A77A));

  /// The leaf and grass greens of the scenery.
  static const Color grass = Color(0xFF4DB576);
  static const Color grassDeep = Color(0xFF2E9E62);

  // Shapes.
  static const double radiusCard = 26;
  static const double radiusTile = 22;
  static const double radiusField = 22;

  /// A heading in [display].
  static TextStyle heading(double size,
          {Color? color, FontWeight weight = FontWeight.w800}) =>
      TextStyle(
          fontFamily: display,
          fontSize: size,
          height: 1.08,
          color: color ?? ink,
          fontWeight: weight,
          // ₹ and other symbols the Latin subset lacks.
          fontFamilyFallback: const ['Manrope', 'Roboto'],
          letterSpacing: -0.02 * size);

  /// A soft lift for white cards and round buttons on the page.
  static List<BoxShadow> get lift => [
        BoxShadow(
            color: AppLook.pick(
                const Color(0x1A0F3D2E), const Color(0x55000000)),
            blurRadius: 18,
            offset: const Offset(0, 6)),
      ];

  /// A colour block for item [i] of a list, cycling the calm blocks (the
  /// loud ones are kept for single hero cards).
  static LivelyBlock cycle(int i) =>
      const [
        LivelyBlock.mint,
        LivelyBlock.lavender,
        LivelyBlock.paleBlue,
        LivelyBlock.yellow,
        LivelyBlock.pink,
        LivelyBlock.lime,
      ][i % 6];

  /// A stable block for a name (avatars).
  static LivelyBlock forName(String? name) {
    // Not orange: the next-visit card is orange.
    const bold = [
      LivelyBlock.deepGreen,
      LivelyBlock.indigo,
      LivelyBlock.blue,
    ];
    final n = (name ?? '').codeUnits.fold<int>(0, (a, b) => a + b);
    return bold[n % bold.length];
  }
}

/// The colour blocks of the Lively design, each with its text colour.
/// Ink on fill is 4.5:1 or more (WCAG AA) in both looks;
/// test/lively_test.dart checks every pair.
enum LivelyBlock {
  orange(Color(0xFFFF8552), Color(0xFF2B0F04)),
  lime(Color(0xFFC9EFA6), Color(0xFF10291F)),
  mint(Color(0xFFC9F0CF), Color(0xFF10291F)),
  indigo(Color(0xFF2A2560), Color(0xFFFFFFFF)),
  blue(Color(0xFF2F5FD0), Color(0xFFFFFFFF)),
  paleBlue(Color(0xFFCFE0FF), Color(0xFF16306E)),
  yellow(Color(0xFFFFD76A), Color(0xFF3A2A00)),
  lavender(Color(0xFFCFC2FA), Color(0xFF2A2560)),
  coral(Color(0xFFFFB899), Color(0xFF5A1E08)),
  deepGreen(Color(0xFF1B6B45), Color(0xFFFFFFFF)),
  pink(Color(0xFFF6D5E3), Color(0xFF5A1530));

  final Color _fill;
  final Color _ink;
  const LivelyBlock(this._fill, this._ink);

  /// The block. Pale and bright blocks become deep tints in the dark look.
  Color get fill => AppLook.adapt(_fill);

  /// Text and icons on the block.
  Color get ink {
    if (!AppLook.dark) return _ink;
    // On a deep tint every block reads with a near-white ink.
    return const Color(0xFFF4F7F2);
  }

  /// Whether the block is dark (white text).
  bool get isDark => fill.computeLuminance() < 0.18;

  /// A button on the block: dark pill on light blocks, white on dark ones.
  Color get buttonFill => isDark
      ? Colors.white
      : (this == LivelyBlock.orange && !AppLook.dark
          ? const Color(0xFF2B0F04)
          : Lively.pine);
  Color get buttonInk => isDark ? _darkInkFor : Colors.white;

  Color get _darkInkFor => switch (this) {
        LivelyBlock.indigo => const Color(0xFF2A2560),
        LivelyBlock.blue => const Color(0xFF16306E),
        _ => const Color(0xFF0F3D2E),
      };
}

/// The sky behind a page.
enum LivelySky {
  /// The home page: a warm sunrise yellow, a sun.
  sunny,

  /// Other pages: a pale day blue with soft clouds.
  day,
}

/// The Lively page background: sky at the top, layered green hills, then
/// the cream page (and, in the dark look, a night sky). Purely
/// decorative: excluded from semantics.
class LivelyBackdrop extends StatelessWidget {
  final Widget child;
  final LivelySky sky;

  /// The height of the sky and hills band.
  final double header;
  const LivelyBackdrop(
      {super.key,
      required this.child,
      this.sky = LivelySky.day,
      this.header = 300});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: Lively.cream),
      child: Stack(children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: LivelySceneryPainter(
                    sky: sky, header: header, dark: AppLook.dark),
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

/// Paints the sky, sun or clouds, hills and a few leaves.
class LivelySceneryPainter extends CustomPainter {
  final LivelySky sky;
  final double header;
  final bool dark;
  const LivelySceneryPainter(
      {required this.sky, required this.header, required this.dark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = math.min(header, size.height);
    final cream = dark ? const Color(0xFF121915) : const Color(0xFFFEFCF1);

    // Sky.
    final skyColors = dark
        ? const [Color(0xFF1B2547), Color(0xFF223257), Color(0xFF1A2A2A)]
        : sky == LivelySky.sunny
            ? const [Color(0xFFFFC146), Color(0xFFFFDC85), Color(0xFFFFF3CE)]
            : const [Color(0xFF9ED3F5), Color(0xFFCDEBFB), Color(0xFFF2FAF0)];
    final skyRect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(
        skyRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: skyColors,
          ).createShader(skyRect));

    // Sun (or moon) with a soft glow, top right.
    // Sunny (home): a big sun beside the greeting. Day (other pages): a
    // small one in the corner, clear of app bar titles and actions.
    final sunny = sky == LivelySky.sunny;
    final sunC = sunny ? Offset(w * 0.84, h * 0.2) : Offset(w * 0.93, 14);
    final sunR = sunny ? math.min(26.0, w * 0.065) : 16.0;
    if (dark) {
      canvas.drawCircle(sunC, sunR * 0.8,
          Paint()..color = const Color(0xFFF6E7B0).withValues(alpha: 0.9));
      canvas.drawCircle(sunC.translate(sunR * 0.35, -sunR * 0.2), sunR * 0.7,
          Paint()..color = const Color(0xFF1B2547));
      final star = Paint()..color = const Color(0x99FFFFFF);
      for (final p in [
        Offset(w * 0.12, h * 0.12),
        Offset(w * 0.3, h * 0.28),
        Offset(w * 0.62, h * 0.1),
        Offset(w * 0.7, h * 0.36),
      ]) {
        canvas.drawCircle(p, 1.6, star);
      }
    } else {
      final sunColor = sky == LivelySky.sunny
          ? const Color(0xFFFFF0C2)
          : const Color(0xFFFFD84D);
      canvas.drawCircle(
          sunC,
          sunR * 2.1,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      canvas.drawCircle(sunC, sunR, Paint()..color = sunColor);
      if (sky == LivelySky.day) {
        final cloud = Paint()..color = Colors.white.withValues(alpha: 0.85);
        void puff(double x, double y, double s) {
          canvas.drawOval(
              Rect.fromCenter(center: Offset(x, y), width: s * 2.4, height: s),
              cloud);
          canvas.drawCircle(Offset(x - s * 0.3, y - s * 0.3), s * 0.5, cloud);
          canvas.drawCircle(Offset(x + s * 0.25, y - s * 0.4), s * 0.6, cloud);
        }

        puff(w * 0.6, h * 0.05, 20);
        puff(w * 0.12, h * 0.5, 16);
      }
    }

    // Hills: far, middle, near, each a smooth wave.
    void hill(double baseY, double amp, double phase, Color color) {
      final path = Path()..moveTo(0, h);
      path.lineTo(0, baseY);
      const steps = 24;
      for (var i = 1; i <= steps; i++) {
        final x = w * i / steps;
        final y = baseY +
            amp * math.sin((i / steps) * math.pi * 1.6 + phase) -
            amp * 0.4 * math.cos((i / steps) * math.pi * 3.1 + phase);
        path.lineTo(x, y);
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    final hills = dark
        ? const [Color(0xFF1E3A2C), Color(0xFF1A3226), Color(0xFF16291F)]
        : const [Color(0xFFB4E6C6), Color(0xFF8FD9A0), Color(0xFF7FD38E)];
    hill(h * 0.70, h * 0.05, 0.3, hills[0]);
    hill(h * 0.80, h * 0.045, 2.1, hills[1]);
    hill(h * 0.89, h * 0.035, 4.0, hills[2]);

    // From the hills into the cream page.
    final fadeRect = Rect.fromLTWH(0, h * 0.94, w, h * 0.5);
    canvas.drawRect(
        fadeRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [hills[2], cream],
          ).createShader(fadeRect));

    // Two leaves at the sides of the hills.
    final leaf = Paint()
      ..color = dark ? const Color(0xFF2B5A40) : const Color(0xFF3FA864);
    final vein = Paint()
      ..color = dark ? const Color(0x553FA864) : const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    void drawLeaf(Offset at, double len, double angle) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle);
      final p = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.5, -len * 0.32, len, 0)
        ..quadraticBezierTo(len * 0.5, len * 0.32, 0, 0)
        ..close();
      canvas.drawPath(p, leaf);
      canvas.drawLine(Offset.zero, Offset(len * 0.92, 0), vein);
      canvas.restore();
    }

    drawLeaf(Offset(-4, h * 0.86), 46, -0.7);
    drawLeaf(Offset(w + 4, h * 0.83), 42, math.pi + 0.6);

    // Grass along the bottom of the screen.
    final gh = math.min(56.0, size.height * 0.07);
    if (size.height > h * 1.6) {
      final g = Path()..moveTo(0, size.height);
      g.lineTo(0, size.height - gh * 0.55);
      const n = 12;
      for (var i = 1; i <= n; i++) {
        final x = w * i / n;
        g.lineTo(x - w / n / 2, size.height - gh * (0.7 + 0.2 * (i % 2)));
        g.lineTo(x, size.height - gh * 0.5);
      }
      g
        ..lineTo(w, size.height)
        ..close();
      canvas.drawPath(
          g,
          Paint()
            ..color = (dark ? const Color(0xFF1A3226) : const Color(0xFFDDF5E5))
                .withValues(alpha: 0.9));
    }
  }

  @override
  bool shouldRepaint(LivelySceneryPainter old) =>
      old.sky != sky || old.header != header || old.dark != dark;
}

/// A colour block card: rounded, flat, with an optional large faded icon
/// at the bottom right (as on the design's service tiles).
class LivelyBlockCard extends StatelessWidget {
  final LivelyBlock block;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final double radius;
  final Widget? art;

  const LivelyBlockCard({
    super.key,
    required this.block,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.radius = Lively.radiusCard,
    this.art,
  });

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return Container(
      margin: margin,
      decoration: BoxDecoration(color: block.fill, borderRadius: r),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: r,
          child: Stack(children: [
            if (art != null)
              Positioned(right: 12, bottom: 10, child: ExcludeSemantics(child: art!)),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: block.ink),
                child: IconTheme.merge(
                    data: IconThemeData(color: block.ink), child: child),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A scalloped avatar shape (the design's flower badge for initials).
const ShapeBorder livelyFlower = StarBorder(
  points: 8,
  innerRadiusRatio: 0.84,
  pointRounding: 0.55,
  valleyRounding: 0.45,
);
