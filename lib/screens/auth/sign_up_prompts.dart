import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/screens/auth/forgotpassword.dart';
import 'package:doctro/screens/auth/signup.dart';
import 'package:doctro/theme/motion.dart';
import 'package:flutter/material.dart';

/// Sign-up met an e-mail that already has a sign-in and the entered password
/// didn't open it. Says nothing more about the account; offers a reset.
Future<void> showExistingSignInDialog(BuildContext context) {
  final d = DeskStrings.of(context);
  return showPolishedDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      content: Text(d(DeskStrings.prExistingWrongPassword)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(d(DeskStrings.cancel))),
        TextButton(
          onPressed: () {
            Navigator.pop(dialog);
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => ForgotPasswordScreen()));
          },
          child: Text(d(DeskStrings.prResetPassword)),
        ),
      ],
    ),
  );
}

/// Sign-in worked but no doctor account uses it yet: offer sign-up straight
/// away, with the e-mail already filled in.
Future<void> showNoDoctorAccountDialog(BuildContext context, String email) {
  final d = DeskStrings.of(context);
  return showPolishedDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      content: Text(d(DeskStrings.siNoAccount)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(d(DeskStrings.cancel))),
        TextButton(
          onPressed: () {
            Navigator.pop(dialog);
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        CreateAccount(prefillData: {'email': email.trim()})));
          },
          child: Text(d(DeskStrings.siCreateAccount)),
        ),
      ],
    ),
  );
}
