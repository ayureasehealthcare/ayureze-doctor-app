import 'package:flutter/material.dart';
import 'package:doctro/theme/motion.dart';

import '../../services/routing_profile_service.dart';
import '../../widgets/osler_button.dart';
import '../../widgets/osler_checkbox.dart';

/// Phase C2: the doctor picks their focus areas (one fixed list) and the
/// languages they consult in. Swastu uses them to suggest doctors to a
/// patient after the patient's intake; the patient always chooses.
class FocusLanguagesScreen extends StatefulWidget {
  final RoutingProfileService? service;
  const FocusLanguagesScreen({super.key, this.service});

  @override
  State<FocusLanguagesScreen> createState() => _FocusLanguagesScreenState();
}

class _FocusLanguagesScreenState extends State<FocusLanguagesScreen> {
  late final RoutingProfileService _service = widget.service ?? RoutingProfileService();
  RoutingProfile? _profile;
  final Set<String> _focus = {};
  final Set<String> _languages = {};
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final p = await _service.load();
      if (!mounted) return;
      setState(() {
        _profile = p;
        _focus
          ..clear()
          ..addAll(p.focusAreas);
        _languages
          ..clear()
          ..addAll(p.languages);
        _error = null;
      });
    } on RoutingProfileException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _save() async {
    final p = _profile;
    if (p == null) return;
    setState(() => _saving = true);
    try {
      final saved = await _service.save(
          [for (final c in p.focusChoices) if (_focus.contains(c.key)) c.key],
          [for (final c in p.languageChoices) if (_languages.contains(c.key)) c.key]);
      if (!mounted) return;
      setState(() => _profile = saved);
      ScaffoldMessenger.of(context).showPolishedSnackBar(const SnackBar(content: Text('Saved.')));
    } on RoutingProfileException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showPolishedSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _label(RoutingChoice c) => c.ta.isEmpty ? c.en : '${c.en} · ${c.ta}';

  @override
  Widget build(BuildContext context) {
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Focus areas and languages')),
      body: p == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator()
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OslerButton(text: 'Try again', onPressed: _load),
                      ])))
          : ListView(padding: const EdgeInsets.all(16), children: [
              const Text(
                  'Swastu suggests two or three doctors to a patient after their intake: by the focus areas '
                  'you pick here, then the languages you consult in, then the earliest free time. '
                  'The patient always chooses.'),
              const SizedBox(height: 16),
              Text('Focus areas (up to ${p.maxFocus})', style: Theme.of(context).textTheme.titleMedium),
              for (final c in p.focusChoices)
                OslerCheckbox(
                    key: ValueKey('focus-${c.key}'),
                    label: _label(c),
                    value: _focus.contains(c.key),
                    onChanged: (on) => setState(() {
                          if (!on) {
                            _focus.remove(c.key);
                          } else if (_focus.length < p.maxFocus) {
                            _focus.add(c.key);
                          }
                        })),
              const SizedBox(height: 16),
              Text('I consult in', style: Theme.of(context).textTheme.titleMedium),
              for (final c in p.languageChoices)
                OslerCheckbox(
                    key: ValueKey('lang-${c.key}'),
                    label: _label(c),
                    value: _languages.contains(c.key),
                    onChanged: (on) => setState(() => on ? _languages.add(c.key) : _languages.remove(c.key))),
              const SizedBox(height: 24),
              OslerButton(key: const ValueKey('routing-save'), text: 'Save', isLoading: _saving, onPressed: _save),
            ]),
    );
  }
}
