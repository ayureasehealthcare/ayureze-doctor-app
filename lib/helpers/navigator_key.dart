import 'package:flutter/material.dart';

/// The app's root navigator, for navigation from places without a
/// BuildContext (notifications, network interceptors).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
