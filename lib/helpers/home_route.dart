import 'package:flutter/widgets.dart';

/// Whether [route] is the doctor's home: the named `loginHome` route, or the
/// first route (the app opens on the home without a route name).
bool isHomeRoute(Route<dynamic> route) =>
    route.isFirst || route.settings.name == 'loginHome';

/// Pops back to the home already on the stack, so screens that finish
/// (profile saved, language changed) never pile a second home on top.
void popToHome(BuildContext context) =>
    Navigator.of(context).popUntil(isHomeRoute);
