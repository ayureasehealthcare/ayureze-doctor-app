import 'package:doctro/model/appointment_history.dart';

/// Whether an appointment status means the visit is off the calendar
/// ("cancel", "canceled", "cancelled", "rejected", "declined").
bool isCancelledStatus(String? status) {
  final s = (status ?? '').trim().toLowerCase();
  if (s.isEmpty) return false;
  return s.startsWith('cancel') ||
      s == 'rejected' ||
      s == 'reject' ||
      s == 'declined';
}

/// Ids of the visits the history marks as cancelled.
///
/// `doctor_appointment` (today / tomorrow / upcoming) does not send each
/// visit's status and still lists cancelled visits; `appointment_history`
/// does send it, so it tells the home screen which ones to drop.
Set<int> cancelledAppointmentIds(AppointmentHistory? history) {
  final data = history?.data;
  return {
    for (final a in data?.upcomingAppointment ?? const <UpcomingAppointment>[])
      if (a.id != null && isCancelledStatus(a.appointmentStatus)) a.id!,
    for (final a in data?.pastAppointment ?? const <PastAppointment>[])
      if (a.id != null && isCancelledStatus(a.appointmentStatus)) a.id!,
  };
}

/// [items] without the cancelled ones: by their own status when the server
/// sends it, else by [cancelledIds].
List<T> withoutCancelled<T>(
  Iterable<T> items, {
  required String? Function(T) status,
  required int? Function(T) id,
  Set<int> cancelledIds = const {},
}) {
  return [
    for (final item in items)
      if (!isCancelledStatus(status(item)) && !cancelledIds.contains(id(item)))
        item,
  ];
}
