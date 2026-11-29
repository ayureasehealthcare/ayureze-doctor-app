import 'package:flutter/material.dart';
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
        for (final e in (result['errors'] is List ? result['errors'] as List : const []))
          if (_s(e) != null) _s(e)!
      ],
      whatsapp: _s(wa['state']) ?? 'not_started',
      whatsappDetail: _s(wa['detail']),
      receivedAt: _s(app['received_at']),
      viewedAt: _s(app['viewed_at']),
    );
  }

  bool get whatsappCanRetry =>
      state == 'ran' && (whatsapp == 'failed' || whatsapp == 'not_set_up' || whatsapp == 'unknown');

  /// Nothing more will change without the doctor (worth no more polling).
  bool get settled =>
      (state == 'ran' || state == 'failed') && whatsapp != 'unknown' && whatsapp != 'pending';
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
List<RxStatusLine> rxStatusLines(
    {required String prescriptionId, required RxSendResult result, RxDelivery? delivery}) {
  final d = delivery;
  final lines = <RxStatusLine>[
    RxStatusLine('Prescription created in Astra ($prescriptionId)', RxTone.done),
    RxStatusLine('You confirmed it${_when(d?.confirmedAt)}', RxTone.done),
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
        if (d?.remindersCreated ?? false) 'reminders set up',
        if (d?.smartOrder ?? false) 'medicine order ready for the patient',
      ];
      lines.add(RxStatusLine(
          'Astra processed it${_when(d?.ranAt)}${extras.isEmpty ? '' : ': ${extras.join(', ')}'}',
          RxTone.done));
      for (final e in d?.errors ?? const <String>[]) {
        lines.add(RxStatusLine('Astra reported: $e', RxTone.warn));
      }
      break;
    case 'failed':
      lines.add(RxStatusLine(
          "Astra couldn't process it${d?.detail == null ? '' : ': ${d!.detail}'}. Send it again.",
          RxTone.bad));
      break;
    case 'unknown':
      lines.add(const RxStatusLine(
          "No answer from Astra in time. Checking whether it finished; it isn't marked sent.",
          RxTone.wait));
      break;
    default:
      lines.add(const RxStatusLine('Checking with Astra…', RxTone.wait));
  }
  if (state == 'ran') {
    lines.add(d?.pdf == 'not_queued'
        ? const RxStatusLine('PDF was not queued', RxTone.bad)
        : const RxStatusLine(
            'PDF queued for making and e-mail (not proof the patient got it)', RxTone.wait));
    final why = d?.whatsappDetail;
    lines.add(switch (d?.whatsapp ?? 'pending') {
      'delivered' => const RxStatusLine('Delivered on WhatsApp', RxTone.done),
      'read' => const RxStatusLine('Read on WhatsApp', RxTone.done),
      'sent' => const RxStatusLine('Sent to WhatsApp, delivery not confirmed', RxTone.warn),
      'failed' => RxStatusLine('WhatsApp message failed${why == null ? '' : ': $why'}', RxTone.bad),
      'off' => const RxStatusLine('Patient has WhatsApp messages turned off', RxTone.warn),
      'not_set_up' => const RxStatusLine("WhatsApp isn't set up on the server", RxTone.warn),
      'no_number' => const RxStatusLine('No phone number to WhatsApp', RxTone.warn),
      _ => const RxStatusLine('Checking WhatsApp…', RxTone.wait),
    });
    lines.add(d?.viewedAt != null
        ? RxStatusLine('Patient opened it in the app${_when(d!.viewedAt)}', RxTone.done)
        : d?.receivedAt != null
            ? RxStatusLine("Patient's app received it${_when(d!.receivedAt)}", RxTone.done)
            : const RxStatusLine("Not yet seen in the patient's app", RxTone.none));
  }
  return lines;
}

/// The one-line summary after sending: honest about what is known.
String rxSendSummary(RxSendResult result, RxDelivery? d) {
  if (result == RxSendResult.unknown) {
    return "We couldn't confirm the prescription was sent. Check its status before sending again.";
  }
  if (result == RxSendResult.checking || d == null || d.state != 'ran') {
    return 'Prescription confirmed. Checking whether Astra finished sending it.';
  }
  final wa = switch (d.whatsapp) {
    'delivered' || 'read' => 'delivered on WhatsApp',
    'sent' => 'sent to WhatsApp, delivery not confirmed',
    'failed' => 'WhatsApp failed (retry in status)',
    _ => 'WhatsApp not sent',
  };
  return 'Prescription sent to Astra. PDF queued; $wa.';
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
  State<PrescriptionDeliverySheet> createState() => _PrescriptionDeliverySheetState();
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
      setState(() => _delivery = RxDelivery.fromJson(answer['delivery']) ?? _delivery);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e is AstraApiException && e.statusCode == 404
          ? 'No record of this send yet. Checking again shortly.'
          : "Couldn't check just now. Try again.");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() => _run(widget.load);

  @override
  Widget build(BuildContext context) {
    final lines = rxStatusLines(
        prescriptionId: widget.prescriptionId, result: widget.result, delivery: _delivery);
    IconData icon(RxTone t) => switch (t) {
          RxTone.done => Icons.check_circle_rounded,
          RxTone.wait => Icons.hourglass_top_rounded,
          RxTone.warn => Icons.info_rounded,
          RxTone.bad => Icons.error_rounded,
          RxTone.none => Icons.radio_button_unchecked_rounded,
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
            Text('Prescription status', style: Clay.heading(20)),
            const SizedBox(height: 12),
            for (final l in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon(l.tone), size: 20, color: color(l.tone)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(l.text, style: Clay.text(14))),
                  ],
                ),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_error!, style: Clay.text(13, color: AyurezeTheme.danger)),
              ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                ClayButton(
                  key: const Key('rx-status-refresh'),
                  label: 'Check again',
                  tone: ClayTone.white,
                  small: true,
                  icon: Icons.refresh_rounded,
                  loading: _busy,
                  onPressed: _busy ? null : _refresh,
                ),
                if (_delivery?.whatsappCanRetry ?? false)
                  ClayButton(
                    key: const Key('rx-status-retry-whatsapp'),
                    label: 'Retry WhatsApp',
                    small: true,
                    icon: Icons.send_rounded,
                    onPressed: _busy ? null : () => _run(widget.retryWhatsApp),
                  ),
                ClayButton(
                  key: const Key('rx-status-done'),
                  label: 'Done',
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
