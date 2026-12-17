import 'package:dio/dio.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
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
    'prakriti': ('Prakriti (self-assessed)', ''),
    // Saved from a lab report photo (Swastu read it, the patient checked it).
    'sugar_fasting': ('Fasting blood sugar', 'mg/dL'),
    'ldl': ('LDL cholesterol', 'mg/dL'),
    'hdl': ('HDL cholesterol', 'mg/dL'),
    'triglycerides': ('Triglycerides', 'mg/dL'),
    'tsh': ('TSH', 'µIU/mL'),
    'hb': ('Haemoglobin', 'g/dL'),
    'creatinine': ('Creatinine', 'mg/dL'),
    'vitamin_d': ('Vitamin D', 'ng/mL'),
    'b12': ('Vitamin B12', 'pg/mL'),
    'uric_acid': ('Uric acid', 'mg/dL'),
    // Shared by the patient from Swastu's Manas companion (only if they chose
    // to share): the day's mood and the weekly screening scores.
    'mood': ('Mood (patient, 1-5)', 'of 5'),
    'phq2': ('PHQ-2 screen', 'of 6'),
    'gad2': ('GAD-2 screen', 'of 6'),
  };

  /// Kinds shown in the "Mood and weekly check" block, not as chips.
  static const manasKinds = {'mood', 'phq2', 'gad2'};

  /// Kinds that come from a lab report photo rather than a home reading.
  static const labKinds = {
    'sugar_fasting',
    'ldl',
    'hdl',
    'triglycerides',
    'tsh',
    'hb',
    'creatinine',
    'vitamin_d',
    'b12',
    'uric_acid'
  };

  /// Read from a lab report photo (not taken at home).
  bool get fromReport => labKinds.contains(kind);

  String get label => labelIn(CopilotStrings.fallback);

  /// The name of the reading in the app's language ([t]).
  String labelIn(CopilotTr t) =>
      _labels.containsKey(kind) ? t(CopilotStrings.reading(kind)) : kind;
  String get display => kind == 'prakriti' && prakriti != null
      ? prakriti!.summary
      : '$value ${_labels[kind]?.$2 ?? ''}'.trim();

  /// A Prakriti reading ("Vata-Pitta: V45 P35 K20; now: Vata") taken apart;
  /// null for other kinds or a value that doesn't read.
  PrakritiReading? get prakriti =>
      kind == 'prakriti' ? PrakritiReading.parse(value) : null;

  static List<PatientReading> listFrom(Object? data) {
    final rows = data is Map ? data['readings'] : null;
    return [
      for (final r in (rows is List ? rows : const []))
        if (r is Map &&
            r['kind'] != null &&
            r['value'] != null &&
            r['at'] is num)
          PatientReading(
              '${r['kind']}',
              '${r['value']}',
              DateTime.fromMillisecondsSinceEpoch(
                  (r['at'] as num).toInt() * 1000))
    ];
  }
}

/// The patient's Prakriti from Swastu's questionnaire: a self-assessment the
/// doctor confirms, never a diagnosis.
class PrakritiReading {
  /// "Vata", "Vata-Pitta", "Tridosha", "Vata (mixed)".
  final String type;
  final int vata, pitta, kapha;

  /// The dosha raised lately, or null when in balance.
  final String? lately;

  const PrakritiReading(
      this.type, this.vata, this.pitta, this.kapha, this.lately);

  static final _pattern = RegExp(
      r'^([A-Za-z-]+(?: \(mixed\))?): V(\d{1,3}) P(\d{1,3}) K(\d{1,3}); now: (Vata|Pitta|Kapha|balanced)$');

  static PrakritiReading? parse(String value) {
    final m = _pattern.firstMatch(value.trim());
    if (m == null) return null;
    final now = m.group(5)!;
    return PrakritiReading(
        m.group(1)!,
        int.parse(m.group(2)!),
        int.parse(m.group(3)!),
        int.parse(m.group(4)!),
        now == 'balanced' ? null : now);
  }

  /// "Vata-Pitta (Vata 45%, Pitta 35%, Kapha 20%)".
  String get summary => '$type (Vata $vata%, Pitta $pitta%, Kapha $kapha%)';

  /// "Lately: Vata raised" / "Lately: in balance".
  String get latelyLine => latelyIn(CopilotStrings.fallback);

  String latelyIn(CopilotTr t) => lately == null
      ? t(CopilotStrings.rdLatelyBalance)
      : CopilotStrings.fill(
          t(CopilotStrings.rdLatelyRaised), {'dosha': lately});
}

/// One 7-day average from the patient's watch (steps, sleep, resting heart
/// rate), worked out by the gate with the week before for the trend.
class WatchAverage {
  final String kind;
  final String label;
  final String unit;
  final num avg;
  final int days;
  final num? before;

  /// "↑", "↓", "→" or "" (no week before).
  final String trend;

  const WatchAverage(this.kind, this.label, this.unit, this.avg, this.days,
      this.before, this.trend);

  static String _grouped(num n) {
    final s = n is int || n == n.roundToDouble() ? '${n.round()}' : '$n';
    final m = RegExp(r'^(\d+)(\d{3})$').firstMatch(s);
    return m == null ? s : '${m.group(1)},${m.group(2)}';
  }

  String _value(num v, CopilotTr t) => kind == 'steps'
      ? CopilotStrings.fill(t(CopilotStrings.rdPerDay), {'n': _grouped(v)})
      : '$v $unit';

  /// "Steps 6,420/day ↓ from 7,100".
  String get line => lineIn(CopilotStrings.fallback);

  String lineIn(CopilotTr t) {
    final name = CopilotStrings.en.containsKey(CopilotStrings.watch(kind))
        ? t(CopilotStrings.watch(kind))
        : label;
    var text = '$name ${_value(avg, t)}';
    if (trend.isNotEmpty && trend != '→' && before != null) {
      text += ' ${CopilotStrings.fill(t(CopilotStrings.rdTrendFrom), {
            'trend': trend,
            'before': kind == 'steps' ? _grouped(before!) : before
          })}';
    } else if (trend == '→') {
      text += ' →';
    }
    return text;
  }

  static List<WatchAverage> listFrom(Object? data) {
    final rows = data is Map ? data['watch'] : null;
    return [
      for (final r in (rows is List ? rows : const []))
        if (r is Map && r['kind'] is String && r['avg'] is num)
          WatchAverage(
              '${r['kind']}',
              '${r['label'] ?? r['kind']}',
              '${r['unit'] ?? ''}',
              r['avg'] as num,
              r['days'] is num ? (r['days'] as num).toInt() : 0,
              r['before'] is num ? r['before'] as num : null,
              '${r['trend'] ?? ''}')
    ];
  }
}

/// What the patient chose to share from Swastu's Manas companion: the mood's
/// 7-day average (1 very low .. 5 great) with the week before, and the latest
/// PHQ-2 and GAD-2 (0-6). Screening scores, never a diagnosis.
class ManasShared {
  final num? moodAvg;
  final int moodDays;
  final num? moodBefore;
  final String moodTrend;
  final ({int value, DateTime at})? phq2;
  final ({int value, DateTime at})? gad2;

  const ManasShared(
      {this.moodAvg,
      this.moodDays = 0,
      this.moodBefore,
      this.moodTrend = '',
      this.phq2,
      this.gad2});

  static const none = ManasShared();

  bool get isEmpty => moodAvg == null && phq2 == null && gad2 == null;

  /// Either screen at 3 or more: the usual point to talk it through.
  bool get atCutOff => (phq2?.value ?? 0) >= 3 || (gad2?.value ?? 0) >= 3;

  /// "Mood 3.4 / 5, 7-day average ↓ from 4.1 · 5 days".
  String? get moodLine => moodLineIn(CopilotStrings.fallback);

  String? moodLineIn(CopilotTr t) {
    final a = moodAvg;
    if (a == null) return null;
    var text = CopilotStrings.fill(t(CopilotStrings.rdMood), {'avg': a});
    if ((moodTrend == '↑' || moodTrend == '↓') && moodBefore != null) {
      text += ' ${CopilotStrings.fill(t(CopilotStrings.rdTrendFrom), {
            'trend': moodTrend,
            'before': moodBefore
          })}';
    } else if (moodTrend == '→') {
      text += ' →';
    }
    return '$text  ·  ${CopilotStrings.dayCount(moodDays, t)}';
  }

  static ManasShared from(Object? data) {
    final m = data is Map ? data['manas'] : null;
    if (m is! Map) return none;
    ({int value, DateTime at})? score(Object? j, int max) {
      if (j is! Map || j['value'] is! int || j['at'] is! num) return null;
      final v = j['value'] as int;
      if (v < 0 || v > max) return null;
      return (
        value: v,
        at: DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt() * 1000)
      );
    }

    final mood = m['mood'];
    final avg = mood is Map && mood['avg'] is num ? mood['avg'] as num : null;
    return ManasShared(
      moodAvg: avg != null && avg >= 1 && avg <= 5 ? avg : null,
      moodDays: mood is Map && mood['days'] is num
          ? (mood['days'] as num).toInt()
          : 0,
      moodBefore:
          mood is Map && mood['before'] is num ? mood['before'] as num : null,
      moodTrend: mood is Map ? '${mood['trend'] ?? ''}' : '',
      phq2: score(m['phq2'], 6),
      gad2: score(m['gad2'], 6),
    );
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
Future<List<PatientReading>> loadPatientReadings(String phone,
        {Dio? dio}) async =>
    (await loadPatientReadingsAndWatch(phone, dio: dio)).readings;

/// The readings and the watch's 7-day averages, in one request.
typedef PatientReadingsAndWatch = ({
  List<PatientReading> readings,
  List<WatchAverage> watch,
  ManasShared manas,
});

Future<PatientReadingsAndWatch> loadPatientReadingsAndWatch(String phone,
    {Dio? dio}) async {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  const none = (
    readings: <PatientReading>[],
    watch: <WatchAverage>[],
    manas: ManasShared.none
  );
  if (digits.length < 10) return none;
  final token = SharedPreferenceHelper.getString(Preferences.auth_token);
  if (token.isEmpty || token == 'N_A') return none;
  final client = dio ?? Dio(readingsOptions());
  final r = await client.get('api/v1/swastu/readings',
      queryParameters: {'phone': digits.substring(digits.length - 10)},
      options: Options(headers: {'Authorization': 'Bearer $token'}));
  return (
    readings: PatientReading.listFrom(r.data),
    watch: WatchAverage.listFrom(r.data),
    manas: ManasShared.from(r.data),
  );
}

/// "Readings from Swastu": the watch's 7-day averages, the latest of each
/// kind, then the recent list.
class PatientReadingsCard extends StatefulWidget {
  final String? phone;

  /// Readings only (no watch averages).
  final Future<List<PatientReading>> Function(String phone)? load;

  /// Readings and the watch's averages (the default).
  final Future<PatientReadingsAndWatch> Function(String phone)? loadAll;

  const PatientReadingsCard(
      {super.key, required this.phone, this.load, this.loadAll});

  @override
  State<PatientReadingsCard> createState() => _PatientReadingsCardState();
}

class _PatientReadingsCardState extends State<PatientReadingsCard> {
  List<PatientReading>? _readings;
  List<WatchAverage> _watch = const [];
  ManasShared _manas = ManasShared.none;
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
      final load = widget.load;
      final got = load != null
          ? (
              readings: await load(phone),
              watch: const <WatchAverage>[],
              manas: ManasShared.none
            )
          : await (widget.loadAll ?? loadPatientReadingsAndWatch)(phone);
      if (mounted) {
        setState(() {
          _readings = got.readings;
          _watch = got.watch;
          _manas = got.manas;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = _readings;
    if (!_failed &&
        list != null &&
        list.isEmpty &&
        _watch.isEmpty &&
        _manas.isEmpty) {
      return const SizedBox.shrink();
    }
    final latest = <String, PatientReading>{};
    final numbers = <PatientReading>[];
    PatientReading? prakriti;
    for (final r in list ?? const <PatientReading>[]) {
      if (r.kind == 'prakriti') {
        prakriti ??= r;
        continue;
      }
      if (PatientReading.manasKinds.contains(r.kind)) continue;
      latest.putIfAbsent(r.kind, () => r);
      numbers.add(r);
    }
    final day = DateFormat('d MMM');
    final t = CopilotStrings.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(AppIcons.monitorHeart,
                  color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t(CopilotStrings.rdTitle),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep)),
              ),
            ]),
            const SizedBox(height: 4),
            Text(t(CopilotStrings.rdNote),
                style: TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
            const SizedBox(height: 10),
            if (_failed)
              Text(t(CopilotStrings.rdFailed))
            else if (list == null)
              const LinearProgressIndicator(minHeight: 2)
            else ...[
              if (_watch.isNotEmpty) _WatchBlock(watch: _watch),
              if (!_manas.isEmpty) _ManasBlock(manas: _manas),
              if (prakriti != null) _PrakritiBlock(reading: prakriti),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final r in latest.values)
                  Chip(
                    label: Text(
                        '${r.labelIn(t)}: ${r.display}  ·  ${day.format(r.at)}${r.fromReport ? '  ·  ${t(CopilotStrings.rdLabReport)}' : ''}'),
                    visualDensity: VisualDensity.compact,
                  ),
              ]),
              if (numbers.length > latest.length) ...[
                const SizedBox(height: 8),
                for (final r in numbers.take(12))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                        '${day.format(r.at)}  ${r.labelIn(t)} ${r.display}',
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

/// "From the patient's watch": 7-day averages of steps, sleep and resting
/// heart rate with the trend against the week before.
class _WatchBlock extends StatelessWidget {
  final List<WatchAverage> watch;

  const _WatchBlock({required this.watch});

  @override
  Widget build(BuildContext context) {
    final t = CopilotStrings.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppLook.adapt(const Color(0xFFF1F6F2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            AppIcon(AppIcons.watch, size: 18, color: AyurezeTheme.forestDeep),
            const SizedBox(width: 6),
            Expanded(
              child: Text(t(CopilotStrings.rdWatchTitle),
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AyurezeTheme.forestDeep)),
            ),
          ]),
          const SizedBox(height: 4),
          for (final w in watch)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  '${w.lineIn(t)}  ·  ${CopilotStrings.dayCount(w.days, t)}',
                  style: const TextStyle(fontSize: 13)),
            ),
          const SizedBox(height: 4),
          Text(t(CopilotStrings.rdWatchNote),
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
        ],
      ),
    );
  }
}

/// "Mood and weekly check (shared by the patient)": the mood's 7-day average
/// and the latest PHQ-2 / GAD-2, labelled as screening, not a diagnosis.
class _ManasBlock extends StatelessWidget {
  final ManasShared manas;

  const _ManasBlock({required this.manas});

  @override
  Widget build(BuildContext context) {
    final day = DateFormat('d MMM');
    final t = CopilotStrings.of(context);
    final mood = manas.moodLineIn(t);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppLook.adapt(const Color(0xFFF3F1F8)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            AppIcon(AppIcons.selfImprovement,
                size: 18, color: AyurezeTheme.forestDeep),
            const SizedBox(width: 6),
            Expanded(
              child: Text(t(CopilotStrings.rdManasTitle),
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AyurezeTheme.forestDeep)),
            ),
          ]),
          const SizedBox(height: 4),
          if (mood != null) Text(mood, style: const TextStyle(fontSize: 13)),
          if (manas.phq2 != null)
            Text(
                'PHQ-2 ${manas.phq2!.value} / 6  ·  ${day.format(manas.phq2!.at)}',
                style: const TextStyle(fontSize: 13)),
          if (manas.gad2 != null)
            Text(
                'GAD-2 ${manas.gad2!.value} / 6  ·  ${day.format(manas.gad2!.at)}',
                style: const TextStyle(fontSize: 13)),
          if (manas.atCutOff)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(t(CopilotStrings.rdCutOff),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600)),
            ),
          const SizedBox(height: 4),
          Text(t(CopilotStrings.rdManasNote),
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
        ],
      ),
    );
  }
}

/// "Prakriti (self-assessed)": the type, the three doshas and how the
/// patient has been lately.
class _PrakritiBlock extends StatelessWidget {
  final PatientReading reading;

  const _PrakritiBlock({required this.reading});

  @override
  Widget build(BuildContext context) {
    final p = reading.prakriti;
    final day = DateFormat('d MMM yyyy').format(reading.at);
    final t = CopilotStrings.of(context);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppLook.adapt(const Color(0xFFF1F6F2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t(CopilotStrings.reading('prakriti')),
              style: TextStyle(
                  fontWeight: FontWeight.w700, color: AyurezeTheme.forestDeep)),
          const SizedBox(height: 4),
          if (p == null)
            Text(reading.value)
          else ...[
            Text(p.type,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text('Vata ${p.vata}%  ·  Pitta ${p.pitta}%  ·  Kapha ${p.kapha}%'),
            Text(p.latelyIn(t)),
          ],
          const SizedBox(height: 4),
          Text(
              CopilotStrings.fill(
                  t(CopilotStrings.rdQuestionnaire), {'date': day}),
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
        ],
      ),
    );
  }
}
