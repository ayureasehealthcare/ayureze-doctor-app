import 'package:doctro/helpers/appointment_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses date and 12h or 24h time', () {
    expect(appointmentDateTime('2026-11-20', '9:30 am'),
        DateTime(2026, 11, 20, 9, 30));
    expect(appointmentDateTime('2026-11-20', '14:05'),
        DateTime(2026, 11, 20, 14, 5));
  });

  test('upcoming appointments sort by date first, then time', () {
    final upcoming = [
      ('2026-11-22', '9:00 AM'),
      ('2026-11-20', '5:00 PM'),
      ('2026-11-21', '8:00 AM'),
      ('2026-11-20', '10:00 AM'),
    ];
    upcoming.sort((a, b) => appointmentDateTime(a.$1, a.$2)
        .compareTo(appointmentDateTime(b.$1, b.$2)));
    expect(upcoming, [
      ('2026-11-20', '10:00 AM'),
      ('2026-11-20', '5:00 PM'),
      ('2026-11-21', '8:00 AM'),
      ('2026-11-22', '9:00 AM'),
    ]);
  });
}
