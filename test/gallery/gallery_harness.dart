// Shared by the screen gallery files (test/gallery/*_gallery_test.dart):
// real fonts, a PNG of the test screen, and a gallery test per shot.
import 'dart:io';
import 'dart:ui' as ui;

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
  for (final (label, g) in [
    ('tap', androidTapTargetGuideline),
    ('contrast', textContrastGuideline),
  ]) {
    final r = await g.evaluate(tester);
    // ignore: avoid_print
    if (!r.passed) print('AUDIT $name $label:\n${r.reason}');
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
