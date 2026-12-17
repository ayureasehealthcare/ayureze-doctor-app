import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/services/swastu_plan_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Swastu's summary since the last visit as an AI draft, with its source and
/// date (Phase J). Nothing here reaches Swastu until the doctor approves.
/// Patient-reported text is not included (shown apart by the card).
({String text, List<String> sources}) swastuPlanSeed(CopilotBrief brief, CopilotTr t) {
  final since = brief.since ?? '';
  final lines = <String>[
    CopilotStrings.fill(t(CopilotStrings.spSummaryHead), {'date': since}),
    for (final b in brief.bullets) '- $b',
  ];
  final sources = <String>[
    CopilotStrings.fill(t(CopilotStrings.spSrcBrief), {'date': since}),
  ];
  // The patient's own words (Swastu memory, visit notes) are never copied into the plan text: they are shown
  // apart, quoted, as patient-reported (see _patientReported). The doctor writes the plan.
  lines
    ..add('')
    ..add(t(CopilotStrings.spPlanHead))
    ..add('- ');
  return (text: lines.join('\n'), sources: sources);
}

/// The doctor's notes and plan for Swastu, under the pre-visit brief. Hidden
/// unless the remote flag is on (see [SwastuPlanService.enabled]).
class SwastuPlanCard extends StatefulWidget {
  final String? patient;
  final SwastuPlanService? service;
  final Future<CopilotBrief> Function(String patient, {bool refresh})? loadBrief;

  /// For tests; the app reads the remote flag.
  final bool? enabled;
  final DateTime Function()? today;

  const SwastuPlanCard({super.key, required this.patient, this.service, this.loadBrief, this.enabled, this.today});

  @override
  State<SwastuPlanCard> createState() => _SwastuPlanCardState();
}

class _SwastuPlanCardState extends State<SwastuPlanCard> {
  final _text = TextEditingController();
  SwastuPlanView? _view;
  CopilotBrief? _brief;
  List<String> _sources = const [];
  bool _aiDraft = false;
  bool _reviewed = false;
  bool _busy = false;
  String? _error;
  String? _info;
  late DateTime _until;

  SwastuPlanService get _service => widget.service ?? SwastuPlanService();
  bool get _on => widget.enabled ?? SwastuPlanService.enabled;
  String t(String key) => CopilotStrings.of(context)(key);
  static final _day = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    final now = (widget.today ?? DateTime.now)();
    _until = DateTime(now.year, now.month, now.day).add(const Duration(days: 30));
    if (_on && (widget.patient ?? '').isNotEmpty) _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String _message(Object e) {
    if (e is SwastuPlanException) {
      if (e.status == 403) return t(CopilotStrings.spNotYours);
      if (e.status == 409) return t(CopilotStrings.spChanged);
      if (e.status == 422 || e.status == 413) return e.message;
    }
    return t(CopilotStrings.spFailed);
  }

  Future<void> _run(Future<void> Function() step) async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      await step();
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(SwastuPlanView v) {
    final d = v.draft;
    _view = v;
    if (d != null) {
      _text.text = d.text;
      _sources = d.sources;
      _aiDraft = d.aiDraft;
      _until = DateTime.tryParse(d.validUntil) ?? _until;
    }
  }

  Future<void> _load() => _run(() async {
        final v = await _service.load(widget.patient!);
        CopilotBrief? brief;
        try {
          brief = await (widget.loadBrief ?? CopilotService().brief)(widget.patient!);
        } catch (_) {}
        if (!mounted) return;
        setState(() {
          _show(v);
          _brief = brief;
        });
      });

  void _startFromSummary() {
    final b = _brief;
    if (b == null) return;
    final seed = swastuPlanSeed(b, t);
    setState(() {
      _text.text = seed.text;
      _sources = seed.sources;
      _aiDraft = true;
      _reviewed = false;
    });
  }

  Future<SwastuPlanView> _save() => _service.saveDraft(widget.patient!,
      text: _text.text.trim(), validUntil: _day.format(_until), aiDraft: _aiDraft, sources: _sources);

  Future<void> _saveDraft() => _run(() async {
        if (_text.text.trim().isEmpty) throw SwastuPlanException(422, t(CopilotStrings.spEmpty));
        final v = await _save();
        if (mounted) {
          setState(() {
            _show(v);
            _info = t(CopilotStrings.spSaved);
          });
        }
      });

  Future<bool> _ask(String message, String action) async {
    final ok = await showPolishedDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(t(CopilotStrings.spCancel))),
          FilledButton(
              key: ValueKey('sp-confirm-$action'),
              onPressed: () => Navigator.pop(c, true),
              child: Text(t(CopilotStrings.spConfirm))),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _approve() async {
    if (_text.text.trim().isEmpty) {
      setState(() => _error = t(CopilotStrings.spEmpty));
      return;
    }
    final ok =
        await _ask(CopilotStrings.fill(t(CopilotStrings.spApproveConfirm), {'date': _day.format(_until)}), 'approve');
    if (!ok || !mounted) return;
    await _run(() async {
      // The draft is saved first, so the approval quotes exactly this text.
      final saved = await _save();
      final fp = saved.draft?.fingerprint ?? '';
      final v = await _service.approve(widget.patient!, fp);
      if (mounted) {
        setState(() {
          _view = v;
          _text.clear();
          _sources = const [];
          _aiDraft = false;
          _reviewed = false;
          _info = t(CopilotStrings.spApproved);
        });
      }
    });
  }

  Future<void> _reject() async {
    final ok = await _ask(t(CopilotStrings.spRejectConfirm), 'reject');
    if (!ok || !mounted) return;
    await _run(() async {
      final v = await _service.reject(widget.patient!);
      if (mounted) {
        setState(() {
          _view = v;
          _text.clear();
          _sources = const [];
          _aiDraft = false;
          _reviewed = false;
          _info = t(CopilotStrings.spRejected);
        });
      }
    });
  }

  Future<void> _resend() => _run(() async {
        final v = await _service.resend(widget.patient!);
        if (mounted) setState(() => _view = v);
      });

  Future<void> _pickDate() async {
    final now = (widget.today ?? DateTime.now)();
    final first = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
        context: context,
        initialDate: _until.isBefore(first) ? first : _until,
        firstDate: first,
        lastDate: first.add(const Duration(days: 365)));
    if (picked != null && mounted) setState(() => _until = picked);
  }

  Widget _small(String text, {Color? color, Key? key}) => Padding(
        key: key,
        padding: const EdgeInsets.only(top: 6),
        child: Text(text, style: TextStyle(fontSize: 12.5, color: color ?? AyurezeTheme.lightTextSecondary)),
      );

  Widget _current(SwastuPlan c) {
    final sync = switch (c.sync) {
      'sent' => t(CopilotStrings.spSyncSent),
      'no_app' => t(CopilotStrings.spSyncNoApp),
      _ => t(CopilotStrings.spSyncFailed),
    };
    return Container(
      key: const ValueKey('sp-current'),
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: Clay.mint, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            CopilotStrings.fill(t(CopilotStrings.spCurrent), {
              'v': c.version ?? '',
              'doctor': c.doctorName,
              'date': c.approvedOn ?? '',
              'until': c.validUntil,
            }),
            style: Clay.text(13.5, color: Clay.deep, weight: FontWeight.w700)),
        Padding(padding: const EdgeInsets.only(top: 4), child: Text(c.text, style: const TextStyle(fontSize: 14))),
        _small(sync, key: ValueKey('sp-sync-${c.sync}')),
        if (c.sync == 'failed' || c.sync == 'pending')
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
                key: const ValueKey('sp-resend'),
                onPressed: _busy ? null : _resend,
                child: Text(t(CopilotStrings.spResend))),
          ),
      ]),
    );
  }

  /// What the patient said (Swastu memory with consent, notes for the visit), quoted with date and source. Read
  /// only: not part of the plan text the doctor approves.
  List<Widget> _patientReported(CopilotBrief b) {
    final memory = b.swastuMemory?.items ?? const <SwastuMemoryItem>[];
    final notes = b.visitNotes;
    if (memory.isEmpty && notes.isEmpty) return const [];
    return [
      Container(
        key: const ValueKey('sp-patient-reported'),
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(border: Border.all(color: Clay.mint), borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t(CopilotStrings.spPatientReported),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
          if (memory.isNotEmpty) _small(t(CopilotStrings.spToldHead)),
          for (final m in memory) Text('"${m.text}" (${m.date})', style: const TextStyle(fontSize: 13)),
          if (notes.isNotEmpty) _small(t(CopilotStrings.spQuestionsHead)),
          for (final n in notes)
            Text('"${n.text}"${n.day.isEmpty ? '' : ' (${n.day})'}', style: const TextStyle(fontSize: 13)),
        ]),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (!_on || (widget.patient ?? '').isEmpty) return const SizedBox.shrink();
    final current = _view?.current;
    final memory = _brief?.swastuMemory;
    return GlassCard(
      key: const ValueKey('swastu-plan-card'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t(CopilotStrings.spTitle), style: Clay.text(15.5, color: Clay.deep, weight: FontWeight.w700)),
        if (current != null) _current(current),
        if (_brief != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                key: const ValueKey('sp-start'),
                onPressed: _busy ? null : _startFromSummary,
                icon: const AppIcon(AppIcons.autoAwesome, size: 18),
                label: Text(t(CopilotStrings.spStart))),
          ),
        if (memory?.consent == false) _small(t(CopilotStrings.spMemoryOff), key: const ValueKey('sp-memory-off')),
        if (_brief != null) ..._patientReported(_brief!),
        if (_aiDraft)
          Container(
            key: const ValueKey('sp-ai-banner'),
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0x26F08A4B), borderRadius: BorderRadius.circular(10)),
            child: Text(t(CopilotStrings.spAiDraft), style: const TextStyle(fontSize: 13)),
          ),
        if (_sources.isNotEmpty)
          _small('${t(CopilotStrings.spSources)}: ${_sources.join('; ')}', key: const ValueKey('sp-sources')),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: TextField(
            key: const ValueKey('sp-text'),
            controller: _text,
            minLines: 3,
            maxLines: 12,
            maxLength: 3000,
            onChanged: (_) => setState(() => _reviewed = false),
            decoration: InputDecoration(labelText: t(CopilotStrings.spTextLabel), border: const OutlineInputBorder()),
          ),
        ),
        Row(children: [
          Expanded(
              child: Text(CopilotStrings.fill(t(CopilotStrings.spValidUntil), {'date': _day.format(_until)}),
                  key: const ValueKey('sp-until'))),
          TextButton(onPressed: _busy ? null : _pickDate, child: Text(t(CopilotStrings.spChangeDate))),
        ]),
        CheckboxListTile(
          key: const ValueKey('sp-reviewed'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _reviewed,
          onChanged: _busy ? null : (v) => setState(() => _reviewed = v == true),
          title: Text(t(CopilotStrings.spReviewed), style: const TextStyle(fontSize: 13)),
        ),
        if (_error != null) _small(_error!, color: Clay.red, key: const ValueKey('sp-error')),
        if (_info != null) _small(_info!, key: const ValueKey('sp-info')),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          ClayButton(
              key: const ValueKey('sp-approve'),
              label: t(CopilotStrings.spApprove),
              small: true,
              loading: _busy,
              onPressed: _busy || !_reviewed ? null : _approve),
          ClayButton(
              key: const ValueKey('sp-save'),
              label: t(CopilotStrings.spSaveDraft),
              tone: ClayTone.white,
              small: true,
              onPressed: _busy ? null : _saveDraft),
          if (_view?.draft != null)
            ClayButton(
                key: const ValueKey('sp-reject'),
                label: t(CopilotStrings.spReject),
                tone: ClayTone.white,
                small: true,
                onPressed: _busy ? null : _reject),
        ]),
      ]),
    );
  }
}
