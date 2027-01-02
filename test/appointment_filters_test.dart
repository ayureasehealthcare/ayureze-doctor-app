import 'package:doctro/helpers/appointment_filters.dart';
import 'package:doctro/model/appointment_history.dart';
import 'package:doctro/model/today_appointment.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cancelled statuses', () {
    for (final s in [
      'cancel',
      'Cancel',
      'canceled',
      'cancelled',
      ' CANCELLED ',
      'rejected',
      'declined'
    ]) {
      expect(isCancelledStatus(s), isTrue, reason: s);
    }
    for (final s in [null, '', 'pending', 'approve', 'complete']) {
      expect(isCancelledStatus(s), isFalse, reason: '$s');
    }
  });

  // The live replies after the patient cancelled visit 52: doctor_appointment
  // still lists it (with no status), appointment_history marks it "cancel".
  final upcoming = TodayAppointment.fromJson({
    'success': true,
    'data': {
      'today': [],
      'tomorrow': [],
      'upcoming': [
        {
          'id': 52,
          'date': '2026-11-30',
          'time': '07:45 PM',
          'patient_name': 'TEST Patient',
          'user_id': 81
        },
        {
          'id': 53,
          'date': '2026-12-01',
          'time': '10:00 AM',
          'patient_name': 'Asha Rao',
          'user_id': 82
        },
      ],
    },
  });
  final history = AppointmentHistory.fromJson({
    'success': true,
    'data': {
      'upcoming_appointment': [
        {
          'id': 52,
          'date': '2026-11-30',
          'appointment_status': 'cancel',
          'patient_name': 'TEST Patient'
        },
        {
          'id': 53,
          'date': '2026-12-01',
          'appointment_status': 'pending',
          'patient_name': 'Asha Rao'
        },
      ],
      'past_appointment': [
        {'id': 40, 'date': '2026-11-01', 'appointment_status': 'cancelled'},
        {'id': 41, 'date': '2026-11-02', 'appointment_status': 'complete'},
      ],
    },
  });

  test('the history tells which visits are cancelled', () {
    expect(cancelledAppointmentIds(history), {52, 40});
    expect(cancelledAppointmentIds(null), isEmpty);
  });

  test('a cancelled visit is not listed as upcoming', () {
    final list = withoutCancelled(upcoming.data!.upcoming!,
        status: (a) => a.appointmentStatus,
        id: (a) => a.id,
        cancelledIds: cancelledAppointmentIds(history));
    expect(list.map((a) => a.id), [53]);
  });

  test("a visit's own status is enough when the server sends it", () {
    final today = TodayAppointment.fromJson({
      'data': {
        'today': [
          {'id': 1, 'appointment_status': 'cancel'},
          {'id': 2, 'appointment_status': 'approve'},
        ],
      },
    });
    final list = withoutCancelled(today.data!.today!,
        status: (a) => a.appointmentStatus, id: (a) => a.id);
    expect(list.map((a) => a.id), [2]);
  });

  group('past card note', () {
    PastAppointment past(Map<String, dynamic> extra) =>
        PastAppointment.fromJson({
          'id': 90,
          'date': '2027-01-03',
          'time': '10:15 AM',
          'patient_name': 'TEST Patient',
          'appointment_status': 'complete',
          // core: the doctor's own speciality, on every row
          'treatment': 'Skin Biopsy',
          ...extra,
        });

    test('a finished visit keeps the treatment line', () {
      final n = PastCardNote.of(past({}));
      expect(n.kind, PastCardNoteKind.treatment);
      expect(n.text, 'Skin Biopsy');
    });

    test('a cancelled visit never shows the treatment as its reason', () {
      // What core sends today: no cancel fields at all.
      final n = PastCardNote.of(past({'appointment_status': 'cancel'}));
      expect(n.kind, PastCardNoteKind.none);
    });

    test('a cancelled visit shows its real reason', () {
      final n = PastCardNote.of(past({
        'appointment_status': 'cancel',
        'cancel_reason': '  Patient travelling ',
        'cancel_by': 'user',
      }));
      expect(n.kind, PastCardNoteKind.reason);
      expect(n.text, 'Patient travelling');
    });

    test('nobody cancelled it and no reason: cancelled automatically', () {
      final n = PastCardNote.of(past({
        'appointment_status': 'cancel',
        'cancel_reason': null,
        'cancel_by': null,
      }));
      expect(n.kind, PastCardNoteKind.automatic);
      expect(
          PastCardNote.of(past({
            'appointment_status': 'cancel',
            'cancel_reason': '',
            'cancel_by': 'doctor',
          })).kind,
          PastCardNoteKind.none);
    });

    test('the cancel fields survive toJson', () {
      final a = past({
        'appointment_status': 'cancel',
        'cancel_reason': 'Clash',
        'cancel_by': null,
      });
      final back = PastAppointment.fromJson(a.toJson());
      expect(back.cancelReason, 'Clash');
      expect(back.hasCancelInfo, isTrue);
      expect(back.cancelBy, isNull);
    });
  });
}
