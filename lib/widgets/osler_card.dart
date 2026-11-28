import 'package:flutter/material.dart';
import 'package:doctro/theme/ayureze_theme.dart';

/// The app-wide card: frosted glass with a bright rim and a soft green
/// shadow (the AyurEze look shared with the patient app).
class OslerCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final bool showBorder;

  const OslerCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(24);
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F1D4A36), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Material(
        color: backgroundColor ?? AyurezeTheme.panelDecoration().color,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            padding: padding ?? const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: showBorder
                  ? Border.all(
                      color: AyurezeTheme.panelDecoration().border!.top.color,
                      width: 1.2)
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
