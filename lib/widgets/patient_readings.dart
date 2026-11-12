import 'package:dio/dio.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One number a patient told Swastu (weight, sugar, BP...).
class PatientReading {
  final String kind;
  final String value;
  final DateTime at;

  const PatientReading(this.kind, this.value, this.at);

  static const _labels = {
    'weight': ('Weight', 'kg'),
    'sugar': ('Blood sugar', 'mg/dL'),
    'bp': ('Blood pressure', 'mmHg'),
    'hba1c': ('HbA1c', '%'),
    'cholesterol': ('Cholesterol', 'mg/dL'),
    'sleep': ('Sleep', 'hours'),
  };

  String get label => _labels[kind]?.$1 ?? kind;
  String get display => '$value ${_labels[kind]?.$2 ?? ''}'.trim();

  static List<PatientReading> listFrom(Object? data) {
    final rows = data is Map ? data['readings'] : null;
    return [
      for (final r in (rows is List ? rows : const []))
        if (r is Map && r['kind'] != null && r['value'] != null && r['at'] is num)
          PatientReading('${r['kind']}', '${r['value']}',
              DateTime.fromMillisecondsSinceEpoch((r['at'] as num).toInt() * 1000))
    ];
  }
}

/// A slow network shouldn't leave the card spinning forever.
BaseOptions readingsOptions() => BaseOptions(
      baseUrl: Apis.astraBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    );

/// The patient's readings from Swastu, found by the phone number they signed
/// in with. Only doctors can ask for them: the gate checks the doctor login.
Future<List<PatientReading>> loadPatientReadings(String phone, {Dio? dio}) async {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 10) return const [];
  final token = SharedPreferenceHelper.getString(Preferences.auth_token);
  if (token.isEmpty || token == 'N_A') return const [];
  final client = dio ?? Dio(readingsOptions());
  final r = await client.get('api/v1/swastu/readings',
      queryParameters: {'phone': digits.substring(digits.length - 10)},
      options: Options(headers: {'Authorization': 'Bearer $token'}));
  return PatientReading.listFrom(r.data);
}

/// "Readings from Swastu": the latest of each kind, then the recent list.
class PatientReadingsCard extends StatefulWidget {
  final String? phone;
  final Future<List<PatientReading>> Function(String phone)? load;

  const PatientReadingsCard({super.key, required this.phone, this.load});

  @override
  State<PatientReadingsCard> createState() => _PatientReadingsCardState();
}

class _PatientReadingsCardState extends State<PatientReadingsCard> {
  List<PatientReading>? _readings;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final phone = widget.phone ?? '';
    if (phone.trim().isEmpty) {
      setState(() => _readings = const []);
      return;
    }
    try {
      final list = await (widget.load ?? loadPatientReadings)(phone);
      if (mounted) setState(() => _readings = list);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _readings;
    if (!_failed && list != null && list.isEmpty) return const SizedBox.shrink();
    final latest = <String, PatientReading>{};
    for (final r in list ?? const <PatientReading>[]) {
      latest.putIfAbsent(r.kind, () => r);
    }
    final day = DateFormat('d MMM');
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.monitor_heart_outlined, color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Text('Readings from Swastu',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AyurezeTheme.forestDeep)),
            ]),
            const SizedBox(height: 4),
            const Text('What the patient told Swastu at home. Self-reported: confirm before relying on it.',
                style: TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 10),
            if (_failed)
              const Text("Couldn't load the readings just now.")
            else if (list == null)
              const LinearProgressIndicator(minHeight: 2)
            else ...[
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final r in latest.values)
                  Chip(
                    label: Text('${r.label}: ${r.display}  ·  ${day.format(r.at)}'),
                    visualDensity: VisualDensity.compact,
                  ),
              ]),
              if (list.length > latest.length) ...[
                const SizedBox(height: 8),
                for (final r in list.take(12))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('${day.format(r.at)}  ${r.label} ${r.display}',
                        style: const TextStyle(fontSize: 13)),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
