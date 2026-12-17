import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';

/// The patient's 90-day lifestyle programme on the patient page: name, week,
/// the weekly Swastu Score trend and the key measures at the start against
/// the latest. Hidden when the patient has none (or it can't be loaded).
class ProgrammeCard extends StatefulWidget {
  /// The patient for the gate (phone or Doctro user id); null hides the card.
  final String? patient;
  final Future<PatientProgramme?> Function(String patient)? load;

  const ProgrammeCard({super.key, required this.patient, this.load});

  @override
  State<ProgrammeCard> createState() => _ProgrammeCardState();
}

class _ProgrammeCardState extends State<ProgrammeCard> {
  PatientProgramme? _p;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    final patient = widget.patient;
    if (patient == null || patient.isEmpty) return;
    try {
      final p = await (widget.load ?? CopilotService().programme)(patient);
      if (mounted) setState(() => _p = p);
    } catch (_) {
      // No programme card rather than an error: the brief above says enough.
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) return const SizedBox.shrink();
    final first = p.firstScore, last = p.latestScore;
    final t = ScreenStrings.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(AppIcons.flag,
                  color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                    '${p.name} · ${ScreenStrings.programmeProgress(p.status, p.week, p.weeksTotal, t)}',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep)),
              ),
              if (last != null)
                Text('$last',
                    key: const ValueKey('programme-score'),
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep)),
            ]),
            if (last != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    first != null && p.scores.length > 1
                        ? CopilotStrings.fill(t(ScreenStrings.pcScoreSince), {
                            'score': last,
                            'week': p.scores.first.$1,
                            'first': first
                          })
                        : CopilotStrings.fill(
                            t(ScreenStrings.pcScore), {'score': last}),
                    style: TextStyle(
                        fontSize: 13, color: AyurezeTheme.lightTextSecondary)),
              ),
            if (p.scores.isNotEmpty) ...[
              const SizedBox(height: 8),
              _Trend(scores: p.scores, weeks: p.weeksTotal),
            ],
            for (final m in p.measures)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Expanded(child: Text(m.label)),
                  Text('${m.baseline ?? '—'} → ${m.latest ?? '—'} ${m.unit}'
                      .trim()),
                  const SizedBox(width: 6),
                  AppIcon(
                      m.trend == 'better'
                          ? AppIcons.trendingUp
                          : m.trend == 'worse'
                              ? AppIcons.trendingDown
                              : AppIcons.trendingFlat,
                      size: 18,
                      color: m.trend == 'better'
                          ? AyurezeTheme.forestDeep
                          : m.trend == 'worse'
                              ? AyurezeTheme.warning
                              : AyurezeTheme.oslerGray50),
                ]),
              ),
            if (p.reviewsDue.isNotEmpty && p.status == 'active')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    CopilotStrings.fill(t(ScreenStrings.pcReviewDue),
                        {'day': p.reviewsDue.last}),
                    style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AyurezeTheme.warning)),
              ),
            const SizedBox(height: 8),
            Text(t(ScreenStrings.pcNote),
                style: TextStyle(
                    fontSize: 12, color: AyurezeTheme.lightTextSecondary)),
          ],
        ),
      ),
    );
  }
}

class _Trend extends StatelessWidget {
  final List<(int, int)> scores;
  final int weeks;
  const _Trend({required this.scores, required this.weeks});

  @override
  Widget build(BuildContext context) {
    final by = {for (final s in scores) s.$1: s.$2};
    final total = weeks < scores.last.$1 ? scores.last.$1 : weeks;
    return SizedBox(
      height: 40,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var w = 1; w <= total; w++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Container(
                height: by[w] == null ? 6 : 6 + 34 * (by[w]! / 100),
                // Clay bars: a soft green gradient with rounded tops; weeks
                // without a score stay as pale stubs.
                decoration: BoxDecoration(
                    color: by[w] == null
                        ? AppLook.adapt(const Color(0xFFE9EEE6))
                        : null,
                    gradient: by[w] == null
                        ? null
                        : LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppLook.adapt(const Color(0xFF7CC08F)),
                              AppLook.adapt(const Color(0xFF2F7A57))
                            ],
                          ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(6), bottom: Radius.circular(2))),
              ),
            ),
          ),
      ]),
    );
  }
}
