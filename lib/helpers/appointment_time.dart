import 'package:intl/intl.dart';

/// The appointment's full start (date + time), for sorting.
///
/// [date] is "yyyy-MM-dd" (today when missing); [time] is "h:mm a" or
/// "HH:mm". Anything unreadable sorts first, as before.
DateTime appointmentDateTime(String? date, String? time) {
  final DateTime? day = DateTime.tryParse((date ?? '').trim());
  final DateTime base = day ?? DateTime.now();
  final String dayText = DateFormat('yyyy-MM-dd').format(base);
  final String t = (time ?? '').trim().toUpperCase();
  if (t.isEmpty) return DateTime(base.year, base.month, base.day);
  for (final pattern in ['yyyy-MM-dd h:mm a', 'yyyy-MM-dd H:mm']) {
    try {
      return DateFormat(pattern).parseStrict('$dayText $t');
    } catch (_) {}
  }
  return DateTime(1970, 1, 1);
}
