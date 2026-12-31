import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

/// The Lively look's own small icons (flag `doctor_lively_ui_enabled`):
/// rounded-stroke glyphs drawn here (no icon pack), one 1.75 stroke on a
/// 24 grid, round caps and joins. Used by the Lively search field and
/// composer, and by [AppIcon] for the chrome icons (back, chevrons, close,
/// bell, cart...) while the Lively look is on. Flag off: never drawn.
enum LivelyGlyph {
  search,
  mic,
  send,
  clear,
  attach,
  back,
  forward,
  chevronDown,
  chevronUp,
  close,
  filter,
  calendar,
  bell,
  cart,
  settings,
  edit,
  share,
  info,
  type,
  camera,
  stop,
  check,
  more,
}

/// Draws [glyph] at [size] in [color]; takes the [IconTheme]'s size and
/// colour when not given, as an [Icon] does. Decorative unless
/// [semanticLabel] is set.
class LivelyGlyphIcon extends StatelessWidget {
  final LivelyGlyph glyph;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  /// The stroke at 24 dp (the set's 1.75).
  static const stroke = 1.75;

  const LivelyGlyphIcon(this.glyph,
      {super.key, this.size, this.color, this.semanticLabel});

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final s = size ?? theme.size ?? 24;
    final c = color ?? theme.color ?? const Color(0xFF10291F);
    final picture = SizedBox.square(
      key: ValueKey('lively-glyph-${glyph.name}'),
      dimension: s,
      child: CustomPaint(painter: LivelyGlyphPainter(glyph, c)),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: picture)
        : Semantics(label: semanticLabel, image: true, child: picture);
  }
}

class LivelyGlyphPainter extends CustomPainter {
  final LivelyGlyph glyph;
  final Color color;
  const LivelyGlyphPainter(this.glyph, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 24;
    canvas.save();
    canvas.translate((size.width - 24 * k) / 2, (size.height - 24 * k) / 2);
    canvas.scale(k);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = LivelyGlyphIcon.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), p);
    Path poly(List<double> xy) {
      final path = Path()..moveTo(xy[0], xy[1]);
      for (var i = 2; i < xy.length; i += 2) {
        path.lineTo(xy[i], xy[i + 1]);
      }
      return path;
    }

    switch (glyph) {
      case LivelyGlyph.search:
        canvas.drawCircle(const Offset(10.5, 10.5), 6.25, p);
        line(15.2, 15.2, 19.5, 19.5);
      case LivelyGlyph.mic:
        canvas.drawRRect(
            RRect.fromLTRBR(
                8.75, 3.5, 15.25, 14.5, const Radius.circular(3.25)),
            p);
        canvas.drawPath(
            Path()
              ..moveTo(5.75, 11.25)
              ..cubicTo(5.75, 15, 8.5, 17.5, 12, 17.5)
              ..cubicTo(15.5, 17.5, 18.25, 15, 18.25, 11.25),
            p);
        line(12, 17.5, 12, 20.5);
      case LivelyGlyph.send:
        // A rounded arrow up.
        line(12, 19, 12, 5.5);
        canvas.drawPath(poly([6.5, 10.5, 12, 5, 17.5, 10.5]), p);
      case LivelyGlyph.clear:
      case LivelyGlyph.close:
        line(7, 7, 17, 17);
        line(17, 7, 7, 17);
      case LivelyGlyph.attach:
        line(12, 6, 12, 18);
        line(6, 12, 18, 12);
      case LivelyGlyph.back:
        canvas.drawPath(poly([14.5, 6, 8.5, 12, 14.5, 18]), p);
      case LivelyGlyph.forward:
        canvas.drawPath(poly([9.5, 6, 15.5, 12, 9.5, 18]), p);
      case LivelyGlyph.chevronDown:
        canvas.drawPath(poly([6, 9.5, 12, 15.5, 18, 9.5]), p);
      case LivelyGlyph.chevronUp:
        canvas.drawPath(poly([6, 14.5, 12, 8.5, 18, 14.5]), p);
      case LivelyGlyph.filter:
        line(4.5, 7, 19.5, 7);
        line(7.5, 12, 16.5, 12);
        line(10.5, 17, 13.5, 17);
      case LivelyGlyph.calendar:
        canvas.drawRRect(
            RRect.fromLTRBR(4, 5.5, 20, 20, const Radius.circular(3.5)), p);
        line(4, 10, 20, 10);
        line(8.5, 3.5, 8.5, 7);
        line(15.5, 3.5, 15.5, 7);
      case LivelyGlyph.bell:
        canvas.drawPath(
            Path()
              ..moveTo(6, 16.5)
              ..lineTo(6, 11)
              ..cubicTo(6, 7.4, 8.6, 5, 12, 5)
              ..cubicTo(15.4, 5, 18, 7.4, 18, 11)
              ..lineTo(18, 16.5)
              ..lineTo(19.5, 17.5)
              ..lineTo(4.5, 17.5)
              ..close(),
            p);
        line(10.25, 20, 13.75, 20);
      case LivelyGlyph.cart:
        canvas.drawPath(
            poly([3.5, 4.5, 6, 4.5, 8, 15, 17.5, 15, 19.5, 8, 6.8, 8]), p);
        canvas.drawCircle(const Offset(9, 19), 1.1, fill);
        canvas.drawCircle(const Offset(16.5, 19), 1.1, fill);
      case LivelyGlyph.settings:
        // Three sliders: friendlier than a gear.
        for (final (x, y) in [(15.0, 7.0), (9.0, 12.0), (13.5, 17.0)]) {
          line(5, y, x - 2.1, y);
          line(x + 2.1, y, 19, y);
          canvas.drawCircle(Offset(x, y), 2.1, p);
        }
      case LivelyGlyph.edit:
        canvas.drawPath(
            poly([5, 19, 5.6, 15.4, 15.6, 5.4, 18.6, 8.4, 8.6, 18.4, 5, 19]),
            p);
        line(13.6, 7.4, 16.6, 10.4);
      case LivelyGlyph.share:
        line(12, 4.5, 12, 14.5);
        canvas.drawPath(poly([8, 8.5, 12, 4.5, 16, 8.5]), p);
        canvas.drawPath(
            poly([
              7.5,
              11.5,
              5.5,
              11.5,
              5.5,
              19.5,
              18.5,
              19.5,
              18.5,
              11.5,
              16.5,
              11.5
            ]),
            p);
      case LivelyGlyph.info:
        canvas.drawCircle(const Offset(12, 12), 8.25, p);
        line(12, 11, 12, 16);
        canvas.drawCircle(const Offset(12, 8), 1.05, fill);
      case LivelyGlyph.type:
        // A rounded keyboard.
        canvas.drawRRect(
            RRect.fromLTRBR(3.5, 6.5, 20.5, 17.5, const Radius.circular(3.5)),
            p);
        for (final x in [7.5, 10.5, 13.5, 16.5]) {
          canvas.drawCircle(Offset(x, 10.25), 0.95, fill);
        }
        line(8.5, 14, 15.5, 14);
      case LivelyGlyph.camera:
        canvas.drawPath(
            Path()
              ..moveTo(4, 9)
              ..cubicTo(4, 7.9, 4.9, 7, 6, 7)
              ..lineTo(8, 7)
              ..lineTo(9.5, 5)
              ..lineTo(14.5, 5)
              ..lineTo(16, 7)
              ..lineTo(18, 7)
              ..cubicTo(19.1, 7, 20, 7.9, 20, 9)
              ..lineTo(20, 17)
              ..cubicTo(20, 18.1, 19.1, 19, 18, 19)
              ..lineTo(6, 19)
              ..cubicTo(4.9, 19, 4, 18.1, 4, 17)
              ..close(),
            p);
        canvas.drawCircle(const Offset(12, 12.75), 3.25, p);
      case LivelyGlyph.stop:
        canvas.drawRRect(
            RRect.fromLTRBR(7, 7, 17, 17, const Radius.circular(2.5)), fill);
      case LivelyGlyph.check:
        canvas.drawPath(poly([5.5, 12.5, 10, 17, 18.5, 7.5]), p);
      case LivelyGlyph.more:
        for (final x in [6.5, 12.0, 17.5]) {
          canvas.drawCircle(Offset(x, 12), 1.35, fill);
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(LivelyGlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// A slowly turning ring around a button while the microphone listens:
/// its width follows [level] (0..1). Under reduce motion it stays a plain
/// ring.
class LivelyLevelRing extends StatelessWidget {
  final ValueListenable<double>? level;
  final Color color;
  final double size;
  const LivelyLevelRing(
      {super.key, this.level, required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    Widget ring(double v) => CustomPaint(
        size: Size.square(size),
        painter: _RingPainter(color, v.clamp(0.0, 1.0)));
    final l = level;
    if (l == null) return ring(0.4);
    return ValueListenableBuilder<double>(
        valueListenable: l, builder: (context, v, _) => ring(v));
  }
}

class _RingPainter extends CustomPainter {
  final Color color;
  final double v;
  const _RingPainter(this.color, this.v);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
        c,
        r - 1 - 3 * v,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 + 6 * v
          ..color = color.withValues(alpha: 0.25 + 0.35 * v));
    // A few short bars around the ring: a small live waveform.
    final bars = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final wobble = (math.sin(i * 1.7) + 1) / 2;
      final len = 2 + 4 * v * (0.5 + wobble / 2);
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + dir * (r - len - 1), c + dir * (r - 1), bars);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.v != v || old.color != color;
}

/// The Lively glyph that stands in for an app icon (by its AyurEze icon
/// name) while the Lively look is on: the small chrome icons only (back,
/// chevrons, close, filter, calendar, bell, cart, settings, edit, share,
/// info, search, mic, send, add, more, check, keyboard, camera, stop).
/// Every other icon keeps its own picture.
LivelyGlyph? livelyGlyphForIcon(String ayurName) => switch (ayurName) {
      'back' => LivelyGlyph.back,
      'chevronRight' => LivelyGlyph.forward,
      'chevronDown' => LivelyGlyph.chevronDown,
      'chevronUp' => LivelyGlyph.chevronUp,
      'close' => LivelyGlyph.close,
      'filter' => LivelyGlyph.filter,
      'appointment' => LivelyGlyph.calendar,
      'notifications' => LivelyGlyph.bell,
      'cart' => LivelyGlyph.cart,
      'settings' => LivelyGlyph.settings,
      'edit' => LivelyGlyph.edit,
      'share' => LivelyGlyph.share,
      'info' => LivelyGlyph.info,
      'search' => LivelyGlyph.search,
      'mic' => LivelyGlyph.mic,
      'send' => LivelyGlyph.send,
      'add' => LivelyGlyph.attach,
      'more' => LivelyGlyph.more,
      'check' => LivelyGlyph.check,
      'keyboard' => LivelyGlyph.type,
      'camera' => LivelyGlyph.camera,
      'stop' => LivelyGlyph.stop,
      _ => null,
    };

/// A glyph on a small tinted circle: the Lively back and close buttons of
/// plain top bars (the bar's IconButton keeps the 48 dp target).
class LivelyCircleGlyph extends StatelessWidget {
  final LivelyGlyph glyph;
  final Color fill;
  final Color ink;
  final double size;
  const LivelyCircleGlyph(this.glyph,
      {super.key, required this.fill, required this.ink, this.size = 36});

  @override
  Widget build(BuildContext context) => Container(
        key: ValueKey('lively-circle-${glyph.name}'),
        width: size,
        height: size,
        decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
        child: Center(child: LivelyGlyphIcon(glyph, size: 22, color: ink)),
      );
}
