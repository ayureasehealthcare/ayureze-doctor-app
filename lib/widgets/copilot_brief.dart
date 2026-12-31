import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/copilot_strings.dart';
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

  String t(String key) => CopilotStrings.of(context)(key);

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
            ?.showPolishedSnackBar(SnackBar(content: Text('$e')));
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
            ?.showPolishedSnackBar(SnackBar(content: Text('$e')));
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
          AppIcon(AppIcons.editNote, size: 18, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 6),
          Expanded(
              child: Text(t(CopilotStrings.briefNotesTitle),
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
        for (final n in notes)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '"${n.text}"', style: const TextStyle(fontSize: 14)),
              TextSpan(
                  text:
                      '${n.day.isNotEmpty ? ' (${n.day})' : ''}${n.seen ? ' · ${t(CopilotStrings.briefSeen)}' : ''}',
                  style: TextStyle(
                      fontSize: 12, color: AyurezeTheme.textSecondary)),
            ])),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(t(CopilotStrings.briefNotesNote),
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
        ),
        if (unseen > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const ValueKey('brief-notes-seen'),
              onPressed: _markingNotes ? null : _markNotesSeen,
              icon: const AppIcon(AppIcons.doneAll, size: 18),
              label: Text(_markingNotes
                  ? t(CopilotStrings.briefMarking)
                  : t(CopilotStrings.briefMarkSeen)),
            ),
          ),
      ]),
    );
  }

  /// Phase C1: the patient's Swastu intake for this booking, in two parts
  /// that never mix: "Patient reported" (their own words, shown as plain
  /// text exactly as sent) and "Swastu notes" (AI-prepared, to be checked
  /// with the patient).
  Widget _intakeSection(PatientIntake intake) {
    final muted =
        TextStyle(fontSize: 12, color: AyurezeTheme.lightTextSecondary);
    return Container(
      key: const ValueKey('brief-intake'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AyurezeTheme.healingGreen10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AppIcon(AppIcons.assignment,
              size: 18, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 6),
          Expanded(
              child: Text(t(CopilotStrings.briefIntakeTitle),
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
        if (intake.day.isNotEmpty)
          Text(
              CopilotStrings.fill(
                  t(CopilotStrings.briefIntakeMeta), {'day': intake.day}),
              style: muted),
        Container(
          key: const ValueKey('brief-intake-reported'),
          width: double.infinity,
          margin: const EdgeInsets.only(top: 8),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t(CopilotStrings.briefIntakeReported),
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AyurezeTheme.forestDeep)),
            for (final a in intake.reported)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.question, style: muted),
                      // Plain text: whatever the patient typed is shown, never interpreted.
                      Text(
                          a.skipped
                              ? t(CopilotStrings.briefIntakeSkipped)
                              : a.answer,
                          style: TextStyle(
                              fontSize: 14,
                              fontStyle: a.skipped
                                  ? FontStyle.italic
                                  : FontStyle.normal,
                              color: a.skipped
                                  ? AyurezeTheme.textSecondary
                                  : null)),
                    ]),
              ),
          ]),
        ),
        if (intake.swastuNotes.isNotEmpty)
          Container(
            key: const ValueKey('brief-intake-notes'),
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AyurezeTheme.sunshineYellow10,
              borderRadius: BorderRadius.circular(10),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t(CopilotStrings.briefIntakeNotes),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700)),
              Text(t(CopilotStrings.briefIntakeAi),
                  key: const ValueKey('brief-intake-ai'), style: muted),
              for (final n in intake.swastuNotes)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('• $n', style: const TextStyle(fontSize: 13.5)),
                ),
            ]),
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
              style:
                  Clay.text(13.5, color: Clay.deep, weight: FontWeight.w700)),
          Text(
              [a.doctorName, a.confirmedOn ?? '']
                  .where((s) => s.isNotEmpty)
                  .join(' · '),
              style: TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          for (final l in a.lines)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(l, style: const TextStyle(fontSize: 14)),
            ),
        ]),
      );

  /// The patient's other medicines and the pairs their app flagged.
  /// One flagged pair: its level, then the line. Large text: the level
  /// sits above the line, so the line keeps the card's width (beside it,
  /// words broke mid-word at 2x).
  Widget _flagLine(BuildContext context, MedicineFlag f) {
    final badge = Container(
      margin: const EdgeInsets.only(top: 1, right: 6, bottom: 2),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: f.high ? AyurezeTheme.danger : AyurezeTheme.warning,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
          f.high
              ? t(CopilotStrings.briefHigh)
              : t(CopilotStrings.briefModerate),
          style: const TextStyle(
              fontSize: 12, color: Colors.white, fontWeight: FontWeight.w700)),
    );
    final line = Text(
        '${f.a} + ${f.b}${f.kind == 'duplicate' ? ' ${t(CopilotStrings.briefSameIngredient)}' : ''}: ${f.reason}'
        '${f.day.isNotEmpty ? ' (${f.day})' : ''}${f.reviewed ? ' · ${t(CopilotStrings.briefReviewedTag)}' : ''}',
        style: TextStyle(
            fontSize: 14,
            color: f.reviewed ? AyurezeTheme.textSecondary : null));
    if (MediaQuery.textScalerOf(context).scale(10) > 13.5) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [badge, line]);
    }
    return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [badge, Expanded(child: line)]);
  }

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
          AppIcon(AppIcons.medication,
              size: 18, color: AyurezeTheme.forestDeep),
          const SizedBox(width: 6),
          Expanded(
              child: Text(t(CopilotStrings.briefMedsTitle),
                  style: const TextStyle(fontWeight: FontWeight.w700))),
        ]),
        if (meds.other.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
                CopilotStrings.fill(t(CopilotStrings.briefAlsoTakes),
                    {'list': meds.other.join(', ')}),
                style: const TextStyle(fontSize: 14)),
          ),
        for (final f in meds.flags)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: _flagLine(context, f),
          ),
        if (meds.flags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t(CopilotStrings.briefFlagsNote),
                style: TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          ),
        if (meds.pending > 0)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _marking ? null : _markReviewed,
              icon: const AppIcon(AppIcons.taskAlt, size: 18),
              label: Text(_marking
                  ? t(CopilotStrings.briefMarking)
                  : t(CopilotStrings.briefMarkReviewed)),
            ),
          )
        else if (meds.flags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t(CopilotStrings.briefReviewedNote),
                style: TextStyle(fontSize: 12, color: AyurezeTheme.forestDeep)),
          ),
      ]),
    );
  }

  String _sinceLabel(String? since) {
    final at = since == null ? null : DateTime.tryParse(since);
    return at == null
        ? t(CopilotStrings.briefSince)
        : CopilotStrings.fill(t(CopilotStrings.briefSinceDate),
            {'date': DateFormat('d MMM').format(at)});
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
                    Text(t(CopilotStrings.briefTitle),
                        style: Clay.label(
                            color: alert ? Clay.red : Clay.accent, size: 11)),
                    Text(_sinceLabel(brief?.since),
                        style: Clay.text(15.5,
                            color: Clay.deep, weight: FontWeight.w700)),
                  ]),
            ),
            IconButton(
              tooltip: t(CopilotStrings.refresh),
              icon: const AppIcon(AppIcons.refresh, size: 20),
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
              TextButton(
                  onPressed: () => _fetch(),
                  child: Text(t(CopilotStrings.retry))),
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
                        child: AppIcon(AppIcons.circle,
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
            if (brief.intake != null) _intakeSection(brief.intake!),
            if (_notes.isNotEmpty) _notesSection(_notes),
            if (brief.ayurveda != null) _ayurvedaSection(brief.ayurveda!),
            if (_medicines != null && !_medicines!.isEmpty)
              _medicinesSection(_medicines!),
            const SizedBox(height: 8),
            Text(
                brief.source == 'model'
                    ? t(CopilotStrings.briefSourceModel)
                    : t(CopilotStrings.briefSourceRecords),
                style: TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          ],
        ],
      ),
    );
  }
}
