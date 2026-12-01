import 'package:flutter/material.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';

enum OslerButtonStyle { primary, secondary, outline, ghost }

/// The app-wide button, drawn as a raised clay button: green for primary,
/// glass (white) for the others, red text for a red [customColor].
///
/// It fills the width it is given; inside a Row (unbounded width) it sizes
/// to its label instead of throwing.
class OslerButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final OslerButtonStyle style;
  final bool isLoading;
  final IconData? icon;
  final Color? customColor;

  const OslerButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.style = OslerButtonStyle.primary,
    this.isLoading = false,
    this.icon,
    this.customColor,
  });

  /// The clay tone for a style and an optional colour.
  static ClayTone toneFor(OslerButtonStyle style, Color? customColor) {
    if (customColor != null) {
      final c = customColor.toARGB32();
      if (c == AyurezeTheme.remoteRed50.toARGB32() ||
          c == AyurezeTheme.remoteRed100.toARGB32() ||
          c == AyurezeTheme.danger.toARGB32()) {
        return ClayTone.danger;
      }
      if (c == AyurezeTheme.sunshineYellow50.toARGB32()) return ClayTone.orange;
      return ClayTone.green;
    }
    return style == OslerButtonStyle.primary ? ClayTone.green : ClayTone.white;
  }

  @override
  Widget build(BuildContext context) {
    return ClayButton(
      label: text,
      icon: icon,
      tone: toneFor(style, customColor),
      expand: true,
      loading: isLoading,
      onPressed: isLoading ? null : onPressed,
    );
  }
}
