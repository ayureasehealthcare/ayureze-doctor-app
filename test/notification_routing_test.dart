import 'package:doctro/helpers/push_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('call notifications and their action buttons', () {
    expect(
        classifyNotification(
            {'action_type': 'call_notification', 'id': '5'}),
        NotificationKind.call);
    expect(classifyNotification({'id': '5'}, actionId: declineCallAction),
        NotificationKind.call);
    expect(classifyNotification({'id': '5'}, actionId: acceptCallAction),
        NotificationKind.call);
  });

  test('appointment notifications', () {
    expect(classifyNotification({'appointment_id': '12'}),
        NotificationKind.appointment);
    expect(classifyNotification({'type': 'new_appointment'}),
        NotificationKind.appointment);
  });

  test('chat notifications (the payload ChatProvider sends)', () {
    expect(
        classifyNotification({
          'screen': 'screen',
          'doctorId': 'abc',
          'doctorName': 'A',
        }),
        NotificationKind.chat);
  });

  test('anything else is not opened as a chat', () {
    expect(classifyNotification({'title': 'Hello', 'body': 'News'}),
        NotificationKind.unknown);
    expect(classifyNotification({}), NotificationKind.unknown);
  });
}
