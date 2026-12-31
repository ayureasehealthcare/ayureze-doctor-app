import 'package:doctro/constant/history_strings.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/services/patient_history_service.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:url_launcher/url_launcher.dart';

/// The patient's history for the doctor, read only: past prescriptions
/// (each labelled; only confirmed ones read as final), documents (opened in
/// the app) and the Astra intake forms the patient filled (their own
/// words). The gate answers only for patients the doctor had a visit with;
/// otherwise each tab says so plainly.
class PatientHistoryScreen extends StatelessWidget {
  /// The id Astra files this patient's records under (Firebase uid, else
  /// the AyurEze user id).
  final String patientId;
  final String patientName;
  final PatientHistoryService? service;

  const PatientHistoryScreen(
      {super.key,
      required this.patientId,
      required this.patientName,
      this.service});

  @override
  Widget build(BuildContext context) {
    String t(String k, [Map<String, String> a = const {}]) =>
        HistoryStrings.t(context, k, a);
    final s = service ?? PatientHistoryService();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t('hist_title', {'name': patientName}),
              style: Clay.heading(20)),
          bottom: TabBar(
            // Large text or long words: the tabs scroll instead of cutting
            // their labels ("Prescriptio", "Docum" at 1.3x / 2x).
            isScrollable: !_tabsFit(context, [
              t('hist_tab_rx'),
              t('hist_tab_docs'),
              t('hist_tab_intake'),
            ]),
            tabAlignment: _tabsFit(context, [
              t('hist_tab_rx'),
              t('hist_tab_docs'),
              t('hist_tab_intake'),
            ])
                ? null
                : TabAlignment.start,
            labelStyle: Clay.text(13, weight: FontWeight.w700),
            unselectedLabelStyle: Clay.text(13, weight: FontWeight.w600),
            tabs: [
              Tab(key: const ValueKey('hist-tab-rx'), text: t('hist_tab_rx')),
              Tab(
                  key: const ValueKey('hist-tab-docs'),
                  text: t('hist_tab_docs')),
              Tab(
                  key: const ValueKey('hist-tab-intake'),
                  text: t('hist_tab_intake')),
            ],
          ),
        ),
        body: TabBarView(children: [
          _HistoryList<HistoryPrescription>(
            load: () => s.prescriptions(patientId),
            empty: 'hist_rx_none',
            item: (c, rx) => _RxCard(rx: rx, service: s),
          ),
          _HistoryList<HistoryDocument>(
            load: () => s.documents(patientId),
            empty: 'hist_docs_none',
            item: (c, d) => _DocCard(doc: d, service: s, patientId: patientId),
          ),
          _HistoryList<HistoryIntake>(
            load: () => s.intakes(patientId),
            empty: 'hist_intake_none',
            item: (c, i) => _IntakeCard(intake: i),
          ),
        ]),
      ),
    );
  }
}

/// Whether each tab label fits a third of the screen at the phone's text
/// size (with the tab's own padding).
bool _tabsFit(BuildContext context, List<String> labels) {
  final scaler = MediaQuery.textScalerOf(context);
  final share = MediaQuery.sizeOf(context).width / labels.length - 24;
  for (final l in labels) {
    final p = TextPainter(
        text: TextSpan(text: l, style: Clay.text(13, weight: FontWeight.w700)),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1)
      ..layout();
    final w = p.width;
    p.dispose();
    if (w > share) return false;
  }
  return true;
}

String historyDate(String? iso) {
  final d = DateTime.tryParse(iso ?? '');
  return d == null ? (iso ?? '') : DateFormat('d MMM yyyy').format(d.toLocal());
}

/// The plain sentence for a problem loading the history.
String historyProblemKey(HistoryProblem p) => switch (p) {
      HistoryProblem.noAccess => 'hist_no_access',
      HistoryProblem.notFound => 'hist_not_found',
      _ => 'hist_failed',
    };

/// Loads a list once; shows loading, a plain problem with Retry, empty, or
/// the items under a read-only note.
class _HistoryList<T> extends StatefulWidget {
  final Future<List<T>> Function() load;
  final String empty;
  final Widget Function(BuildContext, T) item;
  const _HistoryList(
      {super.key, required this.load, required this.empty, required this.item});

  @override
  State<_HistoryList<T>> createState() => _HistoryListState<T>();
}

class _HistoryListState<T> extends State<_HistoryList<T>>
    with AutomaticKeepAliveClientMixin {
  late Future<List<T>> _future = widget.load();

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    String t(String k) => HistoryStrings.t(context, k);
    return FutureBuilder<List<T>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          final e = snap.error;
          final p = e is HistoryException ? e.problem : HistoryProblem.failed;
          final retry =
              p == HistoryProblem.network || p == HistoryProblem.failed;
          return _Message(
            key: ValueKey('hist-problem-${p.name}'),
            text: e is HistoryException &&
                    p == HistoryProblem.failed &&
                    e.detail != null
                ? e.detail!
                : t(historyProblemKey(p)),
            onRetry: retry
                ? () => setState(() {
                      _future = widget.load();
                    })
                : null,
          );
        }
        final items = snap.data ?? const [];
        if (items.isEmpty) {
          return _Message(
              key: const ValueKey('hist-empty'), text: t(widget.empty));
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(t('hist_read_only'), style: Clay.text(13, color: Clay.muted)),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: widget.item(context, i),
              ),
          ],
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;
  const _Message({super.key, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(text,
                textAlign: TextAlign.center,
                style: Clay.text(15, color: Clay.muted)),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              ClayButton(
                key: const ValueKey('hist-retry'),
                label: HistoryStrings.t(context, 'hist_retry'),
                small: true,
                tone: ClayTone.white,
                onPressed: onRetry,
              ),
            ],
          ]),
        ),
      );
}

/// The label every prescription carries; only "Confirmed" reads as final.
class RxStateLabel extends StatelessWidget {
  final HistoryPrescription rx;
  const RxStateLabel(this.rx, {super.key});

  @override
  Widget build(BuildContext context) {
    final status = rx.status.isEmpty ? '?' : rx.status.replaceAll('_', ' ');
    final (key, color) = switch (rx.state) {
      RxState.confirmed => ('hist_rx_confirmed', Clay.deep),
      RxState.draft => ('hist_rx_draft', Clay.accent),
      RxState.ended => ('hist_rx_ended', Clay.red),
      RxState.unconfirmed => ('hist_rx_unconfirmed', Clay.accent),
    };
    return Container(
      key: ValueKey('hist-rx-state-${rx.state.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(HistoryStrings.t(context, key, {'status': status}),
          style: Clay.text(12, weight: FontWeight.w700, color: color)),
    );
  }
}

class _RxCard extends StatelessWidget {
  final HistoryPrescription rx;
  final PatientHistoryService service;
  const _RxCard({required this.rx, required this.service});

  @override
  Widget build(BuildContext context) {
    String t(String k, [Map<String, String> a = const {}]) =>
        HistoryStrings.t(context, k, a);
    return GlassCard(
      key: ValueKey('hist-rx-${rx.id}'),
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) =>
                  PrescriptionHistoryScreen(id: rx.id, service: service))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(rx.diagnosis ?? t('hist_rx_untitled'),
                style: Clay.text(15, weight: FontWeight.w700)),
          ),
          const AppIcon(AppIcons.chevronRight),
        ]),
        const SizedBox(height: 6),
        RxStateLabel(rx),
        const SizedBox(height: 6),
        Text(
            [
              historyDate(rx.createdAt),
              if (rx.doctorName != null)
                t('hist_rx_by', {'doctor': rx.doctorName!}),
            ].where((s) => s.isNotEmpty).join(' · '),
            style: Clay.text(13, color: Clay.muted)),
        if (rx.medicines.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(rx.medicines.map((m) => m.name).join(', '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Clay.text(14)),
          ),
      ]),
    );
  }
}

/// One prescription in full, read only, with its label at the top.
class PrescriptionHistoryScreen extends StatefulWidget {
  final String id;
  final PatientHistoryService service;
  const PrescriptionHistoryScreen(
      {super.key, required this.id, required this.service});

  @override
  State<PrescriptionHistoryScreen> createState() =>
      _PrescriptionHistoryScreenState();
}

class _PrescriptionHistoryScreenState extends State<PrescriptionHistoryScreen> {
  late Future<HistoryPrescription> _future =
      widget.service.prescription(widget.id);

  @override
  Widget build(BuildContext context) {
    String t(String k, [Map<String, String> a = const {}]) =>
        HistoryStrings.t(context, k, a);
    return Scaffold(
      appBar:
          AppBar(title: Text(t('hist_rx_untitled'), style: Clay.heading(20))),
      body: FutureBuilder<HistoryPrescription>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            final e = snap.error;
            final p = e is HistoryException ? e.problem : HistoryProblem.failed;
            return _Message(
              text: t(historyProblemKey(p)),
              onRetry: p == HistoryProblem.network || p == HistoryProblem.failed
                  ? () => setState(() {
                        _future = widget.service.prescription(widget.id);
                      })
                  : null,
            );
          }
          final rx = snap.data!;
          Widget section(String title, String body) => Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Clay.label(color: Clay.muted)),
                      const SizedBox(height: 4),
                      Text(body, style: Clay.text(15)),
                    ]),
              );
          return ListView(padding: const EdgeInsets.all(16), children: [
            RxStateLabel(rx),
            const SizedBox(height: 8),
            Text(
                [
                  historyDate(rx.createdAt),
                  if (rx.doctorName != null)
                    t('hist_rx_by', {'doctor': rx.doctorName!}),
                ].where((s) => s.isNotEmpty).join(' · '),
                style: Clay.text(13, color: Clay.muted)),
            Text(t('hist_read_only'), style: Clay.text(13, color: Clay.muted)),
            if (rx.diagnosis != null)
              section(t('hist_rx_diagnosis'), rx.diagnosis!),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(t('hist_rx_medicines'),
                  style: Clay.label(color: Clay.muted)),
            ),
            if (rx.medicines.isEmpty)
              Text(t('hist_rx_no_medicines'), style: Clay.text(15)),
            for (final m in rx.medicines)
              GlassCard(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.name,
                          style: Clay.text(15, weight: FontWeight.w700)),
                      if (m.line.isNotEmpty) Text(m.line, style: Clay.text(14)),
                      if (m.instructions.isNotEmpty)
                        Text(m.instructions,
                            style: Clay.text(13, color: Clay.muted)),
                    ]),
              ),
            if (rx.advice != null) section(t('hist_rx_advice'), rx.advice!),
            if (rx.followUp != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(
                    t('hist_rx_follow_up', {'date': historyDate(rx.followUp)}),
                    style: Clay.text(15)),
              ),
            if (rx.notes != null) section(t('hist_rx_notes'), rx.notes!),
          ]);
        },
      ),
    );
  }
}

class _DocCard extends StatefulWidget {
  final HistoryDocument doc;
  final PatientHistoryService service;
  final String patientId;
  const _DocCard(
      {required this.doc, required this.service, required this.patientId});

  @override
  State<_DocCard> createState() => _DocCardState();
}

class _DocCardState extends State<_DocCard> {
  bool _opening = false;

  Future<void> _open() async {
    setState(() => _opening = true);
    String t(String k) => HistoryStrings.t(context, k);
    try {
      final f = await widget.service.download(widget.doc.id, widget.patientId);
      if (!mounted) return;
      final title = widget.doc.title;
      switch (f.kind) {
        case 'pdf':
          await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => Scaffold(
                      appBar: AppBar(title: Text(title)),
                      body: SfPdfViewer.memory(f.bytes))));
        case 'image':
          await Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => Scaffold(
                      appBar: AppBar(title: Text(title)),
                      body: InteractiveViewer(
                          child: Center(child: Image.memory(f.bytes))))));
        case 'link':
          final ok = await launchUrl(Uri.parse(f.link!),
              mode: LaunchMode.externalApplication);
          if (!ok && mounted) _say(t('hist_doc_unsupported'));
        default:
          _say(t('hist_doc_unsupported'));
      }
    } on HistoryException catch (e) {
      if (mounted) _say(t(historyProblemKey(e.problem)));
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _say(String m) => ScaffoldMessenger.of(context)
      .showPolishedSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    final d = widget.doc;
    // Large text: Open goes under the title, so the title keeps the
    // card's width (beside it, words broke mid-word at 2x).
    final big = MediaQuery.textScalerOf(context).scale(10) > 13.5;
    final about =
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(d.title, style: Clay.text(15, weight: FontWeight.w700)),
      Text(
          [
            if (d.docType != null) d.docType!.replaceAll('_', ' '),
            historyDate(d.createdAt),
          ].where((s) => s.isNotEmpty).join(' · '),
          style: Clay.text(13, color: Clay.muted)),
    ]);
    final open = ClayButton(
      key: ValueKey('hist-doc-open-${d.id}'),
      label: HistoryStrings.t(context, 'hist_doc_open'),
      small: true,
      tone: ClayTone.white,
      onPressed: _opening ? null : _open,
    );
    if (big) {
      return GlassCard(
        key: ValueKey('hist-doc-${d.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Padding(
                padding: EdgeInsets.only(top: 4),
                child: AppIcon(AppIcons.description)),
            const SizedBox(width: 12),
            Expanded(child: about),
          ]),
          const SizedBox(height: 10),
          open,
        ]),
      );
    }
    return GlassCard(
      key: ValueKey('hist-doc-${d.id}'),
      child: Row(children: [
        const AppIcon(AppIcons.description),
        const SizedBox(width: 12),
        Expanded(child: about),
        open,
      ]),
    );
  }
}

class _IntakeCard extends StatelessWidget {
  final HistoryIntake intake;
  const _IntakeCard({required this.intake});

  @override
  Widget build(BuildContext context) {
    String t(String k, [Map<String, String> a = const {}]) =>
        HistoryStrings.t(context, k, a);
    return GlassCard(
      key: ValueKey('hist-intake-${intake.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            [
              historyDate(intake.createdAt),
              t(intake.confirmed
                  ? 'hist_intake_confirmed'
                  : 'hist_intake_unconfirmed'),
            ].where((s) => s.isNotEmpty).join(' · '),
            style: Clay.text(13, color: Clay.muted)),
        if (intake.complaint != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(t('hist_intake_complaint', {'v': intake.complaint!}),
                style: Clay.text(15, weight: FontWeight.w700)),
          ),
        if (intake.said.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(t('hist_intake_patient_words'),
              style: Clay.label(color: Clay.muted)),
          const SizedBox(height: 2),
          Text('"${intake.said}"', style: Clay.text(14)),
        ],
      ]),
    );
  }
}
