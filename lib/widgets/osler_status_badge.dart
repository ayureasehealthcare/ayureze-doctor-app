import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/constant/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:doctro/widgets/osler_tag.dart';

enum AppointmentStatus {
  pending,
  approved,
  complete,
  cancel,
  waiting,
  rejected
}

class OslerStatusBadge extends StatelessWidget {
  final AppointmentStatus status;
  final String? customLabel;

  const OslerStatusBadge({
    super.key,
    required this.status,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    return OslerTag(
      label: customLabel ?? tr(context, 'badge_${status.name}', _getLabel()),
      style: _getStyle(),
      icon: _getIcon(),
    );
  }

  String _getLabel() {
    switch (status) {
      case AppointmentStatus.pending:
        return "Pending";
      case AppointmentStatus.approved:
        return "Approved";
      case AppointmentStatus.complete:
        return "Completed";
      case AppointmentStatus.cancel:
        return "Cancelled";
      case AppointmentStatus.waiting:
        return "Waiting";
      case AppointmentStatus.rejected:
        return "Rejected";
    }
  }

  OslerTagStyle _getStyle() {
    switch (status) {
      case AppointmentStatus.pending:
        return OslerTagStyle.warning;
      case AppointmentStatus.approved:
        return OslerTagStyle.info;
      case AppointmentStatus.complete:
        return OslerTagStyle.success;
      case AppointmentStatus.cancel:
        return OslerTagStyle.danger;
      case AppointmentStatus.waiting:
        return OslerTagStyle.info;
      case AppointmentStatus.rejected:
        return OslerTagStyle.danger;
    }
  }

  IconData _getIcon() {
    switch (status) {
      case AppointmentStatus.pending:
        return AppIcons.schedule;
      case AppointmentStatus.approved:
        return AppIcons.checkCircle;
      case AppointmentStatus.complete:
        return AppIcons.checkCircle;
      case AppointmentStatus.cancel:
        return AppIcons.cancel;
      case AppointmentStatus.waiting:
        return AppIcons.hourglassTop;
      case AppointmentStatus.rejected:
        return AppIcons.block;
    }
  }

  static AppointmentStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return AppointmentStatus.pending;
      case 'approved':
      case 'approve':
        return AppointmentStatus.approved;
      case 'complete':
      case 'completed':
        return AppointmentStatus.complete;
      case 'cancel':
      case 'cancelled':
        return AppointmentStatus.cancel;
      case 'waiting':
        return AppointmentStatus.waiting;
      case 'reject':
      case 'rejected':
      case 'declined':
        return AppointmentStatus.rejected;
      default:
        return AppointmentStatus.pending;
    }
  }
}
