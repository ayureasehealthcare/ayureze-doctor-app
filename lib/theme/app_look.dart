import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light or dark: which look the app paints. [AppLookScope] below
/// sets it at the app root from the phone's setting or the patient's choice
/// and rebuilds every screen when it changes. Every colour token below is a
/// getter that reads it, so screens never test for dark themselves.
abstract class AppLook {
  static bool dark = false;

  /// [light] in the light look, [dark] in the dark look.
  static Color pick(Color light, Color dark) => AppLook.dark ? dark : light;

  /// A fixed colour written for the light look, adapted to the current
  /// look. In dark: pale tints (lightness above 0.62) become deep tints of
  /// the same hue, near-black inks become near-white, and mid tones (brand
  /// fills, deep greens, accents) stay. Alpha is kept.
  static Color adapt(Color c) {
    if (!dark) return c;
    final hsl = HSLColor.fromColor(c);
    final l = hsl.lightness;
    if (l > 0.62) {
      // 1.0 -> 0.13, 0.62 -> 0.24: a tint on a dark card stays a tint.
      final nl = 0.13 + (1 - l) * 0.29;
      return hsl
          .withLightness(nl)
          .withSaturation((hsl.saturation * 0.45).clamp(0.0, 1.0))
          .toColor();
    }
    if (l < 0.19) {
      // Inks (near-black text): 0.0 -> 0.92, 0.19 -> 0.81. Deep brand
      // greens (0.2 and up) are fills under white text and stay.
      return hsl
          .withLightness(0.92 - l * 0.6)
          .withSaturation((hsl.saturation * 0.6).clamp(0.0, 1.0))
          .toColor();
    }
    return c;
  }

  /// The card/sheet fill: white in light, a raised green-grey in dark.
  static Color get card =>
      pick(const Color(0xFFFFFFFF), const Color(0xFF1C2721));

  /// A frosted fill: white at [alpha] in light; the dark card at a little
  /// more opacity in dark, so words on it stay clear.
  static Color glass(double alpha) => dark
      ? const Color(0xFF1C2721)
          .withValues(alpha: (alpha + 0.15).clamp(0.0, 1.0))
      : Colors.white.withValues(alpha: alpha);

  /// A light rim (card borders, raised edges): white at [alpha] in light, a
  /// faint light line in dark.
  static Color rim(double alpha) => dark
      ? Colors.white.withValues(alpha: alpha * 0.1)
      : Colors.white.withValues(alpha: alpha);

  /// Light or dark, for the theme.
  static Brightness get brightness => dark ? Brightness.dark : Brightness.light;

  /// Status and navigation bars: transparent, icons readable on the page.
  static SystemUiOverlayStyle get systemBars => SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            dark ? const Color(0xFF121915) : const Color(0xFFFFFFFF),
        systemNavigationBarIconBrightness:
            dark ? Brightness.light : Brightness.dark,
      );
}


/// How the app looks: follow the phone, or always light / always dark.
enum AppLookMode { system, light, dark }

/// The patient's light/dark choice (Settings > Appearance), kept on the
/// phone. [AppLookScope] applies it.
abstract class AppLookChoice {
  static const _k = 'app_look_mode';

  static final ValueNotifier<AppLookMode> mode =
      ValueNotifier(AppLookMode.system);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_k);
    mode.value = AppLookMode.values
        .firstWhere((m) => m.name == saved, orElse: () => AppLookMode.system);
  }

  static Future<void> set(AppLookMode value) async {
    mode.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_k, value.name);
  }

  @visibleForTesting
  static void reset() => mode.value = AppLookMode.system;
}

/// Sits above the MaterialApp. Works out light or dark from the patient's
/// choice and the phone's setting, sets [AppLook.dark] and, when it
/// changes, rebuilds every screen (the colour tokens are read in build) and
/// sets the status and navigation bar icons to match. Page state is kept.
class AppLookScope extends StatefulWidget {
  final Widget child;
  const AppLookScope({super.key, required this.child});

  @override
  State<AppLookScope> createState() => _AppLookScopeState();
}

class _AppLookScopeState extends State<AppLookScope>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppLookChoice.mode.addListener(_update);
    _apply(_wantDark(), rebuild: false);
  }

  @override
  void dispose() {
    AppLookChoice.mode.removeListener(_update);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _update();

  bool _wantDark() => switch (AppLookChoice.mode.value) {
        AppLookMode.light => false,
        AppLookMode.dark => true,
        AppLookMode.system =>
          WidgetsBinding.instance.platformDispatcher.platformBrightness ==
              Brightness.dark,
      };

  void _update() {
    final dark = _wantDark();
    if (dark != AppLook.dark) _apply(dark, rebuild: true);
  }

  void _apply(bool dark, {required bool rebuild}) {
    AppLook.dark = dark;
    SystemChrome.setSystemUIOverlayStyle(AppLook.systemBars);
    if (!rebuild || !mounted) return;
    setState(() {});
    // Widgets that did not change still paint old colours: mark the whole
    // tree for a rebuild (as a hot reload does), keeping state.
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppLook.systemBars,
        child: widget.child,
      );
}
