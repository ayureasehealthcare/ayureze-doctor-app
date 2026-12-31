// The Material theme of the Lively look (theme/lively.dart): the AyurEze
// theme with Lively type, colours and shapes laid over it. Used only when
// [LivelyUi.on]; flag off, AyurezeTheme.lightTheme() is returned as is.

import 'package:flutter/material.dart';

import 'app_look.dart';
import 'lively.dart';
import 'lively_glyphs.dart';

abstract class LivelyTheme {
  LivelyTheme._();

  static ThemeData apply(ThemeData base) {
    final pine = Lively.pine;
    final pineInk = Lively.pineInk;
    final ink = Lively.ink;
    final muted = Lively.muted;
    final card = Lively.card;
    final pill = RoundedRectangleBorder(borderRadius: BorderRadius.circular(999));
    TextStyle head(double size, [FontWeight w = FontWeight.w800]) =>
        Lively.heading(size, color: ink, weight: w);
    final text = base.textTheme.copyWith(
      displayLarge: head(44),
      displayMedium: head(38),
      displaySmall: head(34),
      headlineLarge: head(32),
      headlineMedium: head(26),
      headlineSmall: head(22),
      titleLarge: head(20),
    );
    final scheme = base.colorScheme.copyWith(
      primary: pine,
      onPrimary: Colors.white,
      primaryContainer: LivelyBlock.mint.fill,
      onPrimaryContainer: LivelyBlock.mint.ink,
      secondary: LivelyBlock.orange.fill,
      onSecondary: LivelyBlock.orange.ink,
      secondaryContainer: LivelyBlock.yellow.fill,
      onSecondaryContainer: LivelyBlock.yellow.ink,
      tertiary: LivelyBlock.blue.fill,
      onTertiary: LivelyBlock.blue.ink,
      surface: card,
      onSurface: ink,
      onSurfaceVariant: muted,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: card,
      surfaceContainerHigh: card,
      surfaceContainerHighest: Lively.soft,
      outlineVariant: Lively.line,
      error: Lively.urgent,
    );
    final buttonText = TextStyle(
        fontFamily: 'Manrope', fontSize: 15.5, fontWeight: FontWeight.w800);
    return base.copyWith(
      colorScheme: scheme,
      textTheme: text,
      canvasColor: card,
      cardColor: card,
      iconTheme: IconThemeData(color: pineInk, size: 22),
      appBarTheme: base.appBarTheme.copyWith(
        foregroundColor: ink,
        iconTheme: IconThemeData(color: pineInk, size: 22),
        actionsIconTheme: IconThemeData(color: pineInk, size: 22),
        titleTextStyle: head(24),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: card,
        shadowColor: const Color(0x220F3D2E),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Lively.radiusCard)),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        titleTextStyle: head(22),
        contentTextStyle: TextStyle(
            fontFamily: 'Manrope', fontSize: 15, height: 1.4, color: muted),
      ),
      // Small details (owner, 31 Dec): sheet handles, the toast, hairlines,
      // badges, menus, the time picker and the top bars' back button in
      // the Lively look. Look only.
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: Lively.cream,
        modalBackgroundColor: Lively.cream,
        dragHandleColor: pineInk.withValues(alpha: 0.35),
        dragHandleSize: const Size(44, 5),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
      ),
      snackBarTheme: base.snackBarTheme.copyWith(
        backgroundColor: pine,
        actionTextColor: LivelyBlock.yellow.fill,
        behavior: SnackBarBehavior.floating,
        elevation: 2,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        contentTextStyle: const TextStyle(
            fontFamily: 'Manrope',
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white),
        closeIconColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      dividerTheme: base.dividerTheme
          .copyWith(color: Lively.line, thickness: 1, space: 1),
      badgeTheme: base.badgeTheme.copyWith(
        backgroundColor: Lively.eyebrow,
        textColor: AppLook.pick(Colors.white, const Color(0xFF2B0F04)),
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        textStyle: TextStyle(
            fontFamily: 'Manrope', fontSize: 15, color: ink),
      ),
      timePickerTheme: base.timePickerTheme.copyWith(
        backgroundColor: card,
        dialHandColor: pine,
        dialBackgroundColor: Lively.soft,
        hourMinuteShape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) => LivelyCircleGlyph(LivelyGlyph.back,
            fill: Lively.soft, ink: pineInk),
        closeButtonIconBuilder: (_) => LivelyCircleGlyph(LivelyGlyph.close,
            fill: Lively.soft, ink: pineInk),
      ),
      tabBarTheme: base.tabBarTheme.copyWith(
        labelColor: Colors.white,
        unselectedLabelColor: ink,
        indicator: BoxDecoration(
            color: pine, borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(
            fontFamily: 'Manrope', fontSize: 14, fontWeight: FontWeight.w800),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? pine : Lively.soft),
        trackOutlineColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? pine : Lively.muted),
      ),
      checkboxTheme: base.checkboxTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? pine : card),
        side: BorderSide(color: muted, width: 1.6),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? pine : muted),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: pineInk,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(3),
        linearTrackColor: LivelyBlock.mint.fill,
        circularTrackColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: pine,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const CircleBorder(),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: pine,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Lively.soft,
          disabledForegroundColor: muted,
          minimumSize: const Size(64, 52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: pine,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: card,
          foregroundColor: pineInk,
          minimumSize: const Size(64, 52),
          side: BorderSide(color: pineInk, width: 1.4),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: pill,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: pineInk,
          minimumSize: const Size(48, 48),
          shape: pill,
          textStyle: buttonText.copyWith(fontSize: 15),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? pine : card),
          foregroundColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.selected) ? Colors.white : ink),
          side: WidgetStateProperty.all(BorderSide(color: Lively.line)),
          shape: WidgetStateProperty.all(pill),
          textStyle: WidgetStateProperty.all(TextStyle(
              fontFamily: 'Manrope', fontWeight: FontWeight.w800)),
        ),
      ),
      inputDecorationTheme: base.inputDecorationTheme.copyWith(
        fillColor: card,
        floatingLabelStyle:
            TextStyle(fontFamily: 'Manrope', color: pineInk, fontSize: 15),
        border: _field(AppLook.pick(
            const Color(0xFF7C8C83), const Color(0xFF6F7F76))),
        enabledBorder: _field(AppLook.pick(
            const Color(0xFF7C8C83), const Color(0xFF6F7F76))),
        focusedBorder: _field(pineInk, 2),
        disabledBorder: _field(Lively.line),
        errorBorder: _field(Lively.urgent),
        focusedErrorBorder: _field(Lively.urgent, 2),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: card,
        // Selected: the mint block with a dark tick (screens draw chip
        // labels in the ink colour, so a dark fill would hide them).
        selectedColor: LivelyBlock.mint.fill,
        secondarySelectedColor: LivelyBlock.mint.fill,
        checkmarkColor: LivelyBlock.mint.ink,
        labelStyle: TextStyle(
            fontFamily: 'Manrope', color: ink, fontWeight: FontWeight.w700),
        secondaryLabelStyle: TextStyle(
            fontFamily: 'Manrope', color: ink, fontWeight: FontWeight.w800),
        side: BorderSide(color: Lively.line),
        shape: pill,
      ),
      drawerTheme: base.drawerTheme.copyWith(backgroundColor: Lively.cream),
      datePickerTheme: base.datePickerTheme.copyWith(
        headerBackgroundColor: pine,
        headerHeadlineStyle: head(28),
        todayBorder: BorderSide(color: pineInk),
        dayBackgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? pine : null),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
            color: pine, borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(
            fontFamily: 'Manrope', fontSize: 13, color: Colors.white),
      ),
    );
  }

  static OutlineInputBorder _field(Color c, [double width = 1.2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(Lively.radiusField),
        borderSide: BorderSide(color: c, width: width),
      );
}
