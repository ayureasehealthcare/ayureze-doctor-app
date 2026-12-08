import 'package:flutter/cupertino.dart';
import 'package:doctro/theme/app_look.dart';

// The AyurEze palette (see Clay in widgets/clay_ui.dart).
const Color colorWhite = Color(0xFFFFFFFF);
Color get colorBlack => AppLook.adapt(const Color(0xFF1D2722));
const Color black = Color(0x12000000);

// Backgrounds
Color get cardColor => AppLook.adapt(const Color(0xFFFFFCF7));
Color get scaffoldBg => AppLook.adapt(const Color(0xFFF7F2E9));
Color get cardBorder => AppLook.adapt(const Color(0xFFE9E2D3));

// Text
Color get subheading =>
    AppLook.pick(const Color(0xFF5F6B63), const Color(0xFFA5B4AB));
Color get hintColor => AppLook.adapt(const Color(0xFF1D2722));
Color get passwordVisibility =>
    AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
Color get ForgotPasswordScreen =>
    AppLook.pick(const Color(0xFF1D4A36), const Color(0xFF9AD3B6));

// Brand colors
const Color loginButton = Color(0xFF2F7A53);
const Color colorButton = Color(0xFF2F7A53);
Color get imageBorder => AppLook.adapt(const Color(0xFFEAF3EC));
Color get tabBar => AppLook.adapt(const Color(0xFFF1EEE4));
Color get divider => AppLook.adapt(const Color(0xFFE9E2D3));

// Status Colors
const Color status = Color(0xFF2F7A53);
const Color statusCancel = Color(0xFFC2413A);
const Color red = Color(0xFFC2413A);
const Color orange = Color(0xFFF08A4B);
const Color green = Color(0xFF2F7A53);

// Astra AI Branding (Preserved)
const Color purple = Color(0xFF2F7A53);
const Color deepPurple = Color(0xFF1D4A36);

// Legacy/Other
Color get darkGrey =>
    AppLook.pick(const Color(0xFF5F6B63), const Color(0xFFA5B4AB));
Color get grey =>
    AppLook.pick(const Color(0xFF5D6862), const Color(0xFFA5B4AB));
Color get tealAccent => AppLook.adapt(const Color(0xFFEAF3EC));
Color get back => AppLook.adapt(const Color(0xFFF7F2E9));

Color get cardText => AppLook.adapt(const Color(0xFF1D2722));
const Color card = Color(0xFF1D4A36);
Color get text => AppLook.adapt(const Color(0xFF1D2722));
const Color blackOpacity = Color(0x54000000);
const Color transparent = Color(0x00000000);
