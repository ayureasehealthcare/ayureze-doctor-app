// Shared by the screen gallery files (test/gallery/*_gallery_test.dart):
// real fonts, a PNG of the test screen, and a gallery test per shot.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart' show ChipAttributes, EditableText, Element, Text;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/lively.dart';
import 'package:flutter_test/flutter_test.dart';

/// Render variant, from GALLERY_VARIANT (comma separated): mid (text
/// 1.3x), large (text 1.5x), huge (text 2.0x), small (360 dp wide), dark
/// (dark look), lively (the Lively look, flag doctor_lively_ui_enabled).
/// Variant
/// shots go to
/// build/gallery-<variant>/.
final galleryVariant = (Platform.environment['GALLERY_VARIANT'] ?? '')
    .split(',')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toSet();
final galleryDir = galleryVariant.isEmpty
    ? 'build/gallery'
    : 'build/gallery-${(galleryVariant.toList()..sort()).join('-')}';

bool _fontsLoaded = false;

/// The test engine draws text in a box font unless real fonts are loaded.
Future<void> loadFonts() async {
  if (_fontsLoaded) return;
  _fontsLoaded = true;
  final h = Platform.environment['HOME'] ?? '';
  final sdk =
      Platform.environment['FLUTTER_ROOT'] ?? '$h/.local/flutter-sdk/flutter';
  final material = '$sdk/bin/cache/artifacts/material_fonts';
  // Copies with Devanagari merged in (see the patient app's
  // tool/flow_fonts_merge.py), so Hindi isn't drawn as boxes.
  final merged = '$h/.local/flowfonts';
  String pick(String name, String original) =>
      File('$merged/$name').existsSync() ? '$merged/$name' : original;
  Future<void> family(String name, Iterable<String> files) async {
    final loader = FontLoader(name);
    var any = false;
    for (final f in files) {
      final file = File(f);
      if (!file.existsSync()) continue;
      any = true;
      loader.addFont(Future.value(
          ByteData.view(Uint8List.fromList(file.readAsBytesSync()).buffer)));
    }
    if (any) await loader.load();
  }

  for (final fam in ['Manrope', 'Lora']) {
    await family(fam, [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        pick('$fam-$w.ttf', 'assets/fonts/$fam-$w.ttf'),
    ]);
  }
  await family('BricolageGrotesque', [
    for (final w in ['700', '800']) 'assets/fonts/BricolageGrotesque-$w.ttf',
  ]);
  await family('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      pick('Roboto-$w.ttf', '$material/Roboto-$w.ttf'),
  ]);
  await family('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
}

/// GALLERY_AUDIT=1: each shot also reports tap targets under 48 dp and
/// text under WCAG AA contrast (printed, not failing the shot).
final galleryAudit = Platform.environment['GALLERY_AUDIT'] == '1';

Future<void> audit(WidgetTester tester, String name) async {
  if (!galleryAudit) return;
  final drawn = _DrawnContrast(tester);
  await drawn.capture();
  // Chips: always measured as drawn.
  final chipLabels = <String>{};
  for (final e in find
      .descendant(
          of: find.byWidgetPredicate((w) => w is ChipAttributes),
          matching: find.byType(Text))
      .evaluate()) {
    final text = (e.widget as Text).data ?? '';
    chipLabels.add(text);
    final ratio = drawn.of(e);
    if (ratio != null && ratio < 4.5) {
      // ignore: avoid_print
      print('AUDIT $name chip "$text": drawn contrast '
          '${ratio.toStringAsFixed(2)} < 4.5');
    }
  }
  for (final (label, g) in [
    ('tap', androidTapTargetGuideline),
    ('contrast', textContrastGuideline),
  ]) {
    final r = await g.evaluate(tester);
    if (r.passed) continue;
    var reason = r.reason ?? '';
    if (label == 'contrast') {
      // Flutter's guideline can place a node's text in the wrong spot
      // (nodes inside scrolled lists, ratio-2 screens: "Mild" on
      // 04-ayurveda, the date on 03-home-patients). Each report is
      // checked again on the pixels the text is drawn on; it stays only
      // if the drawn text is under 4.5:1 too.
      final kept = <String>[];
      for (final block in reason.split(RegExp(r'(?=SemanticsNode#)'))) {
        // A text field's node covers its border and label too, so its
        // typed value is measured on the field's own text box.
        final field = block.contains('isTextField')
            ? RegExp(r'value: "([^"]*)"').firstMatch(block)
            : null;
        final m = field ?? RegExp(r'label: "([^"]*)"').firstMatch(block);
        if (m == null) {
          if (block.contains('SemanticsNode#')) kept.add(block);
          continue;
        }
        // The report escapes line breaks ("Personal\\nInformation").
        final text = m.group(1)!.replaceAll(r'\n', '\n');
        if (chipLabels.contains(text)) continue;
        final shown = field != null
            ? find.byWidgetPredicate(
                (w) => w is EditableText && w.controller.text == text)
            : find.text(text, findRichText: true);
        final ratios = [
          for (final e in shown.evaluate())
            if (drawn.of(e) case final v?) v,
        ];
        if (ratios.isEmpty) {
          kept.add(block);
        } else if (ratios.reduce(math.min) < 4.5) {
          kept.add('$block(drawn: ${ratios.reduce(math.min).toStringAsFixed(2)})\n');
        }
      }
      if (kept.isEmpty) continue;
      reason = kept.join();
    }
    // ignore: avoid_print
    print('AUDIT $name $label:\n$reason');
  }
}

/// Contrast of text as drawn: the darkest against the lightest pixel in
/// the text's own painted box on a screenshot (device pixels).
class _DrawnContrast {
  final WidgetTester tester;
  _DrawnContrast(this.tester);
  ByteData? _data;
  late int _w, _h;
  late double _dpr;

  Future<void> capture() async {
    final view = tester.view;
    _dpr = view.devicePixelRatio;
    _w = view.physicalSize.width.toInt();
    _h = view.physicalSize.height.toInt();
    final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
    await tester.runAsync(() async {
      final image = await layer.toImage(Offset.zero & view.physicalSize);
      _data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
    });
  }

  static double _lum(int r, int g, int b) {
    double c(int v) {
      final x = v / 255;
      return x <= 0.03928
          ? x / 12.92
          : math.pow((x + 0.055) / 1.055, 2.4) as double;
    }

    return 0.2126 * c(r) + 0.7152 * c(g) + 0.0722 * c(b);
  }

  /// Null when [e] is not laid out or not fully on the screen.
  double? of(Element e) {
    final data = _data;
    final box = e.renderObject;
    if (data == null || box is! RenderBox || !box.hasSize || !box.attached) {
      return null;
    }
    final r = box.localToGlobal(Offset.zero) & box.size;
    final p = Rect.fromLTRB(
        r.left * _dpr, r.top * _dpr, r.right * _dpr, r.bottom * _dpr);
    if (p.top < 0 || p.left < 0 || p.bottom > _h || p.right > _w) return null;
    if (p.width < 1 || p.height < 1) return null;
    var lo = 2.0, hi = -1.0;
    for (var y = p.top.ceil(); y < p.bottom.floor(); y++) {
      for (var x = p.left.ceil(); x < p.right.floor(); x++) {
        final i = (y * _w + x) * 4;
        final l = _lum(data.getUint8(i), data.getUint8(i + 1),
            data.getUint8(i + 2));
        if (l < lo) lo = l;
        if (l > hi) hi = l;
      }
    }
    if (hi < 0) return null;
    return (hi + 0.05) / (lo + 0.05);
  }
}

/// Saves what is on the test screen as build/gallery/[name].png.
Future<void> shoot(WidgetTester tester, String name) async {
  await tester.pump();
  final view = tester.view;
  // The root layer already scales by the device pixel ratio, so the
  // physical size at ratio 1 is the whole screen.
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(Offset.zero & view.physicalSize);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$galleryDir/$name.png')
      ..parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void shot(String name, Future<void> Function(WidgetTester) open) {
  testWidgets(name, (tester) async {
    await tester.runAsync(loadFonts);
    if (galleryVariant.contains('dark')) {
      AppLook.dark = true;
      addTearDown(() => AppLook.dark = false);
    }
    livelyForGallery();
    await open(tester);
    await tester.pumpAndSettle();
    await audit(tester, name);
    await shoot(tester, name);
  });
}

/// A phone screen of [s] logical pixels at ratio 1.
void size(WidgetTester t, Size s) {
  t.view.physicalSize =
      galleryVariant.contains('small') ? Size(360, s.height) : s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final scale = galleryVariant.contains('huge')
      ? 2.0
      : galleryVariant.contains('large')
          ? 1.5
          : galleryVariant.contains('mid')
              ? 1.3
              : null;
  if (scale != null) {
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }
  if (galleryVariant.contains('dark')) {
    AppLook.dark = true;
    addTearDown(() => AppLook.dark = false);
  }
  livelyForGallery();
}

/// The `lively` variant turns the Lively look on for the shot.
void livelyForGallery() {
  if (!galleryVariant.contains('lively')) return;
  LivelyUi.debugOverride = true;
  addTearDown(() => LivelyUi.debugOverride = null);
}
