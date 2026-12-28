import 'package:doctro/constant/app_icons.dart';
import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/constant/desk_strings.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:flutter/material.dart';

import '../../services/routing_profile_service.dart';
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
    final t = DeskStrings.of(context);
    setState(() => _saving = true);
    try {
      final saved = await _service.save(
          [for (final c in p.focusChoices) if (_focus.contains(c.key)) c.key],
          [for (final c in p.languageChoices) if (_languages.contains(c.key)) c.key]);
      if (!mounted) return;
      setState(() => _profile = saved);
      OslerToast.success(context, t(DeskStrings.flSaved));
    } on RoutingProfileException catch (e) {
      if (mounted) OslerToast.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _label(RoutingChoice c) => c.ta.isEmpty ? c.en : '${c.en} · ${c.ta}';

  Widget _choice(String key, String label, bool on, ValueChanged<bool> onChanged) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: OslerCheckbox(key: ValueKey(key), label: label, value: on, onChanged: onChanged),
      );

  @override
  Widget build(BuildContext context) {
    final t = DeskStrings.of(context);
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: Text(t(DeskStrings.flTitle))),
      body: p == null
          ? Center(
              child: _error == null
                  ? CircularProgressIndicator(color: Clay.deep)
                  : Padding(
                      padding: const EdgeInsets.all(20),
                      child: ClayEmptyState(
                          key: const ValueKey('routing-load-failed'),
                          icon: 'doctor',
                          message: _error!,
                          actionLabel: t(DeskStrings.retry),
                          onAction: _load)))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 32), children: [
              GlassCard(
                child: Text(t(DeskStrings.flIntro), style: Clay.text(14.5, color: Clay.muted, height: 1.45)),
              ),
              const SizedBox(height: 12),
              ClaySectionTitle(CopilotStrings.fill(t(DeskStrings.flFocus), {'max': p.maxFocus})),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Column(children: [
                  for (final c in p.focusChoices)
                    _choice(
                        'focus-${c.key}',
                        _label(c),
                        _focus.contains(c.key),
                        (on) => setState(() {
                              if (!on) {
                                _focus.remove(c.key);
                              } else if (_focus.length < p.maxFocus) {
                                _focus.add(c.key);
                              }
                            })),
                ]),
              ),
              const SizedBox(height: 12),
              ClaySectionTitle(t(DeskStrings.flConsultIn)),
              GlassCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Column(children: [
                  for (final c in p.languageChoices)
                    _choice('lang-${c.key}', _label(c), _languages.contains(c.key),
                        (on) => setState(() => on ? _languages.add(c.key) : _languages.remove(c.key))),
                ]),
              ),
              const SizedBox(height: 24),
              ClayButton(
                  key: const ValueKey('routing-save'),
                  label: t(DeskStrings.flSave),
                  icon: AppIcons.check,
                  expand: true,
                  loading: _saving,
                  onPressed: _save),
            ]),
    );
  }
}
