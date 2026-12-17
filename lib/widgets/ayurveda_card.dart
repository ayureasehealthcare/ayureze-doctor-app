import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/screens/copilot/ayurveda_assessment_screen.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';

/// The "Ayurveda assessment" section of the patient page: the last
/// clinician-confirmed findings (labelled, with the visit and date), a note
/// when this doctor has a draft for the visit, and the way into the
/// assessment. Collapsible; hidden without a patient for the gate.
class AyurvedaCard extends StatefulWidget {
  final String? patient;
  final String patientName;
  final String? appointmentId;
  final String? appointmentType;
  final AyurvedaService? service;

  const AyurvedaCard({
    super.key,
    required this.patient,
    required this.patientName,
    this.appointmentId,
    this.appointmentType,
    this.service,
  });

  @override
  State<AyurvedaCard> createState() => _AyurvedaCardState();
}

class _AyurvedaCardState extends State<AyurvedaCard> {
  late final AyurvedaService _service = widget.service ?? AyurvedaService();
  AyurvedaView? _view;
  bool _open = true;
  bool _failed = false;

  String t(String key) => tr(context, key, AyurvedaStrings.fallback(key));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = widget.patient;
    if (p == null || p.isEmpty) return;
    try {
      final v = await _service.view(p, appointmentId: widget.appointmentId);
      if (mounted) {
        setState(() {
          _view = v;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _openAssessment() async {
    final p = widget.patient;
    if (p == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AyurvedaAssessmentScreen(
          patient: p,
          patientName: widget.patientName,
          appointmentId: widget.appointmentId,
          appointmentType: widget.appointmentType,
          service: widget.service,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.patient == null || widget.patient!.isEmpty) {
      return const SizedBox.shrink();
    }
    final last = _view?.latestConfirmed;
    final title = t(AyurvedaStrings.title);
    return GlassCard(
      key: const ValueKey('ayurveda-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.fromLTRB(14, 6, 10, 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          key: const ValueKey('ayurveda-card-toggle'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              AppIcon(AppIcons.spa, color: Clay.deep),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: Clay.heading(18))),
              AppIcon(_open ? AppIcons.expandLess : AppIcons.expandMore,
                  color: Clay.deep),
            ]),
          ),
        ),
        if (_open) ...[
          if (last == null)
            Text(t(AyurvedaStrings.cardNone),
                style: Clay.text(14.5, color: Clay.muted))
          else ...[
            Text(
                '${t(AyurvedaStrings.cardLast)} · ${t(AyurvedaStrings.visit)} ${last.appointmentId ?? '—'}'
                '${last.confirmedOn != null ? ' · ${last.confirmedOn}' : ''} · ${last.doctorName}',
                style: Clay.text(14, color: Clay.muted, weight: FontWeight.w600)),
            Text(t(AyurvedaStrings.provConfirmed),
                style: Clay.label(color: Clay.deep, size: 12)),
            for (final l in last.summary(limit: 5))
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(l, style: Clay.text(15)),
              ),
          ],
          if (_view?.draft != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(t(AyurvedaStrings.cardDraft),
                  style: Clay.text(14, color: Clay.accent, weight: FontWeight.w600)),
            ),
          if (_failed)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: TextButton(
                  onPressed: _load, child: Text(t(AyurvedaStrings.retry))),
            ),
          const SizedBox(height: 10),
          ClayButton(
            key: const ValueKey('ayurveda-open'),
            label: t(AyurvedaStrings.open),
            icon: AppIcons.spa,
            small: true,
            tone: ClayTone.white,
            onPressed: _openAssessment,
          ),
        ],
      ]),
    );
  }
}
