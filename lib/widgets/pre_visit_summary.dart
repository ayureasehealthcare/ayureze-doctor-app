import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';

/// The visit details and the patient's health intake as plain notes for
/// Swastu's doctor summary. Leaves out the name, phone and address: the
/// summary doesn't need them.
String previsitNotes({
  int? age,
  String? visitFor,
  String? illness,
  String? drugEffect,
  String? note,
  Map<String, dynamic>? intake,
}) {
  final lines = <String>[];
  void add(String label, Object? value) {
    final text = '${value ?? ''}'.trim();
    if (text.isNotEmpty &&
        text != 'null' &&
        text.toLowerCase() != 'not specified') {
      lines.add('$label: $text');
    }
  }

  add('Age', age);
  add('Visit for', visitFor);
  add('Illness information', illness);
  add('Medicine reactions', drugEffect);
  add('Patient note', note);
  final data = intake?['structured_data'] ?? intake?['data'] ?? intake;
  if (data is Map) {
    data.forEach((k, v) {
      if (v is String || v is num || v is bool) {
        add('Intake ${'$k'.replaceAll('_', ' ')}', v);
      } else if (v is List && v.isNotEmpty) {
        add('Intake ${'$k'.replaceAll('_', ' ')}', v.join(', '));
      }
    });
  }
  return lines.join('\n');
}

/// Swastu's summary as label/value lines, whatever shape Astra answers in.
List<MapEntry<String, String>> summaryLines(Object? response) {
  Object? body = response;
  if (body is Map && body['summary'] != null) body = body['summary'];
  if (body is Map && body['data'] is Map) body = body['data'];
  if (body is String) return [MapEntry('Summary', body.trim())];
  final out = <MapEntry<String, String>>[];
  if (body is Map) {
    body.forEach((k, v) {
      if (k == 'success' || k == 'status' || v == null) return;
      final value = v is List ? v.join(', ') : '$v';
      if (value.trim().isNotEmpty) {
        final label = '$k'.replaceAll('_', ' ');
        out.add(MapEntry(
            label[0].toUpperCase() + label.substring(1), value.trim()));
      }
    });
  }
  return out;
}

/// "Swastu pre-visit summary": one tap asks Swastu to summarise what the
/// patient shared before the visit. A summary for the doctor, not advice.
class PreVisitSummaryCard extends StatefulWidget {
  final String notes;
  final Future<Map<String, dynamic>> Function(String notes)? summarise;

  const PreVisitSummaryCard({super.key, required this.notes, this.summarise});

  @override
  State<PreVisitSummaryCard> createState() => _PreVisitSummaryCardState();
}

class _PreVisitSummaryCardState extends State<PreVisitSummaryCard> {
  bool _loading = false;
  String? _error;
  List<MapEntry<String, String>>? _lines;

  Future<void> _run() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final call = widget.summarise ??
          (n) => AstraApiService()
              .generateDoctorSummary({'notes': n, 'patient_notes': n});
      final lines = summaryLines(await call(widget.notes));
      setState(() => _lines = lines.isEmpty
          ? [const MapEntry('Summary', 'Nothing to summarise yet.')]
          : lines);
    } catch (_) {
      setState(() => _error =
          "Swastu couldn't prepare the summary. Try again in a minute.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final empty = widget.notes.trim().isEmpty;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Icons.auto_awesome_rounded,
                  color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Swastu pre-visit summary',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep)),
              ),
            ]),
            const SizedBox(height: 6),
            Text(
              empty
                  ? 'The patient hasn\'t shared any details for this visit yet.'
                  : 'From what the patient shared before the visit. AI-written: check it with the patient.',
              style: const TextStyle(
                  fontSize: 12, color: AyurezeTheme.lightTextSecondary),
            ),
            if (_lines != null) ...[
              const SizedBox(height: 10),
              for (final l in _lines!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${l.key}: ',
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    TextSpan(text: l.value),
                  ])),
                ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: TextStyle(color: AyurezeTheme.remoteRed100)),
              ),
            if (!empty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _loading ? null : _run,
                  child: Text(_loading
                      ? 'Preparing…'
                      : (_lines == null ? 'Prepare summary' : 'Refresh')),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
