import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/widgets/osler_modal.dart';
import 'package:flutter/material.dart';

/// Asks before an appointment is approved, cancelled or completed: none of
/// these can be taken back, and the patient is told at once. True to go
/// ahead.
Future<bool> confirmAppointmentStatus(
    BuildContext context, String status) async {
  final t = ScreenStrings.of(context);
  final (title, body, action, actionEn) = switch (status) {
    'approve' => (
        ScreenStrings.piApproveTitle,
        ScreenStrings.piApproveBody,
        AppString.information_approve_status,
        'Approve'
      ),
    'complete' => (
        ScreenStrings.piCompleteTitle,
        ScreenStrings.piCompleteBody,
        AppString.information_complete_status,
        'Complete'
      ),
    _ => (
        ScreenStrings.piCancelTitle,
        ScreenStrings.piCancelBody,
        AppString.information_cancel_status,
        'Cancel'
      ),
  };
  // The sheet closes itself after either button; only remember the choice.
  var confirmed = false;
  await OslerModal.show<void>(
    context: context,
    title: t(title),
    message: t(body),
    primaryText: t(ScreenStrings.piBack),
    secondaryText: tr(context, action, actionEn),
    secondaryAction: () => confirmed = true,
    isDanger: status == 'cancel',
  );
  return confirmed;
}
