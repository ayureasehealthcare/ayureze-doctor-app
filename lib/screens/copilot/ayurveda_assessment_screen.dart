import 'package:doctro/constant/ayurveda_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/services/ayurveda_service.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';

/// The visit's Ayurveda assessment (spec §26) for the doctor: collapsible
/// groups (Prakriti/Vikriti, digestion, sleep/strength/mind, diet and
/// lifestyle, Ashtavidha, Dashavidha, Roga/Rogi Pariksha, Samprapti
/// Ghataka, observations), quick chips and short notes. Every field is
/// optional. Drafts from the patient's app (self-assessed) and AI are
/// labelled and wait for the doctor to accept, edit or reject them;
/// findings the visit can't give are shown as "not assessed (video)" and
/// take no value. "Confirm findings" shows everything recorded and works
/// only after the doctor ticks that they assessed it; it makes a version
/// for this visit. The history lists earlier visits' confirmed findings.
class AyurvedaAssessmentScreen extends StatefulWidget {
  /// The patient for the gate (visit phone or Doctro user id).
  final String patient;
  final String patientName;
  final String? appointmentId;

  /// The appointment type the server sent ("video", "clinic"), if any.
  final String? appointmentType;

  /// Suggestions from an AI draft (field key -> value), shown as AI drafts.
  final Map<String, Object> aiSuggestions;
  final AyurvedaService? service;

  const AyurvedaAssessmentScreen({
    super.key,
    required this.patient,
    required this.patientName,
    this.appointmentId,
    this.appointmentType,
    this.aiSuggestions = const {},
    this.service,
  });

  @override
  State<AyurvedaAssessmentScreen> createState() =>
      _AyurvedaAssessmentScreenState();
}

class _AyurvedaAssessmentScreenState extends State<AyurvedaAssessmentScreen> {
  late final AyurvedaService _service = widget.service ?? AyurvedaService();
  AyurvedaView? _view;
  String? _error;
  bool _busy = false;

  String? _modality;
  final Map<String, Finding> _fields = {};
  final Set<String> _shared = {};
  final Set<String> _dismissed = {};
  final Set<String> _openGroups = {'prakriti'};
  final Set<String> _noteOpen = {};
  final Map<String, TextEditingController> _controllers = {};

  String t(String key) => tr(context, key, AyurvedaStrings.fallback(key));

  @override
  void initState() {
    super.initState();
    _modality = Modality.fromAppointmentType(widget.appointmentType);
    _load();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String id, String text) =>
      _controllers.putIfAbsent(id, () => TextEditingController(text: text));

  void _reset(AssessmentDraft d) {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
    _fields
      ..clear()
      ..addAll(d.fields);
    _shared
      ..clear()
      ..addAll(d.shared);
    _dismissed
      ..clear()
      ..addAll(d.dismissed);
    _modality = d.modality ?? _modality;
    _noteOpen
      ..clear()
      ..addAll(d.fields.entries
          .where((e) => e.value.note.isNotEmpty)
          .map((e) => e.key));
    for (final f in ayurvedaFields) {
      if (d.fields[f.key] case final Finding x
          when x.hasValue || x.note.isNotEmpty || x.pending) {
        _openGroups.add(f.group);
      }
    }
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final v = await _service.view(widget.patient,
          appointmentId: widget.appointmentId);
      if (!mounted) return;
      setState(() {
        _view = v;
        _reset(assessmentStart(
            modality: _modality,
            draft: v.draft,
            current: v.current,
            suggestions: v.suggestions,
            ai: widget.aiSuggestions));
      });
    } on CopilotException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = tr(context, 'load_failed',
            "Couldn't load. Check your internet and try again."));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  AssessmentDraft get _draft => AssessmentDraft(
      modality: _modality,
      fields: Map.of(_fields),
      shared: Set.of(_shared),
      dismissed: Set.of(_dismissed));

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showPolishedSnackBar(SnackBar(content: Text(message)));

  void _setModality(String m) {
    final cleared = <String>[
      for (final f in ayurvedaFields)
        if (ayurvedaBlocked(f.key, m) && (_fields[f.key]?.hasValue ?? false))
          ayurvedaTerm(f.key)
    ];
    setState(() {
      _modality = m;
      _fields.removeWhere((k, v) => ayurvedaBlocked(k, m));
      _shared.removeWhere((k) => ayurvedaBlocked(k, m));
    });
    if (cleared.isNotEmpty) {
      _say(t(AyurvedaStrings.modalityCleared)
          .replaceAll('{list}', cleared.join(', ')));
    }
  }

  void _edit(AyurvedaField f, Object value) {
    setState(() {
      final before = _fields[f.key];
      final empty = value is List ? value.isEmpty : '$value'.trim().isEmpty;
      if (empty && (before?.note ?? '').isEmpty) {
        _fields.remove(f.key);
        _shared.remove(f.key);
      } else {
        _fields[f.key] = editFinding(f.key, before, value, modality: _modality);
      }
    });
  }

  void _note(AyurvedaField f, String note) {
    final before = _fields[f.key];
    setState(() {
      if (before == null) {
        if (note.trim().isEmpty) return;
        _fields[f.key] = Finding(
            note: note,
            provenance: Provenance.observed,
            source: f.isMeasure && _modality != Modality.inPerson
                ? 'patient_reported'
                : 'clinician');
      } else {
        _fields[f.key] = before.copyWith(note: note);
        if (_fields[f.key]!.isEmpty) _fields.remove(f.key);
      }
    });
  }

  /// "Draft from my dictation": the doctor dictates (keyboard mic) or types
  /// what the patient said; the gate's AI drafter suggests history-based
  /// findings, added as AI drafts the doctor accepts, edits or rejects.
  /// Nothing is saved, confirmed or shared by this step.
  Future<void> _aiDraft() async {
    final transcript = await showPolishedDialog<String>(
      context: context,
      builder: (_) => _AiDictationDialog(t: t),
    );
    if (!mounted || transcript == null || transcript.isEmpty) return;
    final language = Localizations.localeOf(context).languageCode;
    setState(() => _busy = true);
    try {
      final ai = await _service.aiDraft(widget.patient, transcript,
          language: language);
      if (!mounted) return;
      final merged = withAiDraft(_draft, ai);
      setState(() => _reset(merged.draft));
      _say(merged.added == 0
          ? t(AyurvedaStrings.aiNone)
          : t(AyurvedaStrings.aiAdded).replaceAll('{n}', '${merged.added}'));
    } on CopilotException catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _accept(AyurvedaField f) =>
      setState(() => _fields[f.key] = acceptFinding(_fields[f.key]!));

  void _reject(AyurvedaField f) => setState(() {
        _fields.remove(f.key);
        _shared.remove(f.key);
        _dismissed.add(f.key);
        _controllers.remove('v:${f.key}')?.dispose();
      });

  void _notDone(AyurvedaField f, bool on) => setState(() {
        if (on) {
          _fields[f.key] = Finding(
              note: _fields[f.key]?.note ?? '', notAssessed: 'not_done');
          _shared.remove(f.key);
          _controllers.remove('v:${f.key}')?.dispose();
        } else {
          _fields.remove(f.key);
        }
      });

  bool _check() {
    final problem = _draft.problem();
    if (problem == 'modality') {
      _say(t(AyurvedaStrings.modalityNeeded));
      return false;
    }
    if (problem == 'empty') {
      _say(t(AyurvedaStrings.empty));
      return false;
    }
    if (widget.appointmentId == null ||
        !RegExp(r'^\d{1,12}$').hasMatch(widget.appointmentId!)) {
      _say(t(AyurvedaStrings.noVisit));
      return false;
    }
    return true;
  }

  Future<StoredAssessment?> _save() async {
    if (!_check()) return null;
    setState(() => _busy = true);
    try {
      return await _service.saveDraft(
          widget.patient, widget.appointmentId!, _draft);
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
      _say(t(AyurvedaStrings.saved));
      await _load();
    }
  }

  /// Saves, shows every finding with where it came from, and confirms only
  /// after the doctor ticks that they assessed it.
  Future<void> _confirm() async {
    final pending = _draft.pending;
    if (pending.isNotEmpty) {
      _say(t(AyurvedaStrings.pendingFirst)
          .replaceAll('{list}', pending.map(ayurvedaTerm).join(', ')));
      return;
    }
    final saved = await _save();
    if (saved == null || !mounted) return;
    final ok = await showPolishedDialog<bool>(
      context: context,
      builder: (_) => AyurvedaConfirmDialog(
          patientName: widget.patientName,
          assessment: saved,
          shared: _draft.sharedList),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final a = await _service.confirm(widget.patient, saved,
          shared: _draft.sharedList);
      if (!mounted) return;
      _say(
          t(AyurvedaStrings.confirmed).replaceAll('{v}', '${a.version ?? ''}'));
      await _load();
    } on CopilotException catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discard(StoredAssessment draft) async {
    setState(() => _busy = true);
    try {
      await _service.discard(widget.patient, draft);
      if (!mounted) return;
      _say(t(AyurvedaStrings.discarded));
      await _load();
    } on CopilotException catch (e) {
      _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final v = _view;
    return Scaffold(
      appBar: AppBar(
          title: Text('${t(AyurvedaStrings.title)}: ${widget.patientName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Clay.heading(20))),
      body: _busy && v == null
          ? const Center(child: CircularProgressIndicator())
          // Not loaded: an error and retry, not a blank assessment.
          : v == null && _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: ClayEmptyState(
                      key: const ValueKey('ayur-load-failed'),
                      icon: 'records',
                      message: _error!,
                      actionLabel: tr(context, 'load_retry', 'Try again'),
                      onAction: _load,
                    ),
                  ),
                )
              : ListView(
              key: const ValueKey('ayur-list'),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(_error!, style: Clay.text(15, color: Clay.red)),
                  ),
                _top(),
                for (final g in ayurvedaGroups) _group(g),
                if (v?.draft != null) _discardButton(v!.draft!),
                if (v != null && v.history.isNotEmpty) _history(v),
              ],
            ),
      // Save and Confirm stay in reach at the bottom: the groups run long.
      bottomNavigationBar: v == null && (_busy || _error != null)
          ? null
          : _actions(),
    );
  }

  Widget _top() {
    final pending = _draft.pending;
    return GlassCard(
      key: const ValueKey('ayur-top'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // The name again here: the app bar shortens it on big text.
        Text(
            '${widget.patientName}${widget.appointmentId != null ? ' · ${t(AyurvedaStrings.visit)} ${widget.appointmentId}' : ''}',
            style: Clay.heading(19)),
        const SizedBox(height: 8),
        Text(t(AyurvedaStrings.modality),
            style: Clay.text(15, weight: FontWeight.w700, color: Clay.deep)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (m, key, icon) in [
            (Modality.inPerson, AyurvedaStrings.inPerson, AppIcons.person),
            (Modality.video, AyurvedaStrings.video, AppIcons.videocam),
            (Modality.phone, AyurvedaStrings.phone, AppIcons.call),
          ])
            ChoiceChip(
              key: ValueKey('ayur-modality-$m'),
              avatar: AppIcon(icon, size: 18),
              label: Text(t(key), style: Clay.text(15)),
              selected: _modality == m,
              onSelected: _busy ? null : (_) => _setModality(m),
            ),
        ]),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('ayur-ai-draft'),
            onPressed: _busy ? null : _aiDraft,
            icon: const AppIcon(AppIcons.autoAwesome, size: 18),
            label: Text(t(AyurvedaStrings.aiButton), style: Clay.text(15)),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 6, children: [
          _badge(Provenance.selfAssessed),
          _badge(Provenance.aiDraft),
          _badge(Provenance.observed),
          _badge(Provenance.confirmed),
        ]),
        if (pending.isNotEmpty)
          Container(
            key: const ValueKey('ayur-drafts-banner'),
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Clay.orange.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12)),
            child: Text(t(AyurvedaStrings.draftsBanner),
                style: Clay.text(14, color: Clay.ink, weight: FontWeight.w600)),
          ),
        const SizedBox(height: 6),
        Text(
            t(AyurvedaStrings.recorded).replaceAll('{n}', '${_draft.recorded}'),
            style: Clay.text(14, color: Clay.muted)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AppIcon(AppIcons.lockOutline, size: 16, color: Clay.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(t(AyurvedaStrings.shareHint),
                key: const ValueKey('ayur-share-hint'),
                style: Clay.text(13.5, color: Clay.muted)),
          ),
        ]),
      ]),
    );
  }

  Widget _badge(String? provenance) {
    final (key, color) = switch (provenance) {
      Provenance.selfAssessed => (
          AyurvedaStrings.provSelf,
          AppLook.adapt(const Color(0xFF2F6FA3))
        ),
      Provenance.aiDraft => (AyurvedaStrings.provAi, Clay.accent),
      Provenance.confirmed => (AyurvedaStrings.provConfirmed, Clay.deep),
      _ => (AyurvedaStrings.provObserved, Clay.green1),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: color.withValues(alpha: 0.5))),
      child: Text(t(key),
          style: Clay.text(12.5, color: color, weight: FontWeight.w700)),
    );
  }

  Widget _group(String g) {
    final fields = ayurvedaFields.where((f) => f.group == g).toList();
    final open = _openGroups.contains(g);
    final count = fields
        .where((f) =>
            _fields[f.key] != null &&
            _fields[f.key]!.notAssessed == null &&
            (_fields[f.key]!.hasValue || _fields[f.key]!.note.isNotEmpty))
        .length;
    final pending = fields.where((f) => _fields[f.key]?.pending == true).length;
    final title = t(AyurvedaStrings.group(g));
    final parts = title.split(' · ');
    return GlassCard(
      key: ValueKey('ayur-group-$g'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 6, 10, 10),
      radius: 22,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          key: ValueKey('ayur-group-toggle-$g'),
          borderRadius: BorderRadius.circular(14),
          onTap: () =>
              setState(() => open ? _openGroups.remove(g) : _openGroups.add(g)),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(parts.first, style: Clay.heading(18)),
                      if (parts.length > 1)
                        Text(parts.skip(1).join(' · '),
                            style: Clay.text(14, color: Clay.muted)),
                      if (count > 0 || pending > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Wrap(spacing: 6, runSpacing: 4, children: [
                            if (count > 0)
                              ClayChip(t(AyurvedaStrings.recorded)
                                  .replaceAll('{n}', '$count')),
                            if (pending > 0) _badge(_pendingKind(fields)),
                          ]),
                        ),
                    ]),
              ),
              AppIcon(open ? AppIcons.expandLess : AppIcons.expandMore,
                  color: Clay.deep),
            ]),
          ),
        ),
        if (open) ...[
          if (g == 'dashavidha')
            Text(t(AyurvedaStrings.dashavidhaHint),
                style: Clay.text(13.5, color: Clay.muted)),
          if (g == 'samprapti')
            Text(t(AyurvedaStrings.sampraptiHint),
                style: Clay.text(13.5, color: Clay.muted)),
          for (final f in fields) _fieldRow(f),
        ],
      ]),
    );
  }

  /// The kind of draft waiting in a group (self-assessed first).
  String _pendingKind(List<AyurvedaField> fields) =>
      fields.any((f) => _fields[f.key]?.provenance == Provenance.selfAssessed)
          ? Provenance.selfAssessed
          : Provenance.aiDraft;

  Widget _fieldRow(AyurvedaField f) {
    final blocked = ayurvedaBlocked(f.key, _modality);
    final x = _fields[f.key];
    final pending = x?.pending == true;
    final label = t(AyurvedaStrings.field(f.key));
    final suggestion = _view?.suggestions[f.key];
    return Container(
      key: ValueKey('ayur-field-${f.key}'),
      // Full width, so every card in a group lines up whatever its chips.
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pending
            ? Clay.orange.withValues(alpha: 0.12)
            : (x?.hasValue ?? false)
                ? Clay.mint
                : AppLook.glass(0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(label,
                  style: Clay.text(15.5,
                      weight: FontWeight.w700, color: Clay.ink)),
              if (x != null &&
                  x.notAssessed == null &&
                  (x.hasValue || x.note.isNotEmpty))
                _badge(x.provenance),
              if (_shared.contains(f.key) && _draft.shareable(f.key))
                ClayChip(t(AyurvedaStrings.sharedTag)),
            ]),
        if (blocked)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(children: [
              AppIcon(AppIcons.block, size: 18, color: Clay.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    t(_modality == Modality.phone
                        ? AyurvedaStrings.notAssessedPhone
                        : AyurvedaStrings.notAssessedVideo),
                    key: ValueKey('ayur-na-${f.key}'),
                    style: Clay.text(14.5, color: Clay.muted)),
              ),
            ]),
          )
        else if (x?.notAssessed == 'not_done')
          Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(t(AyurvedaStrings.notAssessed),
                style: Clay.text(14.5, color: Clay.muted)),
            TextButton(
                onPressed: () => _notDone(f, false),
                child: Text(t(AyurvedaStrings.undoNotDone))),
          ])
        else ...[
          if (pending) ...[
            if (x!.provenance == Provenance.selfAssessed && suggestion != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    '${t(AyurvedaStrings.fromPatient)}: ${suggestion.detail.isNotEmpty ? suggestion.detail : ayurvedaShow(f.key, x)}'
                    '${suggestion.from.isNotEmpty ? ' · ${suggestion.from}' : ''}',
                    style: Clay.text(13.5, color: Clay.ink)),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Wrap(spacing: 8, runSpacing: 6, children: [
                ClayButton(
                  key: ValueKey('ayur-accept-${f.key}'),
                  label: t(AyurvedaStrings.accept),
                  small: true,
                  icon: AppIcons.check,
                  onPressed: () => _accept(f),
                ),
                ClayButton(
                  key: ValueKey('ayur-reject-${f.key}'),
                  label: t(AyurvedaStrings.reject),
                  small: true,
                  tone: ClayTone.white,
                  icon: AppIcons.close,
                  onPressed: () => _reject(f),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 6),
          _input(f, x),
          if (f.isMeasure &&
              _modality != null &&
              _modality != Modality.inPerson)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  t(AyurvedaStrings.remoteMeasure).replaceAll(
                      '{m}',
                      t(_modality == Modality.phone
                              ? AyurvedaStrings.phone
                              : AyurvedaStrings.video)
                          .toLowerCase()),
                  style: Clay.text(13, color: Clay.muted)),
            ),
          if (_noteOpen.contains(f.key))
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextField(
                key: ValueKey('ayur-note-${f.key}'),
                controller: _controller('n:${f.key}', x?.note ?? ''),
                maxLength: 300,
                minLines: 1,
                maxLines: 4,
                style: Clay.text(15),
                onChanged: (s) => _note(f, s),
                decoration: InputDecoration(
                    labelText: t(AyurvedaStrings.note),
                    isDense: true,
                    border: const OutlineInputBorder()),
              ),
            ),
          Wrap(spacing: 4, children: [
            if (!_noteOpen.contains(f.key))
              TextButton.icon(
                key: ValueKey('ayur-add-note-${f.key}'),
                onPressed: () => setState(() => _noteOpen.add(f.key)),
                icon: const AppIcon(AppIcons.editNote, size: 20),
                label: Text(t(AyurvedaStrings.addNote)),
              ),
            TextButton(
              key: ValueKey('ayur-not-done-${f.key}'),
              onPressed: () => _notDone(f, true),
              child: Text(t(AyurvedaStrings.markNotDone)),
            ),
          ]),
          // Per finding, off by default, only for a finding the doctor
          // will confirm (never a draft waiting for review or a note alone).
          if (_draft.shareable(f.key))
            SwitchListTile(
              key: ValueKey('ayur-share-${f.key}'),
              contentPadding: EdgeInsets.zero,
              value: _shared.contains(f.key),
              onChanged: _busy
                  ? null
                  : (on) => setState(
                      () => on ? _shared.add(f.key) : _shared.remove(f.key)),
              title: Text('${t(AyurvedaStrings.shareField)}: $label',
                  style: Clay.text(14.5, weight: FontWeight.w600)),
              subtitle: Text(t(AyurvedaStrings.shareNote),
                  style: Clay.text(13, color: Clay.muted)),
            ),
        ],
      ]),
    );
  }

  Widget _input(AyurvedaField f, Finding? x) {
    switch (f.kind) {
      case FieldKind.choice:
        return Wrap(spacing: 6, runSpacing: 6, children: [
          for (final c in f.choices)
            ChoiceChip(
              key: ValueKey('ayur-chip-${f.key}-$c'),
              label:
                  Text(ayurvedaChoiceLabel(f.key, c), style: Clay.text(14.5)),
              selected: x?.text == c,
              onSelected: (on) => _edit(f, on ? c : ''),
            ),
        ]);
      case FieldKind.multi:
        final chosen = x?.values ?? const <String>[];
        return Wrap(spacing: 6, runSpacing: 6, children: [
          for (final c in f.choices)
            FilterChip(
              key: ValueKey('ayur-chip-${f.key}-$c'),
              label:
                  Text(ayurvedaChoiceLabel(f.key, c), style: Clay.text(14.5)),
              selected: chosen.contains(c),
              onSelected: (on) => _edit(f, [
                for (final k in f.choices)
                  if (k == c ? on : chosen.contains(k)) k
              ]),
            ),
        ]);
      case FieldKind.text:
      case FieldKind.measure:
        return TextField(
          key: ValueKey('ayur-input-${f.key}'),
          controller: _controller('v:${f.key}', x?.text ?? ''),
          keyboardType: f.isMeasure
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.multiline,
          minLines: 1,
          maxLines: f.isMeasure ? 1 : 5,
          maxLength: f.isMeasure ? 7 : 600,
          style: Clay.text(15.5),
          onChanged: (s) => _edit(f, s),
          decoration: InputDecoration(
              hintText: f.unit.isEmpty ? null : f.unit,
              isDense: true,
              counterText: '',
              border: const OutlineInputBorder()),
        );
    }
  }

  Widget _actions() => Material(
        color: AppLook.card.withValues(alpha: 0.92),
        elevation: 8,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
            child: Row(children: [
              Expanded(
                child: ClayButton(
                  key: const ValueKey('ayur-save'),
                  label: t(AyurvedaStrings.save),
                  tone: ClayTone.white,
                  expand: true,
                  onPressed: _busy ? null : _saveDraft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClayButton(
                  key: const ValueKey('ayur-confirm'),
                  label: t(AyurvedaStrings.confirm),
                  icon: AppIcons.verified,
                  expand: true,
                  loading: _busy,
                  onPressed: _busy ? null : _confirm,
                ),
              ),
            ]),
          ),
        ),
      );

  Widget _discardButton(StoredAssessment draft) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          key: const ValueKey('ayur-discard'),
          onPressed: _busy ? null : () => _discard(draft),
          child: Text(t(AyurvedaStrings.discard),
              style: Clay.text(14.5, color: Clay.red)),
        ),
      );

  Widget _history(AyurvedaView v) => Padding(
        key: const ValueKey('ayur-history'),
        padding: const EdgeInsets.only(top: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClaySectionTitle(t(AyurvedaStrings.history)),
          for (final h in v.history)
            GlassCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              radius: 20,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        '${t(AyurvedaStrings.visit)} ${h.appointmentId ?? '—'} · '
                        '${t(AyurvedaStrings.version)} ${h.version ?? '—'} · ${h.status}',
                        style: Clay.text(15, weight: FontWeight.w700)),
                    Text(
                        [
                          h.doctorName,
                          h.confirmedOn ?? '',
                          _modalityName(h.modality)
                        ].where((s) => s.isNotEmpty).join(' · '),
                        style: Clay.text(13.5, color: Clay.muted)),
                    for (final l in h.summary()) Text(l, style: Clay.text(14)),
                    if (h.status == 'confirmed')
                      Text(
                          h.shared.isEmpty
                              ? t(AyurvedaStrings.sharedNone)
                              : '${t(AyurvedaStrings.sharedTag)}: ${h.shared.map(ayurvedaTerm).join(', ')}',
                          style: Clay.text(13.5,
                              color: Clay.deep, weight: FontWeight.w600)),
                    for (final a in h.audit)
                      Text(
                          '${DateTime.fromMillisecondsSinceEpoch(a.at * 1000).toLocal().toString().substring(0, 16)} '
                          '${a.action}${a.detail.isEmpty ? '' : ': ${a.detail}'}',
                          style: Clay.text(12.5, color: Clay.muted)),
                  ]),
            ),
        ]),
      );

  String _modalityName(String m) => switch (m) {
        Modality.inPerson => t(AyurvedaStrings.inPerson),
        Modality.video => t(AyurvedaStrings.video),
        Modality.phone => t(AyurvedaStrings.phone),
        _ => '',
      };
}

/// Shows every finding with where it came from, what was not assessed and
/// what is shared; Confirm works only once the doctor ticks.
class AyurvedaConfirmDialog extends StatefulWidget {
  final String patientName;
  final StoredAssessment assessment;

  /// The findings that will be shared with the patient (sent with the
  /// confirmation); none by default.
  final List<String> shared;
  const AyurvedaConfirmDialog(
      {super.key,
      required this.patientName,
      required this.assessment,
      this.shared = const []});

  @override
  State<AyurvedaConfirmDialog> createState() => _AyurvedaConfirmDialogState();
}

class _AyurvedaConfirmDialogState extends State<AyurvedaConfirmDialog> {
  bool _ticked = false;

  @override
  Widget build(BuildContext context) {
    String t(String k) => tr(context, k, AyurvedaStrings.fallback(k));
    final a = widget.assessment;
    final fromDrafts = a.fields.values
        .any((f) => f.source == 'patient_app' || f.source == 'ai');
    final notAssessed = [
      for (final f in ayurvedaFields)
        if (a.fields[f.key]?.notAssessed != null) ayurvedaTerm(f.key)
    ];
    return AlertDialog(
      title: Text('${t(AyurvedaStrings.confirmTitle)} ${widget.patientName}'),
      content: SingleChildScrollView(
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in ayurvedaFields)
                if (a.fields[f.key] case final Finding x
                    when x.notAssessed == null &&
                        (x.hasValue || x.note.isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                        '${ayurvedaTerm(f.key)}: ${ayurvedaShow(f.key, x)}'
                        '${x.note.isNotEmpty ? ' (${x.note})' : ''}'
                        '${x.source == 'patient_app' ? ' · ${t(AyurvedaStrings.provSelf)}' : x.source == 'ai' ? ' · ${t(AyurvedaStrings.provAi)}' : ''}'),
                  ),
              if (notAssessed.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                      '${t(AyurvedaStrings.notAssessed)}: ${notAssessed.join(', ')}',
                      style: TextStyle(color: Clay.muted)),
                ),
              Text(
                  widget.shared.isEmpty
                      ? t(AyurvedaStrings.sharedNone)
                      : '${t(AyurvedaStrings.sharedTag)}: ${widget.shared.map(ayurvedaTerm).join(', ')}',
                  key: const ValueKey('ayur-confirm-shared'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              CheckboxListTile(
                key: const ValueKey('ayur-confirm-tick'),
                contentPadding: EdgeInsets.zero,
                value: _ticked,
                onChanged: (v) => setState(() => _ticked = v == true),
                title: Text(t(fromDrafts
                    ? AyurvedaStrings.confirmTickDrafts
                    : AyurvedaStrings.confirmTick)),
              ),
            ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t(AyurvedaStrings.cancel))),
        FilledButton(
          key: const ValueKey('ayur-confirm-final'),
          onPressed: _ticked ? () => Navigator.pop(context, true) : null,
          child: Text(t(AyurvedaStrings.confirm)),
        ),
      ],
    );
  }
}

/// The dictation box of "Draft from my dictation". It owns its text
/// controller, so the controller lives until the dialog has finished
/// closing.
class _AiDictationDialog extends StatefulWidget {
  final String Function(String key) t;
  const _AiDictationDialog({required this.t});

  @override
  State<_AiDictationDialog> createState() => _AiDictationDialogState();
}

class _AiDictationDialogState extends State<_AiDictationDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return AlertDialog(
      title: Text(t(AyurvedaStrings.aiTitle)),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t(AyurvedaStrings.aiHint),
              style: Clay.text(14, color: Clay.muted)),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('ayur-ai-text'),
            controller: _text,
            autofocus: true,
            minLines: 4,
            maxLines: 10,
            maxLength: 6000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(t(AyurvedaStrings.cancel))),
        FilledButton(
            key: const ValueKey('ayur-ai-go'),
            onPressed: () => Navigator.pop(context, _text.text.trim()),
            child: Text(t(AyurvedaStrings.aiGo))),
      ],
    );
  }
}
