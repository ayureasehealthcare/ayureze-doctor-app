import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:flutter/material.dart';

/// Home's Astra AI button: a round button that keeps clear of the stat
/// blocks under it (the wide "Astra AI" pill sat on the Earnings label).
/// The name stays as its tooltip and screen-reader label.
class AstraHomeButton extends StatelessWidget {
  final VoidCallback onPressed;
  const AstraHomeButton({super.key, required this.onPressed});

  static const String label = 'Astra AI';

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      key: const ValueKey('astra-home-button'),
      heroTag: 'astra-home-button',
      onPressed: onPressed,
      tooltip: label,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: AyurezeTheme.clayGreen,
      child: AppIcon(AppIcons.analytics, color: Colors.white),
    );
  }
}
