import 'package:dio/dio.dart';

import 'copilot_service.dart';
import 'core_flags.dart';

/// One day since the last visit, as the patient's app recorded it. The dose
/// numbers are null on a day with no record (never counted as missed).
class AdherenceDay {
  final String date;
  final bool recorded;
  final int? dosesDue;
  final int? dosesTaken;
  final int? dosesSkipped;
  final int? dosesMissed;
  final int whatsappTaken;
  final bool checkin;

  const AdherenceDay(
      {required this.date,
      this.recorded = false,
      this.dosesDue,
      this.dosesTaken,
      this.dosesSkipped,
      this.dosesMissed,
      this.whatsappTaken = 0,
      this.checkin = false});

  static int? _n(Object? v) => v is int ? v : null;

  static AdherenceDay? fromJson(Object? j) {
    if (j is! Map || j['date'] is! String) return null;
    return AdherenceDay(
        date: j['date'] as String,
        recorded: j['recorded'] == true,
        dosesDue: _n(j['doses_due']),
        dosesTaken: _n(j['doses_taken']),
        dosesSkipped: _n(j['doses_skipped']),
        dosesMissed: _n(j['doses_missed']),
        whatsappTaken: _n(j['whatsapp_taken']) ?? 0,
        checkin: j['checkin'] == true);
  }
}

/// Phase C4 (J16): doses per day and check-in days since the last visit.
class PatientAdherence {
  final String since;
  final List<AdherenceDay> days;
  final int dosesDue;
  final int dosesTaken;
  final int dosesSkipped;
  final int dosesMissed;
  final int whatsappTaken;
  final int daysRecorded;
  final int checkinDays;
  final int daysTotal;

  /// False until the patient can agree to share their dose record with
  /// their doctor (no such setting yet): then only check-in days come.
  final bool dosesShown;

  const PatientAdherence(
      {this.since = '',
      this.dosesShown = false,
      this.days = const [],
      this.dosesDue = 0,
      this.dosesTaken = 0,
      this.dosesSkipped = 0,
      this.dosesMissed = 0,
      this.whatsappTaken = 0,
      this.daysRecorded = 0,
      this.checkinDays = 0,
      this.daysTotal = 0});

  static int _n(Object? v) => v is int ? v : 0;

  static PatientAdherence fromJson(Object? data) {
    final m = data is Map ? data : const {};
    final t = m['totals'] is Map ? m['totals'] as Map : const {};
    return PatientAdherence(
      since: '${m['since'] ?? ''}',
      dosesShown: m['doses_shown'] == true,
      days: [
        for (final d in (m['days'] is List ? m['days'] as List : const []))
          if (AdherenceDay.fromJson(d) case final day?) day
      ],
      dosesDue: _n(t['doses_due']),
      dosesTaken: _n(t['doses_taken']),
      dosesSkipped: _n(t['doses_skipped']),
      dosesMissed: _n(t['doses_missed']),
      whatsappTaken: _n(t['whatsapp_taken']),
      daysRecorded: _n(m['days_recorded']),
      checkinDays: _n(m['checkin_days']),
      daysTotal: _n(m['days_total']),
    );
  }
}

/// `GET /api/v1/doctor/patients/{patient}/adherence` at the gate: only for
/// the doctor's own patient (anyone else: 404, as with the flag off). Behind
/// the remote flag [CoreFlags.adherenceView] (off unless the gate says on).
class AdherenceService {
  final Dio _dio;
  final Future<String?> Function() _token;

  AdherenceService({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(copilotOptions(receive: const Duration(seconds: 20))),
        _token = token ?? CopilotService.doctorToken;

  static bool get enabled => CoreFlags.isFeatureOn(CoreFlags.adherenceView);

  /// The patient's numbers, or null when the gate has none to show (flag
  /// off at the gate, or not this doctor's patient).
  Future<PatientAdherence?> load(String patient) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const CopilotException('Please sign in again.');
    }
    try {
      final r = await _dio.get('api/v1/doctor/patients/$patient/adherence',
          options: Options(headers: {'Authorization': 'Bearer $token'}));
      return PatientAdherence.fromJson(r.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw CopilotException(e.response == null
          ? "Couldn't reach Swastu. Check the connection and retry."
          : 'Something went wrong. Try again.');
    }
  }
}
