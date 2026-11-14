import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// "Since last visit": a 30-second read from Swastu at the top of the
/// patient page. Plain facts (readings with trends, doses, alerts, Prakriti,
/// intake, shared photos), never a diagnosis.
class PreVisitBriefCard extends StatefulWidget {
  /// The patient for the gate (phone or Doctro user id); null hides the card.
  final String? patient;
  final Future<CopilotBrief> Function(String patient, {bool refresh})? load;

  const PreVisitBriefCard({super.key, required this.patient, this.load});

  @override
  State<PreVisitBriefCard> createState() => _PreVisitBriefCardState();
}

class _PreVisitBriefCardState extends State<PreVisitBriefCard> {
  CopilotBrief? _brief;
  String? _error;
  bool _loading = false;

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
      if (mounted) setState(() => _brief = brief);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _sinceLabel(String? since) {
    final at = since == null ? null : DateTime.tryParse(since);
    return at == null ? 'Since last visit' : 'Since last visit (${DateFormat('d MMM').format(at)})';
  }

  bool _alert(String b) => b.startsWith('Swastu alert');

  bool _flag(String b) => b.contains('out of range') || b.contains('missed');

  @override
  Widget build(BuildContext context) {
    if (widget.patient == null || widget.patient!.isEmpty) return const SizedBox.shrink();
    final brief = _brief;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.bolt_outlined, color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(_sinceLabel(brief?.since),
                    style: TextStyle(fontWeight: FontWeight.w700, color: AyurezeTheme.forestDeep)),
              ),
              IconButton(
                tooltip: 'Refresh',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.refresh, size: 20),
                onPressed: _loading ? null : () => _fetch(refresh: true),
              ),
            ]),
            if (_loading && brief == null)
              const LinearProgressIndicator(minHeight: 2)
            else if (_error != null && brief == null)
              Row(children: [
                Expanded(child: Text(_error!, style: TextStyle(color: AyurezeTheme.textSecondary))),
                TextButton(onPressed: () => _fetch(), child: const Text('Retry')),
              ])
            else if (brief != null) ...[
              for (final b in brief.bullets)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6, right: 8),
                      child: Icon(Icons.circle,
                          size: 7,
                          color: _alert(b)
                              ? AyurezeTheme.danger
                              : _flag(b)
                                  ? AyurezeTheme.warning
                                  : AyurezeTheme.forestDeep),
                    ),
                    Expanded(
                      child: Text(b,
                          style: TextStyle(fontSize: 14, fontWeight: _alert(b) ? FontWeight.w700 : FontWeight.w400)),
                    ),
                  ]),
                ),
              const SizedBox(height: 8),
              Text(
                  brief.source == 'model'
                      ? "Summarised by Swastu from the patient's app. Self-reported; no diagnosis. Confirm in consultation."
                      : "From the patient's Swastu records. Self-reported; confirm in consultation.",
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ],
        ),
      ),
    );
  }
}
