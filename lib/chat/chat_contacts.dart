import 'package:doctro/model/appointment_history.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:flutter/widgets.dart';

/// One patient the signed-in doctor may chat with: someone who has booked
/// a visit with this doctor, as the AyurEze server says (appointment_history
/// lists only the caller's own visits). The chat list is built from these
/// alone; it never lists people from the chat store.
class ChatContact {
  final int userId;

  /// One of this doctor's visits with the patient (to ask the server for
  /// the chat id when the list didn't carry it).
  final int? visitId;

  /// The patient's chat id (Firebase uid); null when the list didn't carry
  /// it (older server): [resolveChatId] asks the visit's details.
  final String? firebaseUid;
  final String name;
  final String imageUrl;

  /// The latest or next visit's date, as the server gave it.
  final String visitDate;

  const ChatContact({
    required this.userId,
    this.visitId,
    required this.firebaseUid,
    required this.name,
    required this.imageUrl,
    required this.visitDate,
  });
}

/// The doctor's own patients from their visit history, each once (upcoming
/// visits first, then past ones), in the order the server sent them.
List<ChatContact> chatContactsFrom(AppointmentHistory? history) {
  final data = history?.data;
  if (data == null) return const [];
  final seen = <int>{};
  final out = <ChatContact>[];
  void add(int? visitId, int? userId, User? user, String? name, String? date) {
    final id = userId ?? user?.id;
    if (id == null || id <= 0 || !seen.add(id)) return;
    out.add(ChatContact(
      userId: id,
      visitId: visitId,
      firebaseUid: user?.firebaseUid,
      name: (name ?? '').trim(),
      imageUrl: user?.fullImage ?? '',
      visitDate: (date ?? '').trim(),
    ));
  }

  for (final v in data.upcomingAppointment ?? const <UpcomingAppointment>[]) {
    add(v.id, v.userId, v.user, v.patientName, v.date);
  }
  for (final v in data.pastAppointment ?? const <PastAppointment>[]) {
    add(v.id, v.userId, v.user, v.patientName, v.date);
  }
  return out;
}

/// Search within the doctor's own patients only (by name), never the
/// chat store.
List<ChatContact> filterChatContacts(List<ChatContact> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return all;
  return all.where((c) => c.name.toLowerCase().contains(q)).toList();
}

typedef ChatContactsLoader = Future<List<ChatContact>> Function(
    BuildContext context);

typedef ChatIdResolver = Future<String?> Function(
    BuildContext context, ChatContact contact);

/// The patient's chat id: from the list, else from the server's details of
/// this doctor's own visit (never a lookup in the chat store, where anyone
/// could claim an AyurEze user id).
Future<String?> resolveChatId(BuildContext context, ChatContact contact) async {
  if (contact.firebaseUid != null) return contact.firebaseUid;
  final visit = contact.visitId;
  if (visit == null) return null;
  final client = RestClient(await RetroApi().dioData(context));
  final details = await client.appointmentDetails(visit);
  return details.data?.user?.firebaseUid;
}

/// The signed-in doctor's patients, from the server.
Future<List<ChatContact>> loadChatContacts(BuildContext context) async {
  final client = RestClient(await RetroApi().dioData(context));
  return chatContactsFrom(await client.appointmentHistoryScreenRequest());
}
