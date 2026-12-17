import 'package:doctro/constant/copilot_strings.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/copilot_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';

/// "Patients who may need you" on the doctor's home: their recent patients
/// with Swastu signals in the last 14 days (alerts, out-of-range readings,
/// missed doses, no check-in for a week, a report shared, a medicine check
/// flagged and not yet reviewed), most urgent first.
class FollowupQueueCard extends StatefulWidget {
  final Future<List<FollowupPatient>> Function()? load;
  final void Function(FollowupPatient patient) onOpen;
  final void Function(FollowupPatient patient) onContact;

  const FollowupQueueCard(
      {super.key, this.load, required this.onOpen, required this.onContact});

  @override
  State<FollowupQueueCard> createState() => _FollowupQueueCardState();
}

class _FollowupQueueCardState extends State<FollowupQueueCard> {
  List<FollowupPatient>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() => _error = null);
    try {
      final rows = await (widget.load ?? CopilotService().followups)();
      if (mounted) setState(() => _rows = rows);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    final t = CopilotStrings.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 4, bottom: 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(AppIcons.notificationsActive,
                  color: AyurezeTheme.forestDeep, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(t(CopilotStrings.queueTitle),
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AyurezeTheme.forestDeep)),
              ),
              if (rows != null && rows.isNotEmpty)
                Text('${rows.length}',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AyurezeTheme.forestDeep)),
            ]),
            const SizedBox(height: 6),
            if (_error != null && rows == null)
              Row(children: [
                Expanded(
                    child: Text(_error!,
                        style: TextStyle(color: AyurezeTheme.textSecondary))),
                TextButton(
                    onPressed: _fetch, child: Text(t(CopilotStrings.retry))),
              ])
            else if (rows == null)
              const LinearProgressIndicator(minHeight: 2)
            else if (rows.isEmpty)
              Text(t(CopilotStrings.queueEmpty),
                  style: TextStyle(color: AyurezeTheme.textSecondary))
            else
              for (final p in rows.take(10)) _row(p),
          ],
        ),
      ),
    );
  }

  Widget _row(FollowupPatient p) {
    final t = CopilotStrings.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color:
            p.urgent ? AyurezeTheme.remoteRed10 : AyurezeTheme.healingGreen10,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(p.name,
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < p.reasons.length; i++)
              Chip(
                label: Text(p.reasons[i], style: const TextStyle(fontSize: 12)),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor:
                    i < p.reasonKinds.length && p.reasonKinds[i] == 'emergency'
                        ? AyurezeTheme.remoteRed50.withValues(alpha: 0.15)
                        : i < p.reasonKinds.length &&
                                p.reasonKinds[i] == 'medicine_check'
                            ? AyurezeTheme.sunshineYellow10
                            : Colors.white,
              ),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (p.phone.isNotEmpty)
              TextButton.icon(
                onPressed: () => widget.onContact(p),
                icon: const AppIcon(AppIcons.call, size: 18),
                label: Text(t(CopilotStrings.queueContact)),
              ),
            if (p.appointmentId != null)
              TextButton.icon(
                onPressed: () => widget.onOpen(p),
                icon: const AppIcon(AppIcons.openInNew, size: 18),
                label: Text(t(CopilotStrings.open)),
              ),
          ]),
        ],
      ),
    );
  }
}
