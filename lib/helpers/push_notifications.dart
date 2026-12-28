import 'dart:convert';

import 'package:doctro/chat/pages/chat_page.dart' show ChatPage;
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/helpers/logger.dart';
import 'package:doctro/helpers/navigator_key.dart';
import 'package:doctro/screens/home%20page/patient_information.dart';
import 'package:doctro/screens/videoCall/video_Call.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String acceptCallAction = 'accept_action';
const String declineCallAction = 'decline_action';

const AndroidNotificationChannel highImportanceChannel =
    AndroidNotificationChannel('high_importance_channel', // id
        'High Importance Notifications', // title
        importance: Importance.max,
        showBadge: true,
        playSound: true,
        enableVibration: true);

enum NotificationKind { call, appointment, chat, unknown }

String _field(Map<String, dynamic> data, String key) =>
    (data[key] ?? '').toString().trim();

bool _isCall(Map<String, dynamic> data) =>
    _field(data, 'action_type') == 'call_notification';

/// Works out what a notification is about from its data payload (and the
/// action button tapped, if any).
NotificationKind classifyNotification(Map<String, dynamic> data,
    {String? actionId}) {
  if (actionId == acceptCallAction ||
      actionId == declineCallAction ||
      _isCall(data)) {
    return NotificationKind.call;
  }
  final type = [
    _field(data, 'type'),
    _field(data, 'notification_type'),
    _field(data, 'action_type'),
    _field(data, 'screen'),
  ].join(' ').toLowerCase();
  if (type.contains('call')) return NotificationKind.call;
  if (type.contains('appointment') ||
      _field(data, 'appointment_id').isNotEmpty) {
    return NotificationKind.appointment;
  }
  if (type.contains('chat') || _field(data, 'doctorId').isNotEmpty) {
    return NotificationKind.chat;
  }
  return NotificationKind.unknown;
}

/// Whether to show a message as a local notification. Calls always show
/// (a missed call can't wait); the rest follow the Settings switch.
bool shouldShowNotification(Map<String, dynamic> data,
        {required bool enabled}) =>
    enabled || classifyNotification(data) == NotificationKind.call;

/// Opens the screen a tapped notification is about, using the root
/// navigator (works from anywhere, including above MaterialApp).
void openNotification(Map<String, dynamic> data, {String? actionId}) {
  final navigator = navigatorKey.currentState;
  if (navigator == null) {
    logger.w('Notification tapped before the navigator was ready');
    return;
  }
  // Signed out: the sign-in screen is already showing; don't open anything.
  if (!SharedPreferenceHelper.hasDoctroSession()) return;

  switch (classifyNotification(data, actionId: actionId)) {
    case NotificationKind.call:
      final int? callerId = int.tryParse(_field(data, 'id'));
      if (callerId == null) return;
      if (actionId == declineCallAction) {
        // Declining reports it and closes again; push so we come back here.
        navigator.push(MaterialPageRoute(
          builder: (context) =>
              VideoCall(id: callerId, flag: "Cut", callEnd: true),
        ));
      } else {
        navigator.pushReplacement(MaterialPageRoute(
          builder: (context) =>
              VideoCall(id: callerId, flag: "InComming", callEnd: false),
        ));
      }
      return;
    case NotificationKind.appointment:
      final int? appointmentId = int.tryParse(_field(data, 'appointment_id'));
      if (appointmentId != null) {
        navigator.push(MaterialPageRoute(
          builder: (context) => patientDetailsScreen(id: appointmentId),
        ));
      } else {
        navigator.pushNamed('notifications');
      }
      return;
    case NotificationKind.chat:
      final peerId = _field(data, 'doctorId');
      if (peerId.isEmpty) return;
      navigator.push(MaterialPageRoute(
        builder: (context) => ChatPage(
          peerId: peerId,
          peerAvatar: _field(data, 'doctorImage'),
          peerNickname: _field(data, 'doctorName'),
          token: _field(data, 'doctorToken'),
          isNavigate: "",
        ),
      ));
      return;
    case NotificationKind.unknown:
      return;
  }
}

/// Opens the screen for a tapped local notification (payload is the
/// message data as JSON).
void openLocalNotification(NotificationResponse response) {
  Map<String, dynamic> data = {};
  try {
    final decoded = jsonDecode(response.payload ?? '{}');
    if (decoded is Map) data = Map<String, dynamic>.from(decoded);
  } catch (e) {
    logger.w('Bad notification payload: $e');
  }
  openNotification(data, actionId: response.actionId);
}

/// Shows a message's data as a local notification (with Accept / Decline
/// for calls).
Future<void> showDataNotification(
  FlutterLocalNotificationsPlugin plugin,
  Map<String, dynamic> data, {
  String? fallbackTitle,
  String? fallbackBody,
}) {
  return plugin.show(
    DateTime.now().millisecondsSinceEpoch ~/ 1000,
    data['title']?.toString() ?? fallbackTitle,
    data['body']?.toString() ?? fallbackBody,
    NotificationDetails(
      android: AndroidNotificationDetails(
        highImportanceChannel.id,
        highImportanceChannel.name,
        icon: "@mipmap/ic_launcher",
        importance: Importance.max,
        priority: Priority.high,
        actions: _isCall(data)
            ? const <AndroidNotificationAction>[
                AndroidNotificationAction(
                  acceptCallAction,
                  'Accept',
                  showsUserInterface: true,
                  cancelNotification: true,
                ),
                AndroidNotificationAction(
                  declineCallAction,
                  'Decline',
                  showsUserInterface: true,
                  cancelNotification: true,
                ),
              ]
            : null,
      ),
    ),
    payload: jsonEncode(data),
  );
}

/// Runs in a background isolate for messages that arrive while the app is
/// in the background or terminated. Messages with a notification block are
/// shown by the system; data-only messages (e.g. calls) need showing here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (message.notification != null || message.data.isEmpty) return;
  final plugin = FlutterLocalNotificationsPlugin();
  await plugin.initialize(const InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    ),
  ));
  await showDataNotification(plugin, message.data);
}
