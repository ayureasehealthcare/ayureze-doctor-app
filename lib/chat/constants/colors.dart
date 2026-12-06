import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';

/// Chat colours in the AyurEze palette (see Clay in widgets/clay_ui.dart).
class ColorConstants {
  static const themeColor = Color(0xFF2F7A53);
  static Color get primaryColor =>
      AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));
  static Color get greyColor =>
      AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
  static Color get greyColor2 => AppLook.adapt(const Color(0xFFF1EEE4));
  static Color get black => AppLook.adapt(const Color(0xFF1D2722));
}
