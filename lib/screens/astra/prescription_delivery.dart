import 'package:flutter/material.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/constant/rx_strings.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';

/// What the gate knows about one confirmed prescription
/// (`GET api/v1/doctor/prescriptions/{id}` → `delivery`).
class RxDelivery {
  /// running | ran | failed | unknown
  final String state;
  final String? confirmedAt;
  final String? ranAt;

  /// queued | not_queued | null (not run yet)
  final String? pdf;
  final String? detail;
  final bool remindersCreated;
  final bool smartOrder;
  final List<String> errors;

  /// sent | delivered | read | failed | off | not_set_up | no_number |
  /// unknown | pending | not_started
  final String whatsapp;
  final String? whatsappDetail;
  final String? receivedAt;
  final String? viewedAt;

  const RxDelivery({
    required this.state,
    this.confirmedAt,
    this.ranAt,
    this.pdf,
    this.detail,
    this.remindersCreated = false,
    this.smartOrder = false,
    this.errors = const [],
    this.whatsapp = 'not_started',
    this.whatsappDetail,
    this.receivedAt,
    this.viewedAt,
  });

  static String? _s(Object? v) {
    final t = v?.toString().trim() ?? '';
    return t.isEmpty ? null : t;
  }

  static RxDelivery? fromJson(Object? j) {
    if (j is! Map) return null;
    final state = _s(j['state']);
    if (state == null) return null;
    final result = j['result'] is Map ? j['result'] as Map : const {};
    final wa = j['whatsapp'] is Map ? j['whatsapp'] as Map : const {};
    final app = j['patient_app'] is Map ? j['patient_app'] as Map : const {};
    return RxDelivery(
      state: state,
      confirmedAt: _s(j['confirmed_at']),
      ranAt: _s(j['ran_at']),
      pdf: _s(j['pdf']),
      detail: _s(j['detail']),
      remindersCreated: result['reminders_created'] == true,
      smartOrder: result['smart_order'] == true,
      errors: [
        for (final e
            in (result['errors'] is List ? result['errors'] as List : const []))
          if (_s(e) != null) _s(e)!
      ],
      whatsapp: _s(wa['state']) ?? 'not_started',
      whatsappDetail: _s(wa['detail']),
      receivedAt: _s(app['received_at']),
      viewedAt: _s(app['viewed_at']),
    );
  }

  bool get whatsappCanRetry =>
      state == 'ran' &&
      (whatsapp == 'failed' ||
          whatsapp == 'not_set_up' ||
          whatsapp == 'unknown');

  /// Nothing more will change without the doctor (worth no more polling).
  bool get settled =>
      (state == 'ran' || state == 'failed') &&
      whatsapp != 'unknown' &&
      whatsapp != 'pending';
}

enum RxTone { done, wait, warn, bad, none }

class RxStatusLine {
  final String text;
  final RxTone tone;
  const RxStatusLine(this.text, this.tone);

  @override
  String toString() => '${tone.name}: $text';
}

String _when(String? iso) {
  final t = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (t == null) return '';
  String two(int n) => n.toString().padLeft(2, '0');
  return ' (${t.day}/${t.month} ${two(t.hour)}:${two(t.minute)})';
}

/// Each step as it really is. "PDF queued" is never "delivered"; WhatsApp
/// "sent" means WhatsApp took it; a timeout is "checking", never "sent".
/// In the language of [t]; Astra's own error texts are shown as sent.
List<RxStatusLine> rxStatusLines(
    {required String prescriptionId,
    required RxSendResult result,
    RxDelivery? delivery,
    RxTr t = RxStrings.fallback}) {
  final d = delivery;
  String f(String key, [Map<String, Object?> values = const {}]) =>
      RxStrings.fill(t(key), values);
  final lines = <RxStatusLine>[
    RxStatusLine(f(RxStrings.stCreated, {'id': prescriptionId}), RxTone.done),
    RxStatusLine(
        f(RxStrings.stConfirmed, {'when': _when(d?.confirmedAt)}), RxTone.done),
  ];
  final state = d?.state ??
      (result == RxSendResult.sent
          ? 'ran'
          : result == RxSendResult.unknown
              ? 'unknown'
              : 'running');
  switch (state) {
    case 'ran':
      final extras = [
        if (d?.remindersCreated ?? false) t(RxStrings.stReminders),
        if (d?.smartOrder ?? false) t(RxStrings.stOrder),
      ];
      final when = _when(d?.ranAt);
      lines.add(RxStatusLine(
          extras.isEmpty
              ? f(RxStrings.stProcessed, {'when': when})
              : f(RxStrings.stProcessedWith,
                  {'when': when, 'list': extras.join(', ')}),
          RxTone.done));
      for (final e in d?.errors ?? const <String>[]) {
        lines.add(
            RxStatusLine(f(RxStrings.stReported, {'error': e}), RxTone.warn));
      }
      break;
    case 'failed':
      lines.add(RxStatusLine(
          d?.detail == null
              ? t(RxStrings.stFailed)
              : f(RxStrings.stFailedDetail, {'detail': d!.detail}),
          RxTone.bad));
      break;
    case 'unknown':
      lines.add(RxStatusLine(t(RxStrings.stUnknown), RxTone.wait));
      break;
    default:
      lines.add(RxStatusLine(t(RxStrings.stChecking), RxTone.wait));
  }
  if (state == 'ran') {
    lines.add(d?.pdf == 'not_queued'
        ? RxStatusLine(t(RxStrings.stPdfNotQueued), RxTone.bad)
        : RxStatusLine(t(RxStrings.stPdfQueued), RxTone.wait));
    final why = d?.whatsappDetail;
    lines.add(switch (d?.whatsapp ?? 'pending') {
      'delivered' => RxStatusLine(t(RxStrings.stWaDelivered), RxTone.done),
      'read' => RxStatusLine(t(RxStrings.stWaRead), RxTone.done),
      'sent' => RxStatusLine(t(RxStrings.stWaSent), RxTone.warn),
      'failed' => RxStatusLine(
          why == null
              ? t(RxStrings.stWaFailed)
              : f(RxStrings.stWaFailedDetail, {'detail': why}),
          RxTone.bad),
      'off' => RxStatusLine(t(RxStrings.stWaOff), RxTone.warn),
      'not_set_up' => RxStatusLine(t(RxStrings.stWaNotSetUp), RxTone.warn),
      'no_number' => RxStatusLine(t(RxStrings.stWaNoNumber), RxTone.warn),
      _ => RxStatusLine(t(RxStrings.stWaChecking), RxTone.wait),
    });
    lines.add(d?.viewedAt != null
        ? RxStatusLine(
            f(RxStrings.stAppOpened, {'when': _when(d!.viewedAt)}), RxTone.done)
        : d?.receivedAt != null
            ? RxStatusLine(
                f(RxStrings.stAppReceived, {'when': _when(d!.receivedAt)}),
                RxTone.done)
            : RxStatusLine(t(RxStrings.stAppNotSeen), RxTone.none));
  }
  return lines;
}

/// The one-line summary after sending: honest about what is known.
String rxSendSummary(RxSendResult result, RxDelivery? d,
    {RxTr t = RxStrings.fallback}) {
  if (result == RxSendResult.unknown) {
    return t(RxStrings.sumUnknown);
  }
  if (result == RxSendResult.checking || d == null || d.state != 'ran') {
    return t(RxStrings.sumChecking);
  }
  final wa = switch (d.whatsapp) {
    'delivered' || 'read' => t(RxStrings.sumWaDelivered),
    'sent' => t(RxStrings.sumWaSent),
    'failed' => t(RxStrings.sumWaFailed),
    _ => t(RxStrings.sumWaNone),
  };
  return RxStrings.fill(t(RxStrings.sumSent), {'whatsapp': wa});
}

/// Shows each step of a confirmed prescription, refreshes it, and offers a
/// WhatsApp retry when it failed. [load] and [retryWhatsApp] answer the
/// gate's `delivery` map.
class PrescriptionDeliverySheet extends StatefulWidget {
  final String prescriptionId;
  final RxSendResult result;
  final Map<String, dynamic>? initial;
  final Future<Map<String, dynamic>> Function(String id) load;
  final Future<Map<String, dynamic>> Function(String id) retryWhatsApp;

  const PrescriptionDeliverySheet({
    super.key,
    required this.prescriptionId,
    required this.result,
    required this.load,
    required this.retryWhatsApp,
    this.initial,
  });

  @override
  State<PrescriptionDeliverySheet> createState() =>
      _PrescriptionDeliverySheetState();
}

class _PrescriptionDeliverySheetState extends State<PrescriptionDeliverySheet> {
  RxDelivery? _delivery;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _delivery = RxDelivery.fromJson(widget.initial);
    if (_delivery == null || !_delivery!.settled) _refresh();
  }

  Future<void> _run(Future<Map<String, dynamic>> Function(String) call) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final answer = await call(widget.prescriptionId);
      if (!mounted) return;
      setState(() =>
          _delivery = RxDelivery.fromJson(answer['delivery']) ?? _delivery);
    } catch (e) {
      if (!mounted) return;
      final t = RxStrings.of(context);
      setState(() => _error = e is AstraApiException && e.statusCode == 404
          ? t(RxStrings.sheetNoRecord)
          : t(RxStrings.sheetCheckFailed));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() => _run(widget.load);

  @override
  Widget build(BuildContext context) {
    final t = RxStrings.of(context);
    final lines = rxStatusLines(
        prescriptionId: widget.prescriptionId,
        result: widget.result,
        delivery: _delivery,
        t: t);
    IconData icon(RxTone t) => switch (t) {
          RxTone.done => AppIcons.checkCircle,
          RxTone.wait => AppIcons.hourglassTop,
          RxTone.warn => AppIcons.info,
          RxTone.bad => AppIcons.error,
          RxTone.none => AppIcons.radioButtonUnchecked,
        };
    Color color(RxTone t) => switch (t) {
          RxTone.done => AyurezeTheme.forestDeep,
          RxTone.wait => AyurezeTheme.textSecondary,
          RxTone.warn => AyurezeTheme.warning,
          RxTone.bad => AyurezeTheme.danger,
          RxTone.none => AyurezeTheme.textSecondary,
        };
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A rare success (flag on): the check draws in once Astra has
            // run the confirmed prescription; never for checking or failed.
            if (MotionPolish.flagOn && widget.result == RxSendResult.sent) ...[
              SuccessMoment(
                key: const Key('rx-sent-success'),
                child: SuccessCheck(size: 40, color: AyurezeTheme.forestDeep),
              ),
              const SizedBox(height: 10),
            ],
            Text(t(RxStrings.sheetTitle), style: Clay.heading(20)),
            const SizedBox(height: 12),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(icon(l.tone), size: 20, color: color(l.tone)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l.text, style: Clay.text(14))),
                  ],
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!,
                    style: Clay.text(13, color: AyurezeTheme.danger)),
              ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ClayButton(
                  key: const Key('rx-status-refresh'),
                  label: t(RxStrings.sheetCheckAgain),
                  tone: ClayTone.white,
                  small: true,
                  icon: AppIcons.refresh,
                  loading: _busy,
                  onPressed: _busy ? null : _refresh,
                ),
                if (_delivery?.whatsappCanRetry ?? false)
                  ClayButton(
                    key: const Key('rx-status-retry-whatsapp'),
                    label: t(RxStrings.sheetRetryWa),
                    small: true,
                    icon: AppIcons.send,
                    onPressed: _busy ? null : () => _run(widget.retryWhatsApp),
                  ),
                ClayButton(
                  key: const Key('rx-status-done'),
                  label: t(RxStrings.sheetDone),
                  small: true,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
