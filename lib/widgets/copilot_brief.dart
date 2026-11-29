import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// "Since last visit": a 30-second read from Swastu at the top of the
/// patient page. Plain facts (readings with trends, doses, alerts, Prakriti,
/// intake, shared photos), never a diagnosis.
class PreVisitBriefCard extends StatefulWidget {
  /// The patient for the gate (phone or Doctro user id); null hides the card.
  final String? patient;
  final Future<CopilotBrief> Function(String patient, {bool refresh})? load;
  final Future<PatientMedicines> Function(String patient)? markReviewed;
  final Future<List<VisitNote>> Function(String patient)? markNotesSeen;

  const PreVisitBriefCard(
      {super.key,
      required this.patient,
      this.load,
      this.markReviewed,
      this.markNotesSeen});

  @override
  State<PreVisitBriefCard> createState() => _PreVisitBriefCardState();
}

class _PreVisitBriefCardState extends State<PreVisitBriefCard> {
  CopilotBrief? _brief;
  String? _error;
  bool _loading = false;
  PatientMedicines? _medicines;
  bool _marking = false;
  List<VisitNote> _notes = const [];
  bool _markingNotes = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch({bool refresh = false}) async {
    final patient = widget.patient;
    if (patient == null || patient.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final load = widget.load ?? CopilotService().brief;
      final brief = await load(patient, refresh: refresh);
      if (mounted) {
        setState(() {
          _brief = brief;
          _medicines = brief.medicines;
          _notes = brief.visitNotes;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markReviewed() async {
    final patient = widget.patient;
    if (patient == null || patient.isEmpty) return;
    setState(() => _marking = true);
    try {
      final mark =
          widget.markReviewed ?? CopilotService().markMedicinesReviewed;
      final meds = await mark(patient);
      if (mounted) setState(() => _medicines = meds);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _marking = false);
    }
  }

  Future<void> _markNotesSeen() async {
    final patient = widget.patient;
    if (patient == null || patient.isEmpty) return;
    setState(() => _markingNotes = true);
    try {
      final mark = widget.markNotesSeen ?? CopilotService().markVisitNotesSeen;
      final notes = await mark(patient);
      if (mounted) setState(() => _notes = notes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
            ?.showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _markingNotes = false);
    }
  }

  /// "Patient's notes for this visit": what the patient wrote for the
  /// doctor, as written, newest first.
  Widget _notesSection(List<VisitNote> notes) {
    final unseen = notes.where((n) => !n.seen).length;
    return Container(
      key: const ValueKey('brief-visit-notes'),
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: unseen > 0
            ? AyurezeTheme.sunshineYellow10
            : AyurezeTheme.healingGreen10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.edit_note_rounded,
              size: 18, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 6),
          const Expanded(
              child: Text("Patient's notes for this visit",
                  style: TextStyle(fontWeight: FontWeight.w700))),
        ]),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '"${n.text}"', style: const TextStyle(fontSize: 14)),
              TextSpan(
                  text:
                      '${n.day.isNotEmpty ? ' (${n.day})' : ''}${n.seen ? ' · seen' : ''}',
                  style: TextStyle(
                      fontSize: 12, color: AyurezeTheme.textSecondary)),
            ])),
          ),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
              "In the patient's own words, from their app. Not checked by anyone.",
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
        ),
        if (unseen > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('brief-notes-seen'),
              onPressed: _markingNotes ? null : _markNotesSeen,
              icon: const Icon(Icons.done_all_rounded, size: 18),
              label: Text(_markingNotes ? 'Marking…' : 'Mark seen'),
            ),
          ),
      ]),
    );
  }

  /// The newest clinician-confirmed Ayurveda findings, labelled as such
  /// (from the doctor's own record, not from the patient's app).
  Widget _ayurvedaSection(AyurvedaBrief a) => Container(
        key: const ValueKey('brief-ayurveda'),
        width: double.infinity,
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: Clay.mint, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              tr(context, AyurvedaStrings.briefLabel,
                  AyurvedaStrings.fallback(AyurvedaStrings.briefLabel)),
              style: Clay.text(13.5, color: Clay.deep, weight: FontWeight.w700)),
          Text(
              [a.doctorName, a.confirmedOn ?? '']
                  .where((s) => s.isNotEmpty)
                  .join(' · '),
              style: const TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          for (final l in a.lines)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(l, style: const TextStyle(fontSize: 14)),
            ),
        ]),
      );

  /// The patient's other medicines and the pairs their app flagged.
  Widget _medicinesSection(PatientMedicines meds) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: meds.pending > 0
            ? AyurezeTheme.sunshineYellow10
            : AyurezeTheme.healingGreen10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.medication_rounded,
              size: 18, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 6),
          const Expanded(
              child: Text('Other medicines and medicine check',
                  style: TextStyle(fontWeight: FontWeight.w700))),
        ]),
        if (meds.other.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Also takes: ${meds.other.join(', ')}',
                style: const TextStyle(fontSize: 14)),
          ),
        for (final f in meds.flags)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                margin: const EdgeInsets.only(top: 1, right: 6),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: f.high ? AyurezeTheme.danger : AyurezeTheme.warning,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(f.high ? 'High' : 'Moderate',
                    style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w700)),
              ),
              Expanded(
                child: Text(
                    '${f.a} + ${f.b}${f.kind == 'duplicate' ? ' (same ingredient)' : ''}: ${f.reason}'
                    '${f.day.isNotEmpty ? ' (${f.day})' : ''}${f.reviewed ? ' · reviewed' : ''}',
                    style: TextStyle(
                        fontSize: 14,
                        color: f.reviewed ? AyurezeTheme.textSecondary : null)),
              ),
            ]),
          ),
        if (meds.flags.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
                "Flagged by the patient's app from a curated rules list (draft, under review); not a diagnosis. "
                'The patient was told only to check with you before taking them together.',
                style: TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          ),
        if (meds.pending > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _marking ? null : _markReviewed,
              icon: const Icon(Icons.task_alt_rounded, size: 18),
              label: Text(_marking ? 'Marking…' : 'Mark reviewed'),
            ),
          )
        else if (meds.flags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                'Reviewed. The patient sees "Your doctor reviewed this".',
                style: TextStyle(fontSize: 12, color: AyurezeTheme.forestDeep)),
          ),
      ]),
    );
  }

  String _sinceLabel(String? since) {
    final at = since == null ? null : DateTime.tryParse(since);
    return at == null
        ? 'Since last visit'
        : 'Since last visit (${DateFormat('d MMM').format(at)})';
  }

  bool _alert(String b) => b.startsWith('Swastu alert');

  bool _flag(String b) => b.contains('out of range') || b.contains('missed');

  @override
  Widget build(BuildContext context) {
    if (widget.patient == null || widget.patient!.isEmpty)
      return const SizedBox.shrink();
    final brief = _brief;
    final alert = brief != null && brief.bullets.any(_alert);
    // Swastu's own words: the one place on the page with Swastu.
    return GlassCard(
      key: const ValueKey('previsit-brief'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            SwastuAvatar(mood: alert ? 'concerned' : 'thinking', size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("SWASTU'S BRIEF",
                        style: Clay.label(
                            color: alert ? Clay.red : Clay.accent, size: 11)),
                    Text(_sinceLabel(brief?.since),
                        style: Clay.text(15.5,
                            color: Clay.deep, weight: FontWeight.w700)),
                  ]),
            ),
            IconButton(
              tooltip: 'Refresh',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: _loading ? null : () => _fetch(refresh: true),
            ),
          ]),
          if (_loading && brief == null)
            const LinearProgressIndicator(minHeight: 2)
          else if (_error != null && brief == null)
            Row(children: [
              Expanded(
                  child: Text(_error!,
                      style: TextStyle(color: AyurezeTheme.textSecondary))),
              TextButton(onPressed: () => _fetch(), child: const Text('Retry')),
            ])
          else if (brief != null) ...[
            for (final b in brief.bullets)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 6, right: 8),
                        child: Icon(Icons.circle_rounded,
                            size: 7,
                            color: _alert(b)
                                ? AyurezeTheme.danger
                                : _flag(b)
                                    ? AyurezeTheme.warning
                                    : AyurezeTheme.forestDeep),
                      ),
                      Expanded(
                        child: Text(b,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: _alert(b)
                                    ? FontWeight.w700
                                    : FontWeight.w400)),
                      ),
                    ]),
              ),
            if (_notes.isNotEmpty) _notesSection(_notes),
            if (brief.ayurveda != null) _ayurvedaSection(brief.ayurveda!),
            if (_medicines != null && !_medicines!.isEmpty)
              _medicinesSection(_medicines!),
            const SizedBox(height: 8),
            Text(
                brief.source == 'model'
                    ? "Summarised by Swastu from the patient's app. Self-reported; no diagnosis. Confirm in consultation."
                    : "From the patient's Swastu records. Self-reported; confirm in consultation.",
                style: const TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          ],
        ],
      ),
    );
  }
}
