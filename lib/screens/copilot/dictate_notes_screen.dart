import 'dart:io';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/constant/app_icons.dart';

import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/screens/astra/prescription_screen.dart';
import 'package:doctro/screens/copilot/care_plan_screen.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Records the doctor's voice to a file; swappable in tests (no microphone).
abstract class NoteRecorder {
  Future<bool> start();
  Future<File?> stop();
  Future<void> dispose();
}

class _MicRecorder implements NoteRecorder {
  final AudioRecorder _recorder = AudioRecorder();

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/visit_notes_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _recorder.start(
        const RecordConfig(
            encoder: AudioEncoder.wav, sampleRate: 16000, numChannels: 1),
        path: path);
    return true;
  }

  @override
  Future<File?> stop() async {
    final path = await _recorder.stop();
    return path == null ? null : File(path);
  }

  @override
  Future<void> dispose() => _recorder.dispose();
}

/// The medicine list the prescription screen already loads (the Shopify
/// catalogue's available medicines).
Future<List<dynamic>> loadFormulary() =>
    AstraApiService().getAvailableMedicines();

typedef OpenPrescription = void Function(
    BuildContext context, List<Map<String, dynamic>> items, String diagnosis);

/// The speech-to-text language code for a dictation language ("en", "hi",
/// "ta"); the same codes the patient app sends to the transcriber.
String dictationLanguageCode(String language) => switch (language) {
      'hi' => 'hi-IN',
      'ta' => 'ta-IN',
      _ => 'en-IN',
    };

/// "Dictate notes": the doctor speaks (or types) the visit notes; Swastu
/// drafts a SOAP note and prescription items from those words only, matched
/// to the formulary. The doctor edits everything, then opens the prescription
/// screen pre-filled. Nothing is sent to the patient from here.
class DictateNotesScreen extends StatefulWidget {
  final String patient;
  final String patientId;
  final String patientName;
  final String? patientPhone;
  final String? appointmentId;
  final CopilotService? service;
  final NoteRecorder Function()? recorder;
  final Future<List<dynamic>> Function()? formulary;
  final OpenPrescription? openPrescription;

  const DictateNotesScreen({
    super.key,
    required this.patient,
    required this.patientId,
    required this.patientName,
    this.patientPhone,
    this.appointmentId,
    this.service,
    this.recorder,
    this.formulary,
    this.openPrescription,
  });

  @override
  State<DictateNotesScreen> createState() => _DictateNotesScreenState();
}

class _DictateNotesScreenState extends State<DictateNotesScreen> {
  late final CopilotService _service = widget.service ?? CopilotService();
  NoteRecorder? _recorder;
  final _transcript = TextEditingController();
  final Map<String, TextEditingController> _soap = {
    for (final k in NoteDraft.soapKeys) k: TextEditingController(),
  };
  String _language = 'en';
  bool _recording = false;
  bool _busy = false;
  String? _status;
  NoteDraft? _draft;
  List<dynamic>? _formulary;

  String _t(String key) => CopilotStrings.of(context)(key);

  @override
  void dispose() {
    _recorder?.dispose();
    _transcript.dispose();
    for (final c in _soap.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    _recorder ??= (widget.recorder ?? () => _MicRecorder())();
    if (!_recording) {
      final ok = await _recorder!.start();
      if (!mounted) return;
      setState(() {
        _recording = ok;
        _status =
            ok ? _t(CopilotStrings.dnListening) : _t(CopilotStrings.dnAllowMic);
      });
      return;
    }
    setState(() {
      _recording = false;
      _busy = true;
      _status = _t(CopilotStrings.dnTranscribing);
    });
    try {
      final file = await _recorder!.stop();
      if (file == null) {
        throw CopilotException(_t(CopilotStrings.dnNothingRecorded));
      }
      final text = await _service.transcribe(file,
          languageCode: dictationLanguageCode(_language),
          userId: 'doctor-${widget.patientId}');
      try {
        await file.delete();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        final before = _transcript.text.trim();
        _transcript.text = [
          if (before.isNotEmpty) before,
          if (text.isNotEmpty) text
        ].join(' ');
        _status = text.isEmpty ? _t(CopilotStrings.dnNoWords) : null;
      });
    } catch (e) {
      if (mounted) setState(() => _status = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _draftNote() async {
    final text = _transcript.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _busy = true;
      _status = _t(CopilotStrings.dnDrafting);
    });
    try {
      _formulary ??= await (widget.formulary ?? loadFormulary)();
      final names = [
        for (final item in _formulary!)
          if (formularyItemName(item).isNotEmpty) formularyItemName(item)
      ];
      final draft = await _service.draftNote(widget.patient, text, names,
          language: _language);
      if (!mounted) return;
      setState(() {
        _draft = draft;
        for (final k in NoteDraft.soapKeys) {
          _soap[k]!.text = draft.soap[k] ?? '';
        }
        _status = null;
      });
    } catch (e) {
      if (mounted) setState(() => _status = '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _noteText => [
        for (final k in NoteDraft.soapKeys)
          if (_soap[k]!.text.trim().isNotEmpty)
            '${k[0].toUpperCase()}${k.substring(1)}: ${_soap[k]!.text.trim()}'
      ].join('\n');

  void _openPrescription() {
    final draft = _draft;
    if (draft == null) return;
    final items =
        prescriptionItemsFromDraft(draft.medicines, _formulary ?? const []);
    final open = widget.openPrescription ??
        (context, items, diagnosis) async {
          final sent = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => PrescriptionScreen(
                patientId: widget.patientId,
                patientName: widget.patientName,
                patientPhone: widget.patientPhone,
                appointmentId: widget.appointmentId,
                initialMedicines: items,
                initialDiagnosis: diagnosis,
                // Swastu's drafted plan, for the care plan (an AI draft).
                aiPlanNote: _soap['plan']!.text.trim(),
              ),
            ),
          );
          if (context.mounted) {
            await offerCarePlanAfterPrescription(context,
                result: sent,
                patient: widget.patient,
                patientName: widget.patientName,
                appointmentId: widget.appointmentId);
          }
        };
    open(context, items, _soap['assessment']!.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final t = CopilotStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(CopilotStrings.fill(
            t(CopilotStrings.dnTitle), {'name': widget.patientName})),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Wraps on a narrow phone: three languages don't fit one row.
          Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Text(t(CopilotStrings.dnSpeakingIn))),
                ChoiceChip(
                    label: Text(t(CopilotStrings.dnEnglish)),
                    selected: _language == 'en',
                    onSelected: _recording
                        ? null
                        : (_) => setState(() => _language = 'en')),
                ChoiceChip(
                    label: const Text('हिन्दी'),
                    selected: _language == 'hi',
                    onSelected: _recording
                        ? null
                        : (_) => setState(() => _language = 'hi')),
                ChoiceChip(
                    key: const ValueKey('dictate-lang-ta'),
                    label: const Text('தமிழ்'),
                    selected: _language == 'ta',
                    onSelected: _recording
                        ? null
                        : (_) => setState(() => _language = 'ta')),
              ]),
          const SizedBox(height: 12),
          Center(
            child: ClayButton(
              key: const Key('dictate'),
              onPressed: _busy && !_recording ? null : _toggleRecording,
              icon: _recording ? AppIcons.stop : AppIcons.mic,
              label: _recording
                  ? t(CopilotStrings.dnStop)
                  : t(CopilotStrings.dnDictate),
              tone: _recording ? ClayTone.danger : ClayTone.green,
            ),
          ),
          if (_status != null) ...[
            const SizedBox(height: 8),
            Text(_status!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AyurezeTheme.textSecondary)),
          ],
          if (_busy)
            const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 2)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('transcript'),
            controller: _transcript,
            minLines: 3,
            maxLines: 8,
            maxLength: 8000,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: t(CopilotStrings.dnTranscriptLabel),
            ),
          ),
          ClayButton(
            key: const Key('draft'),
            onPressed: _busy || _recording || _transcript.text.trim().isEmpty
                ? null
                : _draftNote,
            icon: AppIcons.autoAwesome,
            label: draft == null
                ? t(CopilotStrings.dnDraft)
                : t(CopilotStrings.dnDraftAgain),
            expand: true,
          ),
          if (draft != null) ..._draftView(draft, t),
        ],
      ),
    );
  }

  List<Widget> _draftView(NoteDraft draft, CopilotTr t) {
    final labels = {
      'subjective': t(CopilotStrings.dnSubjective),
      'objective': t(CopilotStrings.dnObjective),
      'assessment': t(CopilotStrings.dnAssessment),
      'plan': t(CopilotStrings.dnPlan),
    };
    return [
      const SizedBox(height: 16),
      Text(t(CopilotStrings.dnCheckEvery), style: Clay.heading(22)),
      if (draft.note.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(draft.note,
              style:
                  TextStyle(fontSize: 12, color: AyurezeTheme.textSecondary)),
        ),
      for (final k in NoteDraft.soapKeys)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: TextField(
            controller: _soap[k],
            minLines: 1,
            maxLines: 5,
            decoration: InputDecoration(labelText: labels[k]),
          ),
        ),
      const SizedBox(height: 16),
      Text(t(CopilotStrings.dnMedsSaid), style: Clay.heading(19)),
      if (draft.dropped > 0)
        Text(
            CopilotStrings.fill(
                t(draft.dropped == 1
                    ? CopilotStrings.dnDroppedOne
                    : CopilotStrings.dnDroppedMany),
                {'n': draft.dropped}),
            style: TextStyle(fontSize: 12, color: AyurezeTheme.textSecondary)),
      if (draft.medicines.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(t(CopilotStrings.dnNoMeds),
              style: TextStyle(color: AyurezeTheme.textSecondary)),
        ),
      for (final m in draft.medicines) _medicineCard(m, t),
      const SizedBox(height: 12),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(t(CopilotStrings.dnTranscript)),
        children: [
          Align(
              alignment: Alignment.centerLeft,
              child: SelectableText(draft.transcript))
        ],
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(
          child: ClayButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _noteText));
              if (mounted) {
                ScaffoldMessenger.of(context).showPolishedSnackBar(
                    SnackBar(content: Text(t(CopilotStrings.dnCopied))));
              }
            },
            icon: AppIcons.copy,
            label: t(CopilotStrings.dnCopy),
            tone: ClayTone.white,
            expand: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ClayButton(
            key: const Key('open-prescription'),
            onPressed: _openPrescription,
            icon: AppIcons.medication,
            label: t(CopilotStrings.dnOpenRx),
            expand: true,
          ),
        ),
      ]),
      const SizedBox(height: 6),
      Text(t(CopilotStrings.dnRxNote),
          style: TextStyle(fontSize: 12, color: AyurezeTheme.textSecondary)),
      const SizedBox(height: 24),
    ];
  }

  Widget _medicineCard(DraftMedicine m, CopilotTr t) {
    final known = m.inFormulary;
    return Card(
      margin: const EdgeInsets.only(top: 8),
      color: known ? null : AyurezeTheme.sunshineYellow10,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Checkbox(
                value: m.include && known,
                onChanged: known
                    ? (v) => setState(() => m.include = v ?? false)
                    : null,
              ),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(known ? m.formularyName! : m.spoken,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                          known
                              ? CopilotStrings.fill(
                                  t(CopilotStrings.dnYouSaidMatch), {
                                  'spoken': m.spoken,
                                  'percent': (m.confidence * 100).round()
                                })
                              : CopilotStrings.fill(t(CopilotStrings.dnYouSaid),
                                  {'spoken': m.spoken}),
                          style: TextStyle(
                              fontSize: 12, color: AyurezeTheme.textSecondary)),
                    ]),
              ),
            ]),
            if (!known && m.candidates.isNotEmpty)
              DropdownButton<String>(
                isExpanded: true,
                hint: Text(t(CopilotStrings.dnPick)),
                value: null,
                items: [
                  for (final c in m.candidates)
                    DropdownMenuItem(value: c, child: Text(c))
                ],
                onChanged: (v) => setState(() {
                  m.formularyName = v;
                  m.include = v != null;
                }),
              ),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final w in m.warnings)
                Chip(
                  label: Text(w, style: const TextStyle(fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: AyurezeTheme.sunshineYellow10,
                ),
            ]),
            Row(children: [
              Expanded(
                child: TextFormField(
                  initialValue: m.dose,
                  decoration:
                      InputDecoration(labelText: t(CopilotStrings.dnDose)),
                  onChanged: (v) => m.dose = v,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: m.durationDays?.toString() ?? '',
                  keyboardType: TextInputType.number,
                  decoration:
                      InputDecoration(labelText: t(CopilotStrings.dnDays)),
                  onChanged: (v) => m.durationDays = int.tryParse(v.trim()),
                ),
              ),
            ]),
            Row(children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: m.frequency.isEmpty ? null : m.frequency,
                  hint: Text(t(CopilotStrings.dnHowOften)),
                  items: [
                    DropdownMenuItem(
                        value: 'once_daily',
                        child: Text(t(CopilotStrings.dnOnceDaily))),
                    DropdownMenuItem(
                        value: 'twice_daily',
                        child: Text(t(CopilotStrings.dnTwiceDaily))),
                    DropdownMenuItem(
                        value: 'thrice_daily',
                        child: Text(t(CopilotStrings.dnThriceDaily))),
                  ],
                  onChanged: (v) => setState(() => m.frequency = v ?? ''),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: m.food.isEmpty ? null : m.food,
                  hint: Text(t(CopilotStrings.dnFood)),
                  items: [
                    DropdownMenuItem(
                        value: 'before',
                        child: Text(t(CopilotStrings.dnBeforeFood))),
                    DropdownMenuItem(
                        value: 'after',
                        child: Text(t(CopilotStrings.dnAfterFood))),
                    DropdownMenuItem(
                        value: 'with',
                        child: Text(t(CopilotStrings.dnWithFood))),
                  ],
                  onChanged: (v) => setState(() => m.food = v ?? ''),
                ),
              ),
            ]),
            if (m.timing.isNotEmpty)
              Text(
                  CopilotStrings.fill(
                      t(CopilotStrings.dnTimingSaid), {'timing': m.timing}),
                  style: TextStyle(
                      fontSize: 12, color: AyurezeTheme.textSecondary)),
          ],
        ),
      ),
    );
  }
}
