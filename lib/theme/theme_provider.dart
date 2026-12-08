import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/theme/ayureze_theme.dart';

/// Kept for old callers: light or dark now lives in [AppLook] and the
/// doctor's choice in [AppLookChoice] (follow the phone, light or dark).
class ThemeProvider extends ChangeNotifier {
  ThemeProvider() {
    AppLookChoice.mode.addListener(notifyListeners);
  }

  bool get isDarkMode => AppLook.dark;

  Future<void> toggleDarkMode() => setDarkMode(!AppLook.dark);

  Future<void> setDarkMode(bool value) =>
      AppLookChoice.set(value ? AppLookMode.dark : AppLookMode.light);

  ThemeData get theme => AyurezeTheme.theme();

  @override
  void dispose() {
    AppLookChoice.mode.removeListener(notifyListeners);
    super.dispose();
  }
}
