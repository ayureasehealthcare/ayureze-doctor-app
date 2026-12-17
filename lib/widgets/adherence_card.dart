import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/adherence_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Phase C4 (J16): beside the pre-visit brief, the patient's doses taken
/// per day and check-in days since the last visit, as their app recorded
/// them. Numbers only, a co-pilot view: a day with no record is shown as
/// such, never as missed. Hidden while `doctor_adherence_view_enabled` is
/// off, for a patient who isn't this doctor's (the gate answers 404), and
/// when nothing can be loaded.
class AdherenceCard extends StatefulWidget {
  final String? patient;
  final Future<PatientAdherence?> Function(String patient)? load;

  /// For tests: the flag's value (else the gate's answer).
  final bool? enabled;

  const AdherenceCard(
      {super.key, required this.patient, this.load, this.enabled});

  @override
  State<AdherenceCard> createState() => _AdherenceCardState();
}

class _AdherenceCardState extends State<AdherenceCard> {
  PatientAdherence? _data;

  bool get _on => widget.enabled ?? AdherenceService.enabled;

  String t(String key) => CopilotStrings.of(context)(key);

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final patient = widget.patient;
    if (!_on || patient == null || patient.isEmpty) return;
    try {
      final data = await (widget.load ?? AdherenceService().load)(patient);
      if (mounted) setState(() => _data = data);
    } catch (_) {
      // the brief above says when Swastu can't be reached; nothing here
    }
  }

  String _day(String date) {
    final at = DateTime.tryParse(date);
    return at == null ? date : DateFormat('EEE d MMM').format(at);
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    if (!_on || d == null) return const SizedBox.shrink();
    final muted =
        TextStyle(fontSize: 12, color: AyurezeTheme.lightTextSecondary);
    final recent = d.days.reversed.take(14).toList();
    return GlassCard(
      key: const ValueKey('adherence-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AppIcon(AppIcons.medication,
              size: 20, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 8),
          Expanded(
              child: Text(t(CopilotStrings.adhTitle),
                  style: Clay.text(15.5,
                      color: Clay.deep, weight: FontWeight.w700))),
        ]),
        const SizedBox(height: 8),
        if (!d.dosesShown)
          Text(t(CopilotStrings.adhDosesHidden),
              key: const ValueKey('adherence-doses-hidden'))
        else if (d.daysRecorded == 0)
          Text(t(CopilotStrings.adhNone), key: const ValueKey('adherence-none'))
        else ...[
          Text(
              CopilotStrings.fill(t(CopilotStrings.adhDoses), {
                'taken': d.dosesTaken,
                'due': d.dosesDue,
                'days': d.daysRecorded
              }),
              key: const ValueKey('adherence-doses'),
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          if (d.dosesMissed + d.dosesSkipped > 0)
            Text(CopilotStrings.fill(t(CopilotStrings.adhMissed),
                {'missed': d.dosesMissed, 'skipped': d.dosesSkipped})),
        ],
        if (d.whatsappTaken > 0)
          Text(CopilotStrings.fill(
              t(CopilotStrings.adhWhatsapp), {'n': d.whatsappTaken})),
        Text(
            CopilotStrings.fill(t(CopilotStrings.adhCheckins),
                {'n': d.checkinDays, 'total': d.daysTotal}),
            key: const ValueKey('adherence-checkins')),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(t(CopilotStrings.adhRecent),
              style: Clay.label(color: Clay.accent, size: 11)),
          for (final day in recent)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                  '${_day(day.date)} · '
                  '${!d.dosesShown ? (day.checkin ? t(CopilotStrings.adhCheckedIn) : '—') : '${day.recorded ? '${day.dosesTaken ?? 0}/${day.dosesDue ?? 0}' : t(CopilotStrings.adhNoRecord)}${day.checkin ? ' · ${t(CopilotStrings.adhCheckedIn)}' : ''}'}',
                  style: TextStyle(
                      fontSize: 13,
                      color: day.recorded || day.checkin
                          ? null
                          : AyurezeTheme.textSecondary)),
            ),
        ],
        const SizedBox(height: 8),
        Text(t(CopilotStrings.adhNote), style: muted),
      ]),
    );
  }
}
