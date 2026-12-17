import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/care_plan_strings.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/services/care_plan_service.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The patient's care plan (spec §25) for the doctor: the current approved
/// version, the version history with who changed what, conflicts the
/// patient's app found, and an editor for this doctor's draft. A draft is
/// prefilled from the prescription just sent and, when there is one, from
/// Swastu's drafted visit note (shown as an AI draft to check line by
/// line). Nothing reaches the patient until the doctor approves exactly
/// what they reviewed; editing an approved plan makes a new version.
class CarePlanScreen extends StatefulWidget {
  /// The patient for the gate (visit phone or Doctro user id).
  final String patient;
  final String patientName;
  final String? appointmentId;

  /// From Smart Prescribe: the rows just sent and Astra's prescription id.
  final List<Map<String, dynamic>> prescription;
  final String? prescriptionId;

  /// Swastu's drafted plan text from the visit note (an AI draft).
  final String aiNote;
  final CarePlanService? service;

  /// Where the last confirmed Ayurveda findings come from (shown as context
  /// for Pathya/Apathya; never copied into the plan).
  final AyurvedaService? ayurveda;

  const CarePlanScreen({
    super.key,
    required this.patient,
    required this.patientName,
    this.appointmentId,
    this.prescription = const [],
    this.prescriptionId,
    this.aiNote = '',
    this.service,
    this.ayurveda,
  });

  @override
  State<CarePlanScreen> createState() => _CarePlanScreenState();
}

class _MedRow {
  final TextEditingController name, dose, frequency, timing, anupana, days;
  _MedRow(PlanMedicine m)
      : name = TextEditingController(text: m.name),
        dose = TextEditingController(text: m.dose),
        frequency = TextEditingController(text: m.frequency),
        timing = TextEditingController(text: m.timing),
        anupana = TextEditingController(text: m.anupana),
        days = TextEditingController(text: m.durationDays?.toString() ?? '');

  PlanMedicine get value => PlanMedicine(name.text.trim(),
      dose: dose.text.trim(),
      frequency: frequency.text.trim(),
      timing: timing.text.trim(),
      anupana: anupana.text.trim(),
      durationDays: int.tryParse(days.text.trim()));

  void dispose() {
    for (final c in [name, dose, frequency, timing, anupana, days]) {
      c.dispose();
    }
  }
}

class _CarePlanScreenState extends State<CarePlanScreen> {
  late final CarePlanService _service = widget.service ?? CarePlanService();
  CarePlanView? _view;

  /// Differences the doctor marked reviewed on the plan in effect: still
  /// shown, as "Reviewed – not resolved", until that plan is replaced by
  /// an edit (a new version). Reviewing changes nothing for the patient.
  /// Pending clinician approval of the conflict rule (docs/
  /// IMPLEMENTATION_TRACKER.md). Kept on this phone: the gate's view lists
  /// open conflicts only.
  List<PlanConflict> _reviewedOpen = const [];
  List<String> _ayurvedaHints = const [];
  String? _error;
  bool _busy = false;
  bool _editing = false;
  bool _aiDraft = false;
  String? _prescriptionId;

  final _instructions = TextEditingController();
  final _pathya = TextEditingController();
  final _apathya = TextEditingController();
  final _activity = TextEditingController();
  final _warning = TextEditingController();
  final _monitoring = TextEditingController();
  final List<_MedRow> _meds = [];
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now().add(const Duration(days: 29));
  DateTime? _followUp;

  String t(String key, String fallback) => tr(context, key, fallback);

  @override
  void initState() {
    super.initState();
    _loadAyurvedaHints();
    _prescriptionId = widget.prescriptionId;
    _load(
        prefill:
            widget.prescription.isNotEmpty || widget.aiNote.trim().isNotEmpty);
  }

  @override
  void dispose() {
    for (final c in [
      _instructions,
      _pathya,
      _apathya,
      _activity,
      _warning,
      _monitoring
    ]) {
      c.dispose();
    }
    for (final m in _meds) {
      m.dispose();
    }
    super.dispose();
  }

  /// The last clinician-confirmed Ayurveda findings, as labelled context.
  Future<void> _loadAyurvedaHints() async {
    final source =
        widget.ayurveda ?? (widget.service == null ? AyurvedaService() : null);
    if (source == null) return;
    try {
      final v = await source.view(widget.patient);
      final hints = ayurvedaCarePlanHints(v.latestConfirmed);
      if (mounted) setState(() => _ayurvedaHints = hints);
    } catch (_) {
      // Context only: the plan works without it.
    }
  }

  Future<void> _load({bool prefill = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = await _service.view(widget.patient);
      if (!mounted) return;
      setState(() => _view = v);
      // The reviewed-but-unresolved list comes after; the plan never waits.
      _readReviewed(v).then((reviewed) {
        if (mounted && identical(_view, v)) {
          setState(() => _reviewedOpen = reviewed);
        }
      });
      if (prefill) {
        _fill(
            carePlanPrefill(
                prescription: widget.prescription,
                aiNote: widget.aiNote,
                base: v.current?.content),
            ai: widget.aiNote.trim().isNotEmpty);
      } else if (v.draft?.content != null) {
        _prescriptionId = v.draft!.prescriptionId;
        _fill(v.draft!.content!, ai: v.draft!.aiDraft);
      }
    } on CopilotException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _fill(CarePlanContent c, {bool ai = false}) {
    for (final m in _meds) {
      m.dispose();
    }
    _meds
      ..clear()
      ..addAll(c.medicines.map(_MedRow.new));
    _instructions.text = c.instructions;
    _pathya.text = c.pathya.join('\n');
    _apathya.text = c.apathya.join('\n');
    _activity.text = c.activity.join('\n');
    _warning.text = c.warningSigns.join('\n');
    _monitoring.text = c.monitoring
        .map((m) => m.howOften.isEmpty ? m.what : '${m.what} | ${m.howOften}')
        .join('\n');
    final today = DateTime.now();
    final d0 = DateTime(today.year, today.month, today.day);
    _from = c.effectiveFrom.isBefore(d0) ? d0 : c.effectiveFrom;
    _to = c.effectiveTo.isBefore(_from)
        ? _from.add(const Duration(days: 29))
        : c.effectiveTo;
    _followUp = c.followUp;
    setState(() {
      _aiDraft = ai;
      _editing = true;
    });
  }

  List<String> _lines(TextEditingController c) => c.text
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  CarePlanContent get _content => CarePlanContent(
        instructions: _instructions.text,
        medicines: [for (final m in _meds) m.value],
        pathya: _lines(_pathya),
        apathya: _lines(_apathya),
        activity: _lines(_activity),
        warningSigns: _lines(_warning),
        monitoring: [
          for (final l in _lines(_monitoring))
            PlanMonitor(l.split('|').first.trim(),
                l.contains('|') ? l.split('|').skip(1).join('|').trim() : '')
        ],
        effectiveFrom: _from,
        effectiveTo: _to,
        followUp: _followUp,
      );

  void _say(String message) => ScaffoldMessenger.of(context)
      .showPolishedSnackBar(SnackBar(content: Text(message)));

  Future<StoredCarePlan?> _save() async {
    final c = _content;
    final problem = c.problem();
    if (problem != null) {
      final key = CarePlanStrings.problems[problem];
      _say(key == null ? problem : t(key, problem));
      return null;
    }
    setState(() => _busy = true);
    try {
      final draft = await _service.saveDraft(widget.patient, c,
          appointmentId: widget.appointmentId,
          prescriptionId: _prescriptionId,
          aiDraft: _aiDraft);
      return draft;
    } on CopilotException catch (e) {
      _say(e.message);
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveDraft() async {
    final d = await _save();
    if (d != null && mounted) {
      _say(t(CarePlanStrings.draftSaved,
          'Draft saved. The patient does not see it until you approve it.'));
      await _load();
    }
  }

  /// Saves the draft, shows exactly what will be approved, and approves it
  /// only after the doctor ticks that they reviewed it and taps Approve.
  Future<void> _reviewAndApprove() async {
    final draft = await _save();
    if (draft == null || !mounted) return;
    final ok = await showPolishedDialog<bool>(
      context: context,
      builder: (_) => CarePlanApproveDialog(
          patientName: widget.patientName,
          content: _content,
          aiDraft: _aiDraft),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final plan = await _service.approve(widget.patient, draft);
      if (!mounted) return;
      _say(t(CarePlanStrings.approved,
              'Approved. The patient now sees version {v}.')
          .replaceAll('{v}', '${plan.version ?? ''}'));
      setState(() => _editing = false);
      await _load();
    } on CopilotException catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _withdraw(StoredCarePlan plan) async {
    final reason = await showPolishedDialog<String>(
        context: context, builder: (_) => const CarePlanWithdrawDialog());
    if (reason == null || reason.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.withdraw(widget.patient, plan, reason);
      if (mounted) {
        _say(t(CarePlanStrings.withdrawn,
            'Plan withdrawn. The patient no longer sees it as current.'));
      }
      await _load();
    } on CopilotException catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickDate(String which) async {
    final initial = which == 'from'
        ? _from
        : which == 'to'
            ? _to
            : (_followUp ?? _to);
    final today = DateTime.now();
    final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(today.year, today.month, today.day),
        lastDate: today.add(const Duration(days: 425)));
    if (picked == null) return;
    setState(() {
      if (which == 'from') _from = picked;
      if (which == 'to') _to = picked;
      if (which == 'follow') _followUp = picked;
    });
  }

  String _d(DateTime d) => '${d.day}/${d.month}/${d.year}';

  Widget _field(TextEditingController c, String label,
          {String? hint, int lines = 1, Key? key}) =>
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
          key: key,
          controller: c,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 8,
          decoration: InputDecoration(
              labelText: label,
              hintText: hint,
              border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final v = _view;
    return Scaffold(
      appBar: AppBar(
          title: Text(
              '${t(CarePlanStrings.title, 'Care plan')}: ${widget.patientName}',
              style: Clay.heading(20))),
      body: _busy && v == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null)
                  Text(_error!, style: Clay.text(14, color: Clay.red)),
                if (v != null) ..._current(v),
                if (v != null &&
                    (v.conflicts.isNotEmpty || _reviewedOpen.isNotEmpty))
                  _conflicts(v),
                if (!_editing)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: ClayButton(
                      key: const ValueKey('care-plan-edit'),
                      label: v?.current == null
                          ? t(CarePlanStrings.writeNew, 'Write a care plan')
                          : t(CarePlanStrings.edit,
                              'Edit (makes a new version)'),
                      expand: true,
                      onPressed: _busy
                          ? null
                          : () => _fill(v?.current?.content ??
                              carePlanPrefill(base: null)),
                    ),
                  ),
                if (_editing) _editor(),
                if (v != null && v.history.isNotEmpty) _history(v),
              ],
            ),
    );
  }

  List<Widget> _current(CarePlanView v) {
    final c = v.current;
    return [
      GlassCard(
        key: const ValueKey('care-plan-current'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(CarePlanStrings.current, 'Current plan'),
              style: Clay.label(color: Clay.muted)),
          const SizedBox(height: 6),
          if (c == null)
            Text(t(CarePlanStrings.none, 'No approved plan in effect.'),
                style: Clay.text(15))
          else ...[
            Text(
                '${t(CarePlanStrings.version, 'Version')} ${c.version} · ${c.doctorName} · '
                '${c.approvedOn ?? ''} → ${c.effectiveTo}',
                style: Clay.text(15, weight: FontWeight.w700)),
            const SizedBox(height: 10),
            ClayButton(
              key: const ValueKey('care-plan-withdraw'),
              label: t(CarePlanStrings.withdraw, 'Withdraw plan'),
              tone: ClayTone.danger,
              small: true,
              onPressed: _busy ? null : () => _withdraw(c),
            ),
          ],
          if (v.upcoming != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                  '${t(CarePlanStrings.version, 'Version')} ${v.upcoming!.version} '
                  '${t(CarePlanStrings.starts, 'starts')} ${_d(v.upcoming!.content!.effectiveFrom)}'),
            ),
        ]),
      ),
    ];
  }

  String get _reviewedKey => 'care_plan_reviewed_open_${widget.patient}';

  /// The reviewed differences kept for the plan now in effect; none once
  /// that plan has been replaced (or there is none).
  Future<List<PlanConflict>> _readReviewed(CarePlanView v) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_reviewedKey);
      if (raw == null) return const [];
      final j = jsonDecode(raw);
      final plan = v.current?.id;
      if (j is! Map || plan == null || j['plan'] != plan) {
        await prefs.remove(_reviewedKey);
        return const [];
      }
      return [
        for (final c in (j['conflicts'] as List? ?? const []))
          if (c is Map)
            PlanConflict('${c['m'] ?? ''}', '${c['p'] ?? ''}', '${c['r'] ?? ''}')
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _keepReviewed(int? plan, List<PlanConflict> list) async {
    if (plan == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          _reviewedKey,
          jsonEncode({
            'plan': plan,
            'conflicts': [
              for (final c in list)
                {'m': c.medicine, 'p': c.planSays, 'r': c.prescriptionSays}
            ],
          }));
    } catch (_) {}
  }

  Widget _conflictLine(PlanConflict c) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(CopilotStrings.fill(
            t(CarePlanStrings.conflictLine,
                '{medicine}: plan "{plan}" / prescription "{rx}"'),
            {
              'medicine': c.medicine,
              'plan': c.planSays,
              'rx': c.prescriptionSays
            })),
      );

  /// The open differences ([CarePlanView.conflicts]) and those already
  /// reviewed but not resolved. "Update care plan" is the primary action;
  /// "Mark reviewed" only records that the doctor has looked.
  Widget _conflicts(CarePlanView v) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: GlassCard(
          key: const ValueKey('care-plan-conflicts'),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                t(CarePlanStrings.conflicts,
                    "The patient's app found differences with a prescription"),
                style:
                    Clay.text(15, weight: FontWeight.w700, color: Clay.accent)),
            for (final c in v.conflicts) _conflictLine(c),
            if (_reviewedOpen.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                  key: const ValueKey('care-plan-conflicts-reviewed-open'),
                  t(CarePlanStrings.reviewedNotResolved,
                      'Reviewed – not resolved'),
                  style: Clay.label(color: Clay.muted)),
              for (final c in _reviewedOpen) _conflictLine(c),
            ],
            const SizedBox(height: 6),
            Text(
                t(CarePlanStrings.conflictsNote,
                    "Marking as reviewed does not change the patient's instructions. Reminders keep following the current care plan until you update the plan or the prescription."),
                style: Clay.text(13, color: Clay.muted)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              ClayButton(
                key: const ValueKey('care-plan-conflicts-update'),
                label: t(CarePlanStrings.updatePlan, 'Update care plan'),
                small: true,
                onPressed: _busy || _editing
                    ? null
                    : () => _fill(v.current?.content ??
                        carePlanPrefill(base: null)),
              ),
              if (v.conflicts.isNotEmpty)
                ClayButton(
                  key: const ValueKey('care-plan-conflicts-reviewed'),
                  label: t(CarePlanStrings.reviewed, 'Mark reviewed'),
                  small: true,
                  tone: ClayTone.white,
                  onPressed: _busy ? null : _markConflictsReviewed,
                ),
            ]),
          ]),
        ),
      );

  /// Asks first, then tells the gate the doctor has looked at every open
  /// conflict, and shows the refreshed plan from its answer. The conflicts stay in the history.
  Future<void> _markConflictsReviewed() async {
    final n = _view?.conflicts.length ?? 0;
    final ok = await showPolishedDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(t(CarePlanStrings.conflictsConfirmTitle,
            'Mark the differences reviewed?')),
        content: Text(CopilotStrings.fill(
            t(CarePlanStrings.conflictsConfirmBody,
                "You have looked at {n} difference(s) the patient's app found. Marking as reviewed does not change the patient's instructions. Reminders keep following the current care plan until you update the plan or the prescription."),
            {'n': '$n'})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(t(CarePlanStrings.cancel, 'Cancel'))),
          FilledButton(
            key: const ValueKey('care-plan-conflicts-confirm'),
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(t(CarePlanStrings.reviewed, 'Mark reviewed')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final seen = [..._reviewedOpen, ...?_view?.conflicts];
      final r = await _service.conflictsReviewed(widget.patient);
      // Still in effect, so still unresolved: keep showing them.
      final plan = r.view.current?.id;
      final kept = plan != null && plan == _view?.current?.id
          ? seen
          : const <PlanConflict>[];
      unawaited(_keepReviewed(plan, kept));
      if (!mounted) return;
      setState(() {
        _view = r.view;
        _reviewedOpen = kept;
      });
      _say(CopilotStrings.fill(
          t(CarePlanStrings.conflictsReviewedDone,
              'Marked {n} difference(s) reviewed.'),
          {'n': '${r.reviewed}'}));
      // The gate's answer is the refreshed view; no reload, so a draft
      // being edited is kept as it is.
    } on CopilotException catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _editor() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: GlassCard(
          key: const ValueKey('care-plan-editor'),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t(CarePlanStrings.draft, 'Draft'), style: Clay.heading(19)),
            if (_aiDraft)
              Container(
                key: const ValueKey('care-plan-ai-banner'),
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Clay.orange.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12)),
                child: Text(
                    t(CarePlanStrings.aiDraft,
                        "AI draft from Swastu's visit note. Check every line; nothing reaches the patient until you approve."),
                    style: Clay.text(13.5,
                        color: Clay.ink, weight: FontWeight.w600)),
              ),
            _field(_instructions,
                t(CarePlanStrings.instructions, 'Clinical instructions'),
                lines: 3),
            const SizedBox(height: 12),
            ClaySectionTitle(t(CarePlanStrings.medicines, 'Medicine schedule')),
            for (var i = 0; i < _meds.length; i++) _medRow(i),
            ClayButton(
              label: t(CarePlanStrings.addMedicine, 'Add medicine'),
              small: true,
              tone: ClayTone.white,
              onPressed: () =>
                  setState(() => _meds.add(_MedRow(const PlanMedicine('')))),
            ),
            if (_ayurvedaHints.isNotEmpty)
              Container(
                key: const ValueKey('care-plan-ayurveda-hints'),
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: Clay.mint, borderRadius: BorderRadius.circular(12)),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          t(AyurvedaStrings.carePlanHint,
                              AyurvedaStrings.fallback(
                                  AyurvedaStrings.carePlanHint)),
                          style: Clay.text(13.5,
                              color: Clay.deep, weight: FontWeight.w700)),
                      for (final h in _ayurvedaHints)
                        Text(h, style: Clay.text(14)),
                    ]),
              ),
            _field(_pathya, t(CarePlanStrings.pathya, 'Pathya (one per line)'),
                lines: 2),
            _field(
                _apathya, t(CarePlanStrings.apathya, 'Apathya (one per line)'),
                lines: 2),
            _field(_activity,
                t(CarePlanStrings.activity, 'Activity (one per line)'),
                lines: 2),
            _field(
                _monitoring,
                t(CarePlanStrings.monitoring,
                    'Monitoring: what | how often (one per line)'),
                lines: 2),
            _field(
                _warning,
                t(CarePlanStrings.warning,
                    'Warning signs: seek care at once (one per line)'),
                lines: 2),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ActionChip(
                  label:
                      Text('${t(CarePlanStrings.from, 'From')} ${_d(_from)}'),
                  onPressed: () => _pickDate('from')),
              ActionChip(
                  key: const ValueKey('care-plan-to'),
                  label:
                      Text('${t(CarePlanStrings.until, 'Until')} ${_d(_to)}'),
                  onPressed: () => _pickDate('to')),
              ActionChip(
                  label: Text(
                      '${t(CarePlanStrings.followUp, 'Follow-up')} ${_followUp == null ? '—' : _d(_followUp!)}'),
                  onPressed: () => _pickDate('follow')),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: ClayButton(
                  key: const ValueKey('care-plan-save'),
                  label: t(CarePlanStrings.save, 'Save draft'),
                  tone: ClayTone.white,
                  onPressed: _busy ? null : _saveDraft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClayButton(
                  key: const ValueKey('care-plan-approve'),
                  label: t(CarePlanStrings.review, 'Review and approve'),
                  loading: _busy,
                  onPressed: _busy ? null : _reviewAndApprove,
                ),
              ),
            ]),
          ]),
        ),
      );

  Widget _medRow(int i) {
    final m = _meds[i];
    Widget box(TextEditingController c, String label, {double w = 150}) =>
        SizedBox(
          width: w,
          child: TextField(
              controller: c,
              decoration: InputDecoration(
                  labelText: label,
                  isDense: true,
                  border: const OutlineInputBorder())),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
          color: Clay.mint, borderRadius: BorderRadius.circular(14)),
      child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            box(m.name, t(CarePlanStrings.medName, 'Medicine'), w: 220),
            box(m.dose, t(CarePlanStrings.medDose, 'Dose'), w: 110),
            box(m.frequency, t(CarePlanStrings.medFrequency, 'How often'),
                w: 130),
            box(m.timing, t(CarePlanStrings.medTiming, 'Timing'), w: 160),
            box(m.anupana, t(CarePlanStrings.medAnupana, 'Anupana'), w: 130),
            box(m.days, t(CarePlanStrings.medDays, 'Days'), w: 80),
            IconButton(
              tooltip: t(CarePlanStrings.remove, 'Remove'),
              icon: const AppIcon(AppIcons.deleteOutline),
              onPressed: () => setState(() => _meds.removeAt(i).dispose()),
            ),
          ]),
    );
  }

  Widget _history(CarePlanView v) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClaySectionTitle(t(CarePlanStrings.history, 'Version history')),
          for (final h in v.history)
            GlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${t(CarePlanStrings.version, 'Version')} ${h.version ?? '—'} · ${h.status} · ${h.doctorName}',
                        style: Clay.text(14, weight: FontWeight.w700)),
                    for (final a in h.audit)
                      Text(
                          '${DateTime.fromMillisecondsSinceEpoch(a.at * 1000).toLocal().toString().substring(0, 16)} '
                          '${a.action}${a.detail.isEmpty ? '' : ': ${a.detail}'}',
                          style: Clay.text(12.5, color: Clay.muted)),
                  ]),
            ),
        ]),
      );
}

/// Shows exactly what will be approved; Approve works only once the doctor
/// ticks that they reviewed it.
class CarePlanApproveDialog extends StatefulWidget {
  final String patientName;
  final CarePlanContent content;
  final bool aiDraft;
  const CarePlanApproveDialog(
      {super.key,
      required this.patientName,
      required this.content,
      this.aiDraft = false});

  @override
  State<CarePlanApproveDialog> createState() => _CarePlanApproveDialogState();
}

class _CarePlanApproveDialogState extends State<CarePlanApproveDialog> {
  bool _reviewed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.content;
    String t(String k, String f) => tr(context, k, f);
    String line(String k, String f, String v) =>
        t(k, f).replaceAll('{v}', v);
    final lines = <String>[
      if (c.instructions.trim().isNotEmpty) c.instructions.trim(),
      for (final m in c.medicines)
        [
          m.name,
          m.dose,
          m.frequency,
          m.timing,
          if (m.anupana.isNotEmpty)
            line(CarePlanStrings.lineAnupana, 'Anupana: {v}', m.anupana),
          if (m.durationDays != null)
            line(CarePlanStrings.lineDays, '{v} days', '${m.durationDays}')
        ].where((x) => x.isNotEmpty).join(' · '),
      if (c.pathya.isNotEmpty)
        line(CarePlanStrings.linePathya, 'Pathya: {v}', c.pathya.join('; ')),
      if (c.apathya.isNotEmpty)
        line(CarePlanStrings.lineApathya, 'Apathya: {v}',
            c.apathya.join('; ')),
      if (c.activity.isNotEmpty)
        line(CarePlanStrings.lineActivity, 'Activity: {v}',
            c.activity.join('; ')),
      if (c.monitoring.isNotEmpty)
        line(
            CarePlanStrings.lineMonitor,
            'Monitor: {v}',
            c.monitoring
                .map((m) => '${m.what} ${m.howOften}'.trim())
                .join('; ')),
      if (c.warningSigns.isNotEmpty)
        line(CarePlanStrings.lineWarning, 'Warning signs: {v}',
            c.warningSigns.join('; ')),
      '${c.effectiveFrom.day}/${c.effectiveFrom.month}/${c.effectiveFrom.year} → ${c.effectiveTo.day}/${c.effectiveTo.month}/${c.effectiveTo.year}',
    ];
    return AlertDialog(
      title: Text(
          '${t(CarePlanStrings.approveTitle, 'Approve care plan for')} ${widget.patientName}'),
      content: SingleChildScrollView(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final l in lines)
                Padding(
                    padding: const EdgeInsets.only(bottom: 6), child: Text(l)),
              CheckboxListTile(
                key: const ValueKey('care-plan-reviewed'),
                contentPadding: EdgeInsets.zero,
                value: _reviewed,
                onChanged: (v) => setState(() => _reviewed = v == true),
                title: Text(widget.aiDraft
                    ? t(CarePlanStrings.confirmAi,
                        'I have checked every line of this AI-assisted draft and approve it as my plan.')
                    : t(CarePlanStrings.confirm,
                        'I have reviewed this plan and approve it.')),
              ),
            ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t(CarePlanStrings.cancel, 'Cancel'))),
        FilledButton(
          key: const ValueKey('care-plan-approve-confirm'),
          onPressed: _reviewed ? () => Navigator.pop(context, true) : null,
          child: Text(t(CarePlanStrings.approve, 'Approve')),
        ),
      ],
    );
  }
}

/// Asks why; withdraws only with a reason.
class CarePlanWithdrawDialog extends StatefulWidget {
  const CarePlanWithdrawDialog({super.key});

  @override
  State<CarePlanWithdrawDialog> createState() => _CarePlanWithdrawDialogState();
}

class _CarePlanWithdrawDialogState extends State<CarePlanWithdrawDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String t(String k, String f) => tr(context, k, f);
    return AlertDialog(
      title: Text(t(CarePlanStrings.withdrawTitle, 'Withdraw this plan?')),
      content: TextField(
        key: const ValueKey('care-plan-withdraw-reason'),
        controller: _reason,
        maxLength: 200,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
            labelText: t(CarePlanStrings.withdrawReason,
                'Reason (the patient is told the plan ended)')),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t(CarePlanStrings.cancel, 'Cancel'))),
        FilledButton(
          key: const ValueKey('care-plan-withdraw-confirm'),
          onPressed: _reason.text.trim().isEmpty
              ? null
              : () => Navigator.pop(context, _reason.text.trim()),
          child: Text(t(CarePlanStrings.withdraw, 'Withdraw plan')),
        ),
      ],
    );
  }
}

/// After Smart Prescribe sent a prescription: offers a care plan drafted
/// from it (and from Swastu's visit-note plan, as an AI draft). Nothing is
/// approved here; the doctor reviews and approves on the care plan screen.
Future<void> offerCarePlanAfterPrescription(BuildContext context,
    {required Object? result,
    required String? patient,
    required String patientName,
    String? appointmentId}) async {
  if (result is! PrescriptionSent || patient == null || patient.isEmpty) return;
  String t(String k, String f) => tr(context, k, f);
  final go = await showPolishedDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      content: Text(t(CarePlanStrings.afterRx,
          'Prescription sent. Make a care plan from it?')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t(CarePlanStrings.cancel, 'Cancel'))),
        FilledButton(
          key: const ValueKey('care-plan-offer'),
          onPressed: () => Navigator.pop(context, true),
          child: Text(t(CarePlanStrings.button, 'Care plan')),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return;
  await Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => CarePlanScreen(
        patient: patient,
        patientName: patientName,
        appointmentId: appointmentId,
        prescription: result.medicines,
        prescriptionId: result.prescriptionId,
        aiNote: result.aiPlanNote,
      ),
    ),
  );
}
