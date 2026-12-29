import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'app_look.dart';
import 'lively.dart';
import 'lively_theme.dart';

class AyurezeTheme {
  // Osler UI Kit Colors
  // The AyurEze palette (the same values as Clay in widgets/clay_ui.dart):
  // forest greens, brass/orange accents, a warm red, warm greys. The old
  // Osler names stay so every screen picks the palette up from here.
  static Color get oslerGray100 =>
      AppLook.pick(const Color(0xFF1D2722), const Color(0xFFE6EFE9)); // ink
  static Color get oslerGray50 => AppLook.pick(const Color(0xFF5D6862),
      const Color(0xFFA5B4AB)); // muted, AA (was 6A756E)
  static Color get oslerGray10 =>
      AppLook.pick(const Color(0xFFF1EEE4), const Color(0xFF24332B));

  static Color get healingGreen100 => LivelyUi.on && !AppLook.dark
      ? Lively.pine
      : AppLook.pick(
          const Color(0xFF1D4A36), const Color(0xFF9AD3B6)); // forest deep
  static Color get healingGreen50 => AppLook.pick(
      const Color(0xFF2F7A53), const Color(0xFF7CC4A0)); // clay green
  static Color get healingGreen10 =>
      AppLook.pick(const Color(0xFFEAF3EC), const Color(0xFF213A2E)); // mint

  static Color get remoteRed100 =>
      AppLook.pick(const Color(0xFF8A2C26), const Color(0xFFFFB4AB));
  static Color get remoteRed50 =>
      AppLook.pick(const Color(0xFFC2413A), const Color(0xFFFF8F84));
  static Color get remoteRed10 =>
      AppLook.pick(const Color(0xFFFBE7E5), const Color(0xFF3A1F1C));

  // Pending / warning: brass and orange.
  static Color get sunshineYellow100 =>
      AppLook.pick(const Color(0xFF8A4A1F), const Color(0xFFFFDDB8));
  // Warning text and icons: 0xFFB9531C passes WCAG AA on the surfaces and
  // under white text (0xFFF08A4B was 2.4:1). Same as the patient app orange.
  static Color get sunshineYellow50 =>
      AppLook.pick(const Color(0xFFB9531C), const Color(0xFFE9A86A));
  static Color get sunshineYellow10 =>
      AppLook.pick(const Color(0xFFFDEBDD), const Color(0xFF3A2C1A));

  // No violet or blue in the AyurEze look: brass and forest instead.
  static Color get caringViolet100 =>
      AppLook.pick(const Color(0xFF8A4A1F), const Color(0xFFFFDDB8));
  static Color get caringViolet50 => AppLook.pick(const Color(0xFFA3531B),
      const Color(0xFFE9A86A)); // AA brass (was B4602B)
  static Color get caringViolet10 =>
      AppLook.pick(const Color(0xFFF8EADF), const Color(0xFF3A2C1A));

  static Color get connectivityBlue100 =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  static Color get connectivityBlue50 =>
      AppLook.pick(const Color(0xFF2F7A53), const Color(0xFF7CC4A0));
  static Color get connectivityBlue10 =>
      AppLook.pick(const Color(0xFFEAF3EC), const Color(0xFF213A2E));

  // Private state for dynamic theme support
  // Light or dark lives in [AppLook] (lib/theme/app_look.dart); every token
  // below with a dark value is a getter that reads it.
  static bool get _isDark => AppLook.dark;
  static void updateThemeMode(bool value) => AppLook.dark = value;

  // Semantic Colors - Light Definitions
  // The warm AyurEze base shared with the patient app (see widgets/clay_ui.dart).
  static Color get lightCanvas => LivelyUi.on
      ? Lively.cream
      : AppLook.pick(const Color(0xFFF7F2E9), const Color(0xFF121915));
  static Color get lightSurface =>
      AppLook.pick(const Color(0xFFFFFCF7), const Color(0xFF1C2721));
  static Color get lightSurfaceMuted => LivelyUi.on
      ? Lively.soft
      : AppLook.pick(const Color(0xFFF1EEE4), const Color(0xFF24332B));
  static Color get lightBorder =>
      AppLook.pick(const Color(0xFFE9E2D3), const Color(0xFF2F3D35));
  /// A text field's outline: 3:1 against the field (WCAG 1.4.11), so the
  /// field reads as one (lightBorder, 1.2:1, did not).
  static Color get inputBorder =>
      AppLook.pick(const Color(0xFF8A948D), const Color(0xFF6F7F76));
  static Color get lightTextPrimary => LivelyUi.on
      ? Lively.ink
      : AppLook.pick(const Color(0xFF1D2722), const Color(0xFFE6EFE9));
  static Color get lightTextSecondary => LivelyUi.on
      ? Lively.muted
      : AppLook.pick(const Color(0xFF5F6B63), const Color(0xFFA5B4AB));

  /// Text in Manrope, headings in Lora (bundled in assets/fonts).
  static const String fontSans = 'Manrope';
  /// Headings: Lora, or the Lively grotesque when that look is on.
  static String get fontSerif => LivelyUi.on ? Lively.display : 'Lora';

  /// The raised green of the primary buttons and the edge under them.
  static const Color clayGreen = Color(0xFF2F7A53);
  static const Color clayEdge = Color(0xFF143B27);

  // Semantic Colors - Dark Definitions
  static const Color darkCanvas = Color(0xFF121915);
  static const Color darkSurface = Color(0xFF1C2721);
  static const Color darkSurfaceMuted = Color(0xFF24332B);
  static const Color darkBorder = Color(0xFF2F3D35);
  static const Color darkTextPrimary = Color(0xFFE6EFE9);
  static const Color darkTextSecondary = Color(0xFFA5B4AB);

  // Dynamic Getters
  static Color get canvas => _isDark ? darkCanvas : lightCanvas;
  // (Lively: lightCanvas is the cream page.)
  static Color get surface => _isDark ? darkSurface : lightSurface;
  static Color get surfaceMuted =>
      _isDark ? darkSurfaceMuted : lightSurfaceMuted;
  static Color get border => _isDark ? darkBorder : lightBorder;
  static Color get textPrimary => _isDark ? darkTextPrimary : lightTextPrimary;
  static Color get textSecondary =>
      _isDark ? darkTextSecondary : lightTextSecondary;

  // Aliases for backwards compatibility
  static Color get forestDeep => healingGreen100;
  static Color get forest => healingGreen50;
  static Color get moss => oslerGray50;
  static Color get lightGreen => healingGreen50;
  static Color get lightGreenSoft => healingGreen10;
  static Color get danger => remoteRed50;
  static Color get warning => sunshineYellow50;
  static Color get purple => caringViolet50;

  // Additional semantic getters
  static Color get surfaceDark => darkSurface;
  static Color get textMuted => darkTextSecondary;
  static Color get borderMuted => border;
  static Color get shadow =>
      _isDark ? const Color(0x66000000) : const Color(0x26000000);

  // Dynamic Icon/SVG Colors - ensures visibility in both modes
  static Color get iconPrimary => _isDark ? Colors.white : healingGreen100;
  static Color get iconSecondary => _isDark ? darkTextSecondary : oslerGray50;
  static Color get iconOnDark => _isDark ? Colors.white : Colors.white;
  static Color get iconOnLight => _isDark ? Colors.white : Colors.white;
  static Color get logoColor => _isDark ? Colors.white : Colors.white;

  /// Greens and red as fills under white text: deep in both looks.
  static Color get forestDeepFill => LivelyUi.on
      ? Lively.pine
      : AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF22603F));
  static Color get forestFill =>
      AppLook.pick(const Color(0xFF2F7A53), const Color(0xFF2E8257));
  static Color get dangerFill =>
      AppLook.pick(const Color(0xFFC2413A), const Color(0xFFB3261E));

  // Icon tile tones (IconTile, lib/widgets/icon_tile.dart): a soft tile,
  // the icon's ink on it and the two-tone body colour, per kind of thing.
  // Muted, earthy versions of each hue so they sit with the forest and
  // brass palette. Ink on tile is 5.2:1 or more and ink on body 3.3:1 or
  // more in both looks (test/icon_tile_test.dart checks 4.5 and 3).
  // Patients and appointments: dusty blue.
  static Color get toneBlueTile =>
      AppLook.pick(const Color(0xFFE4EDF8), const Color(0xFF24374D));
  static Color get toneBlueInk =>
      AppLook.pick(const Color(0xFF2F5F96), const Color(0xFFA8C8F0));
  static Color get toneBlueBody =>
      AppLook.pick(const Color(0xFFA9C6EC), const Color(0xFF3B5E86));
  // Prescriptions and medicines: sage green.
  static Color get toneGreenTile =>
      AppLook.pick(const Color(0xFFE2F1E6), const Color(0xFF1F3E2E));
  static Color get toneGreenInk =>
      AppLook.pick(const Color(0xFF2A6E4A), const Color(0xFF93D4B0));
  static Color get toneGreenBody =>
      AppLook.pick(const Color(0xFFA8D8B8), const Color(0xFF2F6A4B));
  // Therapy and programmes: saffron.
  static Color get toneSaffronTile =>
      AppLook.pick(const Color(0xFFFCEBD9), const Color(0xFF45311C));
  static Color get toneSaffronInk =>
      AppLook.pick(const Color(0xFF9A4A16), const Color(0xFFF2B57C));
  static Color get toneSaffronBody =>
      AppLook.pick(const Color(0xFFF5BE86), const Color(0xFF7A4E26));
  // Records and reports: lavender.
  static Color get toneLavenderTile =>
      AppLook.pick(const Color(0xFFEEE8F8), const Color(0xFF332B50));
  static Color get toneLavenderInk =>
      AppLook.pick(const Color(0xFF5E45A6), const Color(0xFFC6B6F2));
  static Color get toneLavenderBody =>
      AppLook.pick(const Color(0xFFCBBDF0), const Color(0xFF56478A));
  // Chat and calls: teal.
  static Color get toneTealTile =>
      AppLook.pick(const Color(0xFFDDF1EF), const Color(0xFF1A3D3A));
  static Color get toneTealInk =>
      AppLook.pick(const Color(0xFF1F6B66), const Color(0xFF86D3CB));
  static Color get toneTealBody =>
      AppLook.pick(const Color(0xFF97D6CF), const Color(0xFF2A6763));
  // Alerts and destructive actions: warm red.
  static Color get toneRedTile =>
      AppLook.pick(const Color(0xFFFBE6E3), const Color(0xFF47251F));
  static Color get toneRedInk =>
      AppLook.pick(const Color(0xFFA93A32), const Color(0xFFFFA79D));
  static Color get toneRedBody =>
      AppLook.pick(const Color(0xFFF2ABA3), const Color(0xFF7E3A33));
  // Everything else (settings, account, security): the forest.
  static Color get toneNeutralTile =>
      AppLook.pick(const Color(0xFFF1EEE4), const Color(0xFF2B3B32));
  static Color get toneNeutralInk =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  static Color get toneNeutralBody =>
      AppLook.pick(const Color(0xFFB9D7C4), const Color(0xFF3E5A4B));

  // Action button colors for dark/light mode
  static Color get actionButtonPrimary =>
      _isDark ? healingGreen50 : healingGreen100;
  static Color get actionButtonSecondary =>
      _isDark ? oslerGray50 : healingGreen50;

  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: 20,
    vertical: 16,
  );

  /// The app theme for the current look ([AppLook]): the AyurEze theme
  /// with light or dark colours. [isDarkMode] is kept for old callers.
  static ThemeData theme({bool isDarkMode = false}) => lightTheme();

  static ThemeData lightTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: healingGreen100,
      brightness: AppLook.brightness,
      primary: healingGreen50,
      secondary: oslerGray50,
      surface: lightSurface,
    ).copyWith(
      onPrimary: Colors.white,
      primaryContainer: healingGreen10,
      onPrimaryContainer: healingGreen100,
      secondary: caringViolet50,
      onSecondary: Colors.white,
      secondaryContainer: sunshineYellow10,
      onSecondaryContainer: sunshineYellow100,
      tertiary: sunshineYellow50,
      onTertiary: Colors.white,
      surface: lightSurface,
      onSurface: lightTextPrimary,
      onSurfaceVariant: lightTextSecondary,
      surfaceContainerLowest: AppLook.card,
      surfaceContainerLow: lightSurface,
      surfaceContainer: lightSurface,
      surfaceContainerHigh: lightSurface,
      surfaceContainerHighest: lightSurfaceMuted,
      surfaceTint: Colors.transparent,
      outline: AppLook.adapt(const Color(0xFFDDE3D9)),
      outlineVariant: lightBorder,
      error: remoteRed50,
      onError: Colors.white,
    );

    final round = BorderRadius.circular(24);
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Pages are transparent: every page route paints the warm mesh behind
      // its page (see ClayPageTransitionsBuilder), as on the home screen.
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: lightSurface,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: ClayPageTransitionsBuilder(),
        TargetPlatform.iOS: ClayPageTransitionsBuilder(),
        TargetPlatform.linux: ClayPageTransitionsBuilder(),
        TargetPlatform.macOS: ClayPageTransitionsBuilder(),
        TargetPlatform.windows: ClayPageTransitionsBuilder(),
        TargetPlatform.fuchsia: ClayPageTransitionsBuilder(),
      }),
      iconTheme: IconThemeData(color: healingGreen100, size: 22),
      primaryIconTheme: const IconThemeData(color: Colors.white, size: 22),
      dividerTheme:
          DividerThemeData(color: lightBorder, thickness: 1, space: 24),
      listTileTheme: ListTileThemeData(
        iconColor: healingGreen100,
        textColor: lightTextPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18))),
        titleTextStyle: TextStyle(
            fontFamily: fontSans,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: lightTextPrimary),
        subtitleTextStyle: TextStyle(
            fontFamily: fontSans, fontSize: 13, color: lightTextSecondary),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shadowColor: const Color(0x331D4A36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: AppLook.rim(1.0), width: 1.4),
        ),
        titleTextStyle: TextStyle(
            fontFamily: fontSerif,
            fontSize: 22,
            fontWeight: FontWeight.w500,
            color: lightTextPrimary),
        contentTextStyle: TextStyle(
            fontFamily: fontSans,
            fontSize: 15,
            height: 1.4,
            color: lightTextSecondary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: lightSurface,
        modalBackgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        dragHandleColor: lightBorder,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: healingGreen100,
        actionTextColor: const Color(0xFFFFD9B8),
        elevation: 4,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        contentTextStyle: const TextStyle(
            fontFamily: fontSans,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: Colors.white,
        unselectedLabelColor: lightTextSecondary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3D9468), Color(0xFF22603F)]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: clayEdge, offset: Offset(0, 3)),
          ],
        ),
        labelStyle: const TextStyle(
            fontFamily: fontSans, fontSize: 14, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(
            fontFamily: fontSans, fontSize: 14, fontWeight: FontWeight.w600),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? Colors.white : Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? clayGreen : lightBorder),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? clayGreen : AppLook.card),
        checkColor: WidgetStateProperty.all(Colors.white),
        side: BorderSide(
            color: AppLook.adapt(const Color(0xFFC9D2C6)), width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? clayGreen
                : AppLook.adapt(const Color(0xFFB9C4B8))),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: clayGreen,
        linearTrackColor: healingGreen10,
        circularTrackColor: Colors.transparent,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: healingGreen100,
        selectionColor: Color(0x552F7A53),
        selectionHandleColor: clayGreen,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: lightSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: TextStyle(
            fontFamily: fontSans, fontSize: 14, color: lightTextPrimary),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: lightCanvas,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(right: Radius.circular(28))),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: lightSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: round),
        headerBackgroundColor: healingGreen100,
        headerForegroundColor: Colors.white,
        headerHeadlineStyle: TextStyle(
            fontFamily: fontSerif, fontSize: 28, fontWeight: FontWeight.w500),
        dayStyle: const TextStyle(fontFamily: fontSans, fontSize: 14),
        todayBorder: const BorderSide(color: clayGreen),
        todayForegroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? Colors.white : clayGreen),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? clayGreen : null),
        yearBackgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? clayGreen : null),
        cancelButtonStyle:
            TextButton.styleFrom(foregroundColor: lightTextSecondary),
        confirmButtonStyle:
            TextButton.styleFrom(foregroundColor: healingGreen100),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: lightSurface,
        shape: RoundedRectangleBorder(borderRadius: round),
        dialBackgroundColor: healingGreen10,
        dialHandColor: clayGreen,
        hourMinuteColor: WidgetStateColor.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? healingGreen10
                : lightSurfaceMuted),
        hourMinuteTextColor: healingGreen100,
        dayPeriodColor: WidgetStateColor.resolveWith((s) =>
            s.contains(WidgetState.selected)
                ? healingGreen10
                : Colors.transparent),
        dayPeriodTextColor: healingGreen100,
        entryModeIconColor: healingGreen100,
        cancelButtonStyle:
            TextButton.styleFrom(foregroundColor: lightTextSecondary),
        confirmButtonStyle:
            TextButton.styleFrom(foregroundColor: healingGreen100),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected) ? clayGreen : AppLook.card),
          foregroundColor: WidgetStateProperty.resolveWith((s) =>
              s.contains(WidgetState.selected)
                  ? Colors.white
                  : healingGreen100),
          side: WidgetStateProperty.all(
              BorderSide(color: AppLook.adapt(const Color(0xFFDDE3D9)))),
          textStyle: WidgetStateProperty.all(const TextStyle(
              fontFamily: fontSans, fontWeight: FontWeight.w700)),
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: healingGreen100,
        collapsedIconColor: lightTextSecondary,
        textColor: lightTextPrimary,
        collapsedTextColor: lightTextPrimary,
        shape: Border(),
        collapsedShape: Border(),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: healingGreen100, borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(
            fontFamily: fontSans, fontSize: 13, color: Colors.white),
      ),
      badgeTheme: BadgeThemeData(
          backgroundColor: sunshineYellow50, textColor: Colors.white),
      cardColor: lightSurface,
      dividerColor: lightBorder,
      shadowColor: AppLook.adapt(const Color(0x16000000)),
      fontFamily: fontSans,
      textTheme:
          ThemeData.light().textTheme.apply(fontFamily: fontSans).copyWith(
                headlineLarge: TextStyle(
                  fontFamily: fontSerif,
                  fontSize: 32,
                  height: 1.1,
                  fontWeight: FontWeight.w500,
                  color: lightTextPrimary,
                ),
                headlineMedium: TextStyle(
                  fontFamily: fontSerif,
                  fontSize: 26,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: lightTextPrimary,
                ),
                titleLarge: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: lightTextPrimary,
                ),
                titleMedium: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: lightTextPrimary,
                ),
                bodyLarge: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: lightTextPrimary,
                ),
                bodyMedium: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: lightTextSecondary,
                ),
                labelLarge: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: healingGreen100, size: 22),
        actionsIconTheme: IconThemeData(color: healingGreen100, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: fontSerif,
          fontSize: 24,
          fontWeight: FontWeight.w500,
          color: lightTextPrimary,
        ),
      ),
      // Glass cards: near-white, a bright rim, no tint.
      cardTheme: CardThemeData(
        color: AppLook.adapt(const Color(0xF2FFFFFF)),
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shadowColor: AppLook.adapt(const Color(0x221D4A36)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppLook.rim(1.0), width: 1.2),
        ),
      ),
      // Raised green primary: a darker edge below the face.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: clayGreen,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppLook.adapt(const Color(0xFFB9C9BE)),
          minimumSize: const Size(64, 52),
          elevation: 3,
          shadowColor: clayEdge,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: fontSans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      // Glass secondary.
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppLook.card,
          foregroundColor: healingGreen100,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: AppLook.adapt(const Color(0xFFDDE3D9))),
          elevation: 1,
          shadowColor: const Color(0x331D4A36),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontFamily: fontSans,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: healingGreen100,
          textStyle: const TextStyle(
              fontFamily: fontSans, fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: clayGreen,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        hintStyle: TextStyle(
            fontFamily: fontSans,
            color: AppLook.adapt(const Color(0xFF8A948D)),
            fontSize: 15),
        labelStyle: TextStyle(
            fontFamily: fontSans, color: lightTextSecondary, fontSize: 15),
        floatingLabelStyle: TextStyle(
            fontFamily: fontSans, color: healingGreen100, fontSize: 15),
        prefixIconColor: lightTextSecondary,
        suffixIconColor: lightTextSecondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: inputBorder),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: lightBorder),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: healingGreen100, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: remoteRed50),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: BorderSide(color: remoteRed50, width: 1.4),
        ),
      ),
      // Chips like ClayChip: white glass, mint when selected.
      chipTheme: ChipThemeData(
        backgroundColor: AppLook.adapt(const Color(0xD9FFFFFF)),
        disabledColor: lightSurfaceMuted,
        selectedColor: healingGreen10,
        secondarySelectedColor: healingGreen10,
        checkmarkColor: healingGreen100,
        iconTheme: IconThemeData(color: healingGreen100, size: 16),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        labelStyle: TextStyle(
          fontFamily: fontSans,
          color: healingGreen100,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fontSans,
          color: healingGreen100,
          fontWeight: FontWeight.w700,
        ),
        brightness: AppLook.brightness,
        side: BorderSide(color: AppLook.rim(1.0)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
    return LivelyUi.on ? LivelyTheme.apply(base) : base;
  }

  /// The green hero panel at the top of a screen. Lively: a flat dark
  /// colour block, [lively] (white text stays AA on each dark block).
  static BoxDecoration heroDecoration(
      {LivelyBlock lively = LivelyBlock.deepGreen}) {
    if (LivelyUi.on) {
      assert(lively.isDark || AppLook.dark, 'hero text is white');
      return BoxDecoration(
          color: lively.fill,
          borderRadius: BorderRadius.circular(Lively.radiusCard));
    }
    return BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      gradient: const LinearGradient(
        colors: [Color(0xFF2E8257), Color(0xFF22603F)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      boxShadow: [
        BoxShadow(
          color: AppLook.adapt(const Color(0x22000000)),
          blurRadius: 24,
          offset: Offset(0, 16),
        ),
      ],
    );
  }

  static BoxDecoration panelDecoration() {
    if (LivelyUi.on) {
      return BoxDecoration(
        color: Lively.card,
        borderRadius: BorderRadius.circular(Lively.radiusCard),
        border: Border.all(color: Lively.card, width: 1.2),
        boxShadow: Lively.lift,
      );
    }
    return BoxDecoration(
      color: _isDark ? surface : AppLook.adapt(const Color(0xE6FFFFFF)),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: _isDark ? border : Colors.white, width: 1.2),
      boxShadow: [
        BoxShadow(
          color: AppLook.adapt(const Color(0x0F1D4A36)),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  /// A quieter glass panel (switch tracks, inset rows).
  static BoxDecoration mutedPanelDecoration() {
    if (LivelyUi.on) {
      return BoxDecoration(
        color: Lively.soft,
        borderRadius: BorderRadius.circular(Lively.radiusTile),
        border: Border.all(color: Lively.soft),
      );
    }
    if (_isDark) {
      return BoxDecoration(
        color: surfaceMuted,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: border),
      );
    }
    return BoxDecoration(
      color: AppLook.adapt(const Color(0xB8FFFFFF)),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppLook.rim(1.0), width: 1.2),
    );
  }

  static ThemeData darkTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: healingGreen100,
      brightness: Brightness.dark,
      primary: healingGreen50,
      secondary: oslerGray50,
      surface: darkSurface,
    ).copyWith(
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: darkTextPrimary,
      error: remoteRed50,
      onError: Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: darkCanvas,
      cardColor: darkSurface,
      dividerColor: darkBorder,
      shadowColor: const Color(0x40000000),
      fontFamily: fontSans,
      textTheme:
          ThemeData.dark().textTheme.apply(fontFamily: fontSans).copyWith(
                headlineLarge: const TextStyle(
                  fontSize: 32,
                  height: 1.05,
                  fontWeight: FontWeight.w700,
                  color: darkTextPrimary,
                ),
                headlineMedium: const TextStyle(
                  fontSize: 24,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  color: darkTextPrimary,
                ),
                titleLarge: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: darkTextPrimary,
                ),
                titleMedium: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: darkTextPrimary,
                ),
                bodyLarge: const TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: darkTextPrimary,
                ),
                bodyMedium: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: darkTextSecondary,
                ),
                labelLarge: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: darkTextPrimary,
                ),
              ),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkTextPrimary,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: darkTextPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: healingGreen50,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: healingGreen50,
          side: BorderSide(color: healingGreen50, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkSurfaceMuted,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: healingGreen50, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: remoteRed50),
        ),
        hintStyle: const TextStyle(color: darkTextSecondary),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: darkBorder)),
      ),
      iconTheme: const IconThemeData(color: darkTextPrimary),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: darkSurface,
        selectedItemColor: healingGreen50,
        unselectedItemColor: darkTextSecondary,
      ),
      drawerTheme: const DrawerThemeData(backgroundColor: darkSurface),
      dialogTheme: DialogThemeData(
          backgroundColor: darkSurface,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: healingGreen50, foregroundColor: Colors.white),
      chipTheme: ChipThemeData(
          backgroundColor: darkSurfaceMuted,
          labelStyle: const TextStyle(color: darkTextPrimary)),
      tabBarTheme: TabBarThemeData(
          labelColor: healingGreen50, unselectedLabelColor: darkTextSecondary),
    );
  }

  static BoxDecoration darkPanelDecoration() {
    return BoxDecoration(
      color: const Color(0xFF2D2D2D),
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: const Color(0xFF4D4D4D)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x30000000),
          blurRadius: 18,
          offset: Offset(0, 10),
        ),
      ],
    );
  }

  static InputDecoration textFieldDecoration(
      {String? labelText, String? hintText}) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: healingGreen100, width: 2),
      ),
      filled: true,
      fillColor: surface,
      labelStyle: TextStyle(color: textSecondary, fontSize: 14),
      hintStyle: TextStyle(color: textSecondary.withOpacity(0.6), fontSize: 14),
    );
  }
}
