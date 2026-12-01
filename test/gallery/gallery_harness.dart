// Shared by the screen gallery files (test/gallery/*_gallery_test.dart):
// real fonts, a PNG of the test screen, and a gallery test per shot.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const galleryDir = 'build/gallery';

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

  for (final fam in ['Inter', 'Newsreader']) {
    await family(fam, [
      for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
        pick('$fam-$w.ttf', 'assets/fonts/$fam-$w.ttf'),
    ]);
  }
  await family('Roboto', [
    for (final w in ['Regular', 'Medium', 'Bold'])
      pick('Roboto-$w.ttf', '$material/Roboto-$w.ttf'),
  ]);
  await family('MaterialIcons', ['$material/MaterialIcons-Regular.otf']);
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
    await open(tester);
    await tester.pumpAndSettle();
    await shoot(tester, name);
  });
}

/// A phone screen of [s] logical pixels at ratio 1.
void size(WidgetTester t, Size s) {
  t.view.physicalSize = s;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}
