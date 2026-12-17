import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Like `find.byIcon`, but also finds an [AppIcon] that draws an AyurEze
/// icon for [icon] (it has no [Icon] inside then). An [AppIcon] with no
/// AyurEze icon draws a plain [Icon], which the first case finds, so each
/// icon on screen matches once.
Finder findIcon(IconData icon) => find.byWidgetPredicate(
    (w) =>
        (w is Icon && w.icon == icon) ||
        (w is AppIcon && w.icon == icon && ayurIconFor(icon) != null),
    description: 'icon $icon');
