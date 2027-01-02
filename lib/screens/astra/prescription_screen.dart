import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/constant/rx_strings.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:doctro/widgets/osler_dropdown.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/widgets/astra_fill_display.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/screens/astra/prescription_delivery.dart';
import 'package:doctro/screens/astra/medicine_search.dart';
import 'dart:async';
import 'dart:typed_data';
import 'dart:convert';
import 'dart:ui' as ui;

class PrescriptionScreen extends StatefulWidget {
  final String patientId;
  final String patientName;
  final String? patientPhone;
  final String? doctorId;

  /// An id Astra issued for an existing prescription (`PRES-...`). Leave it
  /// empty for a new one: the screen creates it in Astra before sending.
  final String? prescriptionId;

  /// The appointment this prescription is for, sent as its consultation.
  final String? appointmentId;
  final Map<String, dynamic>? astraFillData;

  /// Items the doctor kept from a dictated note (formulary items only).
  /// Anything the doctor didn't say is empty and must be filled in here.
  final List<Map<String, dynamic>>? initialMedicines;

  /// The doctor's own assessment from a dictated note.
  final String? initialDiagnosis;

  /// The plan Swastu drafted in the visit note (an AI draft), offered as
  /// the care plan's instructions after the prescription is sent.
  final String? aiPlanNote;

  /// Loads the patient's Astra view; defaults to Astra's patient profile.
  final Future<Map<String, dynamic>> Function(String patientId)?
      loadPatientProfile;

  /// Where sends are remembered across restarts; defaults to the phone's
  /// storage. Tests pass their own, and their own Astra calls.
  final RxSendLog? sendLog;
  final AstraCall? createCall;
  final AstraCall? executeCall;
  final Future<Map<String, dynamic>> Function(String id)? loadDelivery;
  final Future<Map<String, dynamic>> Function(String id)? retryWhatsApp;

  /// Whether a send would pass the account checks (null: unknown);
  /// defaults to the gate's GET api/v1/doctor/prescribing. Checked when the screen
  /// opens so a doctor without the role learns it before filling the form.
  final Future<bool?> Function()? prescribingCheck;

  const PrescriptionScreen({
    Key? key,
    required this.patientId,
    required this.patientName,
    this.patientPhone,
    this.doctorId,
    this.prescriptionId,
    this.appointmentId,
    this.astraFillData,
    this.initialMedicines,
    this.initialDiagnosis,
    this.aiPlanNote,
    this.loadPatientProfile,
    this.sendLog,
    this.createCall,
    this.executeCall,
    this.loadDelivery,
    this.retryWhatsApp,
    this.prescribingCheck,
  }) : super(key: key);

  @override
  _PrescriptionScreenState createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final _diagnosisController = TextEditingController();
  final AstraApiService _astraApiService = AstraApiService();

  /// Kept for the life of the screen, so a retry reuses the prescription
  /// already created in Astra instead of creating another.
  late final RxSendLog _sendLog = widget.sendLog ?? PrefsRxSendLog();
  late final PrescriptionSubmitter _submitter = PrescriptionSubmitter(
    create: widget.createCall ??
        (body, key) =>
            _astraApiService.createPrescription(body, idempotencyKey: key),
    execute: widget.executeCall ??
        (body, key) => _astraApiService.executePrescriptionWorkflow(body,
            idempotencyKey: key),
    existingPrescriptionId: widget.prescriptionId,
    log: _sendLog,
  );

  /// The text of [key] in the app language (English when there is none).
  String _t(String key) => RxStrings.of(context)(key);
  RxTr get _tr => RxStrings.of(context);

  final _instructionsController = TextEditingController();
  final _pathyaController = TextEditingController();
  final _apathyaController = TextEditingController();
  DateTime? _followUp;
  bool _noFollowUp = false;

  /// The diagnosis text Astra suggested (an AI draft) while unchanged.
  String? _aiDiagnosis;

  /// The fingerprint of the content the doctor confirmed; any edit changes
  /// the content's fingerprint, so they must confirm again.
  String? _confirmedFingerprint;

  /// Sends from before (e.g. the app closed mid-send) still being checked.
  List<RxSendEntry> _openSends = [];

  List<Map<String, dynamic>> _medicines = [];
  bool _isLoading = false;

  /// The doctor's account can't prescribe yet (the gate's answer to the
  /// send's own checks, or a refusal remembered from an earlier send):
  /// said at the top up front.
  bool _notEnabled = false;
  Map<String, dynamic>? _patientData;
  Uint8List? _signatureBytes;

  /// Bumped by "Clear signature": a new key gives the pad a fresh state,
  /// so the drawn strokes go too, not only the captured image.
  int _signaturePadVersion = 0;

  /// Cancels the profile request when the screen closes, so it (and its
  /// timeout timers) doesn't outlive the screen.
  final CancelToken _profileCancel = CancelToken();

  @override
  void dispose() {
    _profileCancel.cancel('screen closed');
    _diagnosisController.dispose();
    _instructionsController.dispose();
    _pathyaController.dispose();
    _apathyaController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.astraFillData != null && widget.astraFillData!.isNotEmpty) {
      _patientData = {'latest_astra_fill': widget.astraFillData};
      _processAstraFillData(widget.astraFillData!);
    } else {
      _loadPatientData();
    }
    // Rows from a dictated note were drafted by Swastu (AI): the doctor
    // checks each one (pencil, Save) before the prescription can be sent.
    for (final m in widget.initialMedicines ?? const <Map<String, dynamic>>[]) {
      _medicines.add({...Map<String, dynamic>.from(m), '_ai': true});
    }
    final diagnosis = widget.initialDiagnosis?.trim() ?? '';
    if (diagnosis.isNotEmpty) _diagnosisController.text = diagnosis;
    _loadOpenSends();
    _checkPrescribing();
  }

  /// The doctor id sends go out with, or null when there is no real one.
  String? get _doctorId =>
      SharedPreferenceHelper.isUsableDoctorId(widget.doctorId)
          ? widget.doctorId!.trim()
          : SharedPreferenceHelper.doctorIdOrNull();

  Future<void> _checkPrescribing() async {
    final doctorId = _doctorId;
    if (doctorId != null && await PrescribingRefusals.isRefused(doctorId)) {
      if (mounted) setState(() => _notEnabled = true);
    }
    bool? allowed;
    try {
      allowed = await (widget.prescribingCheck ?? _askPrescribing)();
    } catch (_) {
      allowed = null; // unknown: keep what Send last learnt
    }
    if (allowed == null || !mounted) return;
    setState(() => _notEnabled = !allowed!);
    if (doctorId != null) await PrescribingRefusals.remember(doctorId, !allowed);
  }

  /// Asks the gate whether a send would pass the account checks it meets
  /// (GET api/v1/doctor/prescribing). Only that answer can clear the
  /// banner; while the gate doesn't have the address (404), Astra's sign-in
  /// role can only say "no" (patient), never "yes".
  Future<bool?> _askPrescribing() async {
    try {
      // The gate reads the Firebase sign-in; without one (or without
      // Firebase at all) there is nothing to ask, and Send still says it.
      if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
        return null;
      }
      try {
        final gate = await _astraApiService
            .getPrescribingStatus()
            .timeout(const Duration(seconds: 15));
        return prescribingUpFront(gate: gate, gateAnswered: true);
      } on AstraApiException catch (e) {
        if (e.statusCode != 404) return null;
      }
      final answer = await _astraApiService
          .login()
          .timeout(const Duration(seconds: 15));
      return prescribingUpFront(loginRole: answer);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadOpenSends() async {
    final open = (await _sendLog.forPatient(widget.patientId))
        .where((e) => e.open)
        .toList();
    if (mounted && open.isNotEmpty) setState(() => _openSends = open);
  }

  void _processAstraFillData(Map<String, dynamic> astraFill) {
    if (astraFill['extracted_symptoms'] != null) {
      dynamic symptoms = astraFill['extracted_symptoms'];
      if (symptoms != null) {
        String symptomsText =
            (symptoms is List) ? symptoms.join(', ') : symptoms.toString();
        if ((widget.initialDiagnosis ?? '').trim().isEmpty) {
          _diagnosisController.text =
              "Possible condition related to: $symptomsText";
          _aiDiagnosis = _diagnosisController.text;
        }
      }
    }
  }

  Future<void> _loadPatientData() async {
    setState(() => _isLoading = true);
    try {
      final load = widget.loadPatientProfile ??
          (String id) => _astraApiService.getPatientProfile(id,
              cancelToken: _profileCancel);
      final data = await load(widget.patientId);
      if (!mounted) return;
      setState(() {
        _patientData = data;
        var latestFill = data['latest_astra_fill'];
        if (latestFill != null &&
            latestFill is Map<String, dynamic> &&
            latestFill.isNotEmpty) {
          _processAstraFillData(latestFill);
        } else {
          if (_patientData != null) _patientData!['latest_astra_fill'] = null;
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showPolishedSnackBar(
            SnackBar(content: Text(_t(RxStrings.loadPatientFailed))));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _addMedicine(Map<String, dynamic> medicine) {
    final List variants =
        (medicine['variants'] is List) ? medicine['variants'] : [];
    final Map<String, dynamic>? firstVariant =
        variants.isNotEmpty && variants.first is Map<String, dynamic>
            ? variants.first as Map<String, dynamic>
            : null;

    final dynamic variantId = medicine['shopify_variant_id'] ??
        medicine['variant_id'] ??
        medicine['id'] ??
        firstVariant?['id'];

    final dynamic variantPrice = medicinePrice(medicine);

    setState(() {
      _medicines.add({
        "medicine_name": medicine['medicine_name'] ?? medicine['title'],
        "shopify_variant_id": variantId,
        "price": variantPrice,
        "dosage": "1 tablet",
        "frequency": "twice_daily",
        "timing": "After Food",
        "duration_days": 5,
        "quantity": 1,
        "instructions": "",
        // Route and Anupana are the doctor's to choose: never prefilled.
        "route": "",
        "anupana": "",
      });
    });
  }

  void _updateMedicineQuantity(int index, int quantity) {
    setState(() {
      _medicines[index]['quantity'] = quantity;
    });
  }

  Future<void> _editMedicineDetails(int index) async {
    final med = _medicines[index];
    final TextEditingController dosageController =
        TextEditingController(text: (med['dosage'] ?? '1 tablet').toString());
    final TextEditingController durationController =
        TextEditingController(text: (med['duration_days'] ?? '').toString());
    final TextEditingController anupanaController =
        TextEditingController(text: (med['anupana'] ?? '').toString());
    final TextEditingController instructionsController =
        TextEditingController(text: (med['instructions'] ?? '').toString());
    String? route = prescriptionRoutes.contains(med['route'])
        ? med['route'] as String
        : null;
    // The values stay as Astra stores them; only the labels shown are in
    // the app language.
    final t = _tr;
    String capital(String s) =>
        s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
    const frequencyValues = ['once_daily', 'twice_daily', 'thrice_daily'];
    final frequencyLabels = {
      for (final v in frequencyValues) v: capital(RxStrings.frequency(v, t))
    };
    final rawFrequency =
        (med['frequency'] ?? 'twice_daily').toString().toLowerCase();
    String frequency =
        frequencyValues.contains(rawFrequency) ? rawFrequency : 'twice_daily';
    const foodValues = ['Before Food', 'After Food', 'With Food'];
    final foodLabels = {for (final v in foodValues) v: RxStrings.food(v, t)};
    String food = foodValues.contains(med['timing'])
        ? med['timing'] as String
        : 'After Food';
    final routeLabels = {
      for (final v in prescriptionRoutes) v: RxStrings.route(v, t)
    };
    String? valueOf(Map<String, String> labels, String? label) {
      for (final e in labels.entries) {
        if (e.value == label) return e.key;
      }
      return null;
    }

    await showPolishedDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(t(RxStrings.editDosageTitle)),
          content: StatefulBuilder(
            builder: (context, setLocalState) {
              return SingleChildScrollView(
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: dosageController,
                    decoration:
                        InputDecoration(labelText: t(RxStrings.dosageLabel)),
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    label: '',
                    hint: t(RxStrings.frequencyHint),
                    value: frequencyLabels[frequency],
                    items: frequencyLabels.values.toList(),
                    onChanged: (v) {
                      final value = valueOf(frequencyLabels, v);
                      if (value != null) {
                        setLocalState(() => frequency = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    label: '',
                    hint: t(RxStrings.foodHint),
                    value: foodLabels[food],
                    items: foodLabels.values.toList(),
                    onChanged: (v) {
                      final value = valueOf(foodLabels, v);
                      if (value != null) {
                        setLocalState(() => food = value);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: t(RxStrings.durationLabel)),
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    key: const Key('rx-route'),
                    label: '',
                    hint: t(RxStrings.routeHint),
                    value: route == null ? null : routeLabels[route],
                    items: routeLabels.values.toList(),
                    onChanged: (v) =>
                        setLocalState(() => route = valueOf(routeLabels, v)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('rx-anupana'),
                    controller: anupanaController,
                    decoration:
                        InputDecoration(labelText: t(RxStrings.anupanaLabel)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: instructionsController,
                    decoration: InputDecoration(
                        labelText: t(RxStrings.medInstructionsLabel)),
                  ),
                ],
              ));
            },
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(t(RxStrings.cancel))),
            TextButton(
              onPressed: () {
                final int? parsedDays =
                    int.tryParse(durationController.text.trim());
                setState(() {
                  // Left empty, it stays empty: the doctor fills it in before sending.
                  _medicines[index]['dosage'] = dosageController.text.trim();
                  _medicines[index]['frequency'] = frequency;
                  _medicines[index]['duration_days'] = parsedDays == null
                      ? null
                      : (parsedDays < 1 ? 1 : parsedDays);
                  _medicines[index]['timing'] = food;
                  _medicines[index]['route'] = route ?? '';
                  _medicines[index]['anupana'] = anupanaController.text.trim();
                  _medicines[index]['instructions'] =
                      instructionsController.text.trim();
                  // Saved by the doctor: no longer an unchecked AI draft.
                  _medicines[index].remove('_ai');
                });
                Navigator.pop(context);
              },
              child: Text(t(RxStrings.save)),
            ),
          ],
        );
      },
    );
  }

  void _say(String text, {Color? color, int seconds = 4}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showPolishedSnackBar(SnackBar(
        content: Text(text),
        backgroundColor: color,
        duration: Duration(seconds: seconds)));
  }

  String get _followUpText => _followUp == null
      ? ''
      : '${_followUp!.year.toString().padLeft(4, '0')}-'
          '${_followUp!.month.toString().padLeft(2, '0')}-'
          '${_followUp!.day.toString().padLeft(2, '0')}';

  /// What still blocks confirming: the first problem, said plainly.
  String? _whatIsMissing() {
    final t = _tr;
    if (_medicines.isEmpty) return t(RxStrings.needOneMedicine);
    final ai = _medicines.where((m) => m['_ai'] == true).toList();
    if (ai.isNotEmpty) {
      return RxStrings.fill(t(RxStrings.checkAiMedicine),
          {'name': ai.first['medicine_name'] ?? ''});
    }
    final incomplete =
        _medicines.where((m) => prescriptionMissing(m).isNotEmpty).toList();
    if (incomplete.isNotEmpty) {
      final m = incomplete.first;
      return RxStrings.fill(t(RxStrings.fillInFor), {
        'list': prescriptionMissing(m, t: t).join(', '),
        'name': m['medicine_name'] ?? t(RxStrings.aMedicine),
      });
    }
    final form = prescriptionFormMissing(
      diagnosis: _diagnosisController.text,
      instructions: _instructionsController.text,
      pathya: _pathyaController.text,
      apathya: _apathyaController.text,
      followUpDate: _followUpText,
      noFollowUp: _noFollowUp,
      t: t,
    );
    if (form.isNotEmpty) {
      return RxStrings.fill(t(RxStrings.fillIn), {'list': form.join(', ')});
    }
    if (_signatureBytes == null) return t(RxStrings.needSignature);
    return null;
  }

  Future<void> _submitPrescription({bool resend = false}) async {
    if (_isLoading || _submitter.busy) return; // a second tap does nothing
    final missing = _whatIsMissing();
    if (missing != null) {
      _say(missing);
      return;
    }
    // "0" / "N_A" / empty are placeholders, never a real doctor id.
    final String? doctorId = _doctorId;
    if (doctorId == null) {
      _say(prescriptionSubmitErrorMessage(
          Exception("Doctor ID missing. Please re-login once."),
          t: _tr));
      return;
    }

    final createBody = buildCreatePrescriptionBody(
      patientId: widget.patientId,
      patientName: widget.patientName,
      patientPhone: widget.patientPhone,
      doctorId: doctorId,
      appointmentId: widget.appointmentId,
      diagnosis: _diagnosisController.text.trim(),
      medicines: _medicines,
      lifestyleAdvice: prescriptionAdvice(
          instructions: _instructionsController.text,
          pathya: _pathyaController.text,
          apathya: _apathyaController.text,
          noFollowUp: _noFollowUp),
      followUpDate: _noFollowUp ? null : _followUpText,
    );
    final fingerprint = prescriptionFingerprint(createBody);
    // The doctor confirms exactly this content; a retry of the same content
    // needs no second confirmation, an edit does.
    if (_confirmedFingerprint != fingerprint) {
      final ok = await showPrescriptionReview(context,
          patientName: widget.patientName,
          createBody: createBody,
          aiDiagnosis: _aiDiagnosis != null &&
              _diagnosisController.text.trim() == _aiDiagnosis!.trim());
      if (ok != true || !mounted) return;
      setState(() => _confirmedFingerprint = fingerprint);
    }

    bool allHaveShopify = _medicines.every((m) =>
        m['shopify_variant_id'] != null &&
        m['shopify_variant_id'].toString().isNotEmpty);
    final workflowBody = {
      "doctor_id": doctorId,
      "patient_id": widget.patientId,
      "patient_name": widget.patientName,
      "patient_phone": widget.patientPhone,
      "diagnosis": createBody['diagnosis'],
      "medicines": createBody['medicines'],
      "lifestyle_advice": createBody['lifestyle_advice'],
      "auto_process": true,
      "create_shopify_cart": allHaveShopify,
      "signature_image": base64Encode(_signatureBytes!),
    };

    setState(() => _isLoading = true);
    RxSendOutcome? outcome;
    try {
      outcome = await _submitter.submit(
          createBody: createBody,
          workflowBody: workflowBody,
          confirmedFingerprint: _confirmedFingerprint,
          resend: resend);
    } on PrescriptionNotConfirmed {
      setState(() => _confirmedFingerprint = null);
      _say(_t(RxStrings.notConfirmed));
    } catch (e) {
      if (isPrescribingRefusal(e)) {
        // Said at the top from now on, and when the screen opens next time.
        if (mounted) setState(() => _notEnabled = true);
        PrescribingRefusals.remember(doctorId, true);
      }
      _say(prescriptionSubmitErrorMessage(e, t: _tr));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (outcome == null || !mounted) return;
    if (outcome.result == RxSendResult.sent) {
      // Astra took it: prescribing works for this doctor now.
      if (_notEnabled) setState(() => _notEnabled = false);
      PrescribingRefusals.remember(doctorId, false);
    }

    if (outcome.result == RxSendResult.unknown) {
      final again = await showPolishedDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_t(RxStrings.unknownTitle)),
          content: Text(_t(RxStrings.unknownBody)),
          actions: [
            TextButton(
                key: const Key('rx-unknown-status'),
                onPressed: () => Navigator.pop(context, false),
                child: Text(_t(RxStrings.checkStatus))),
            TextButton(
                key: const Key('rx-unknown-resend'),
                onPressed: () => Navigator.pop(context, true),
                child: Text(_t(RxStrings.sendAgain))),
          ],
        ),
      );
      if (!mounted) return;
      if (again == true) return _submitPrescription(resend: true);
    }

    final delivery = RxDelivery.fromJson(outcome.delivery);
    _say(rxSendSummary(outcome.result, delivery, t: _tr),
        color: outcome.result == RxSendResult.sent && delivery?.state == 'ran'
            ? AyurezeTheme.forestDeep
            : AyurezeTheme.warning);
    await _showDelivery(outcome.prescriptionId, outcome.result,
        initial: outcome.delivery);
    if (!mounted) return;

    // The patient page offers a care plan from what was just sent.
    Navigator.pop(
        context,
        PrescriptionSent(
            prescriptionId: _submitter.prescriptionId,
            medicines: [
              for (final m in _medicines)
                Map<String, dynamic>.from(m)..remove('_ai')
            ],
            aiPlanNote: widget.aiPlanNote ?? ''));
  }

  Future<void> _showDelivery(String id, RxSendResult result,
      {Map<String, dynamic>? initial}) {
    return showPolishedSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PrescriptionDeliverySheet(
        prescriptionId: id,
        result: result,
        initial: initial,
        load: widget.loadDelivery ?? _astraApiService.getPrescriptionDelivery,
        retryWhatsApp:
            widget.retryWhatsApp ?? _astraApiService.retryPrescriptionWhatsApp,
      ),
    );
  }

  Future<void> _pickFollowUp() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _followUp ?? now.add(const Duration(days: 14)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _followUp = picked;
        _noFollowUp = false;
      });
    }
  }

  void _showSearchSheet() {
    showPolishedSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SearchMedicineSheet(
        onSelect: (medicine) {
          _addMedicine(medicine);
          Navigator.pop(context);
        },
      ),
    );
  }

  /// One heading style for every section of the form.
  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(text, style: Clay.heading(19)),
      );

  @override
  Widget build(BuildContext context) {
    final t = _tr;
    // The keyboard's height. The form keeps its full height under the
    // keyboard and scrolls by this much more instead: on a Galaxy S21 Ultra
    // (Android 13) closing the keyboard with Back left this inset at the
    // keyboard's height until a field was tapped, so a form that shrank for
    // the keyboard stayed short and everything under it (follow-up,
    // signature, Send) was not drawn.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // A field brings itself into view this far above the keyboard.
    final fieldPadding = EdgeInsets.fromLTRB(20, 20, 20, 20 + keyboard);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: Text(
            RxStrings.fill(t(RxStrings.title), {'name': widget.patientName}),
            style: Clay.heading(21)),
        surfaceTintColor: Colors.transparent,
        foregroundColor: Clay.deep,
        elevation: 0,
      ),
      body: _isLoading && _patientData == null
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              key: const Key('rx-form-scroll'),
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + keyboard),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_notEnabled)
                    Card(
                      key: const Key('rx-not-enabled-banner'),
                      color: AyurezeTheme.warning.withValues(alpha: 0.12),
                      child: ListTile(
                        leading: AppIcon(AppIcons.info,
                            color: AyurezeTheme.warning),
                        title: Text(t(RxStrings.errNotEnabled),
                            style: Clay.text(14, color: Clay.deep, height: 1.35)),
                      ),
                    ),
                  if (_patientData != null &&
                      _patientData!['latest_astra_fill'] != null)
                    AstraFillCompactWidget(
                        astraFillData: _patientData!['latest_astra_fill']),
                  for (final e in _openSends)
                    Card(
                      key: Key('rx-open-send-${e.prescriptionId}'),
                      color: AyurezeTheme.warning.withValues(alpha: 0.1),
                      child: ListTile(
                        leading: AppIcon(AppIcons.hourglassTop,
                            color: AyurezeTheme.warning),
                        title: Text(RxStrings.fill(t(RxStrings.openSendTitle),
                            {'id': e.prescriptionId})),
                        subtitle: Text(t(RxStrings.openSendBody)),
                        trailing: TextButton(
                          onPressed: () => _showDelivery(
                              e.prescriptionId, RxSendResult.checking),
                          child: Text(t(RxStrings.statusButton)),
                        ),
                      ),
                    ),
                  SizedBox(height: 16),
                  // Say up front what Send needs, not only after a failed send.
                  Text(t(RxStrings.neededNote),
                      key: const Key('rx-needed-note'),
                      style: Clay.text(14, color: Clay.muted, height: 1.35)),
                  SizedBox(height: 16),
                  TextField(
                    scrollPadding: fieldPadding,
                    controller: _diagnosisController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: t(RxStrings.diagnosis),
                      border: OutlineInputBorder(),
                      suffixIcon: AppIcon(AppIcons.medicalServices),
                      helperText: _aiDiagnosis != null &&
                              _diagnosisController.text.trim() ==
                                  _aiDiagnosis!.trim()
                          ? t(RxStrings.aiDiagnosisHelper)
                          : null,
                    ),
                  ),
                  SizedBox(height: 20),
                  _sectionTitle(t(RxStrings.medicines)),
                  SizedBox(height: 10),
                  ..._medicines.asMap().entries.map((entry) {
                    int idx = entry.key;
                    Map med = entry.value;
                    bool noShopify = med['shopify_variant_id'] == null;

                    return Card(
                      margin: EdgeInsets.only(bottom: 10),
                      color: noShopify
                          ? AyurezeTheme.warning.withOpacity(0.1)
                          : AyurezeTheme.surface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: ListTile(
                          // Soft mint badge (amber when not in the shop).
                          leading: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: noShopify
                                  ? AyurezeTheme.sunshineYellow10
                                  : Clay.mint,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: AppLook.rim(1.0), width: 2),
                              boxShadow: Clay.softShadow,
                            ),
                            child: Text("${idx + 1}",
                                style: Clay.text(16,
                                    color:
                                        noShopify ? Clay.accent : Clay.green2,
                                    weight: FontWeight.w700)),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                  child: Text(
                                      med['medicine_name'] ??
                                          t(RxStrings.unknownMedicine),
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              if (noShopify)
                                Tooltip(
                                  message: t(RxStrings.notInShop),
                                  child: AppIcon(AppIcons.warningAmber,
                                      color: AyurezeTheme.warning, size: 20),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                RxStrings.fill(t(RxStrings.medSummary), {
                                  'dosage': '${med['dosage']}',
                                  'frequency': RxStrings.frequency(
                                      '${med['frequency'] ?? ''}', t),
                                  'days': med['duration_days'] ?? '-',
                                }),
                              ),
                              if ('${med['route'] ?? ''}${med['anupana'] ?? ''}'
                                  .trim()
                                  .isNotEmpty)
                                Text(RxStrings.fill(t(RxStrings.medRoute), {
                                  'route': med['route'] == null
                                      ? '-'
                                      : RxStrings.route('${med['route']}', t),
                                  'anupana': med['anupana'] ?? '-',
                                })),
                              if (med['_ai'] == true)
                                Text(
                                  t(RxStrings.aiRow),
                                  key: Key('rx-ai-row-$idx'),
                                  style: TextStyle(
                                      color: AyurezeTheme.warning,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              if (prescriptionMissing(med).isNotEmpty)
                                Text(
                                  RxStrings.fill(t(RxStrings.needed), {
                                    'list': prescriptionMissing(med, t: t)
                                        .join(', ')
                                  }),
                                  style: TextStyle(
                                      color: AyurezeTheme.danger,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: AppIcon(AppIcons.edit,
                                        size: 18,
                                        color: AyurezeTheme.forestDeep),
                                    tooltip: t(RxStrings.editDosage),
                                    onPressed: () => _editMedicineDetails(idx),
                                  ),
                                  Text(t(RxStrings.qty),
                                      style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold)),
                                  DropdownButton<int>(
                                    value: med['quantity'],
                                    items: [1, 2, 3, 5, 10, 20, 30]
                                        .map((int value) {
                                      return DropdownMenuItem<int>(
                                        value: value,
                                        child: Text(value.toString()),
                                      );
                                    }).toList(),
                                    onChanged: (val) =>
                                        _updateMedicineQuantity(idx, val!),
                                  ),
                                  Spacer(),
                                  if (formatRupees(med['price'])
                                      case final String price)
                                    Text(price,
                                        style: TextStyle(
                                            color: AyurezeTheme.forestDeep,
                                            fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                            icon: AppIcon(AppIcons.delete,
                                color: AyurezeTheme.danger),
                            onPressed: () =>
                                setState(() => _medicines.removeAt(idx)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                  SizedBox(height: 16),
                  ClayButton(
                    label: t(RxStrings.addMedicine),
                    tone: ClayTone.white,
                    leading: const ClayIcon('capsule', size: 22),
                    expand: true,
                    onPressed: _showSearchSheet,
                  ),
                  SizedBox(height: 24),
                  _sectionTitle(t(RxStrings.sectionAdvice)),
                  SizedBox(height: 10),
                  TextField(
                    scrollPadding: fieldPadding,
                    key: const Key('rx-instructions'),
                    controller: _instructionsController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: t(RxStrings.instructionsLabel),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    scrollPadding: fieldPadding,
                    key: const Key('rx-pathya'),
                    controller: _pathyaController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: t(RxStrings.pathyaLabel),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    scrollPadding: fieldPadding,
                    key: const Key('rx-apathya'),
                    controller: _apathyaController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: t(RxStrings.apathyaLabel),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 24),
                  // The date, Pick date and "No follow-up needed" together.
                  Container(
                    key: const Key('rx-follow-up-panel'),
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 14, 8, 4),
                    decoration: AyurezeTheme.panelDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(t(RxStrings.sectionFollowUp)),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _noFollowUp
                                    ? t(RxStrings.followUpNotNeeded)
                                    : _followUp == null
                                        ? t(RxStrings.followUpNotSet)
                                        : RxStrings.fill(
                                            t(RxStrings.followUpOn),
                                            {'date': _followUpText}),
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            TextButton(
                              key: const Key('rx-follow-up'),
                              onPressed: _pickFollowUp,
                              child: Text(t(RxStrings.pickDate)),
                            ),
                          ],
                        ),
                        CheckboxListTile(
                          key: const Key('rx-no-follow-up'),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _noFollowUp,
                          title: Text(t(RxStrings.noFollowUp)),
                          onChanged: (v) => setState(() {
                            _noFollowUp = v ?? false;
                            if (_noFollowUp) _followUp = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 24),
                  _sectionTitle(t(RxStrings.signatureTitle)),
                  SizedBox(height: 12),
                  Container(
                    height: 160,
                    width: double.infinity,
                    decoration: AyurezeTheme.panelDecoration(),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: DoctorSignaturePad(
                        key: ValueKey('signature-pad-$_signaturePadVersion'),
                        onChanged: (bytes) {
                          setState(() {
                            _signatureBytes = bytes;
                          });
                        },
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: ClayButton(
                        label: t(RxStrings.clearSignature),
                        tone: ClayTone.white,
                        small: true,
                        icon: AppIcons.clear,
                        onPressed: () => setState(() {
                          _signatureBytes = null;
                          _signaturePadVersion++;
                        }),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  ClayButton(
                    label: t(RxStrings.submit),
                    icon: AppIcons.send,
                    expand: true,
                    loading: _isLoading,
                    onPressed: _isLoading ? null : () => _submitPrescription(),
                  ),
                ],
              ),
            ),
    );
  }
}

/// How a medicine is taken (spec §23 route), for the doctor to choose.
const List<String> prescriptionRoutes = [
  'Oral',
  'External (on the skin)',
  'Nasal (Nasya)',
  'Eye (Netra)',
  'Ear (Karna)',
  'Rectal (Basti)',
  'Gargle / mouth (Gandusha)',
];

/// What a prescription row still lacks before it can be confirmed: a
/// dictated item carries only what the doctor said, and route and Anupana
/// are never prefilled. Named in the language of [t].
List<String> prescriptionMissing(Map med, {RxTr t = RxStrings.fallback}) {
  String v(String k) => '${med[k] ?? ''}'.trim();
  return [
    if (v('medicine_name').isEmpty && v('name').isEmpty)
      t(RxStrings.missMedicine),
    if (v('dosage').isEmpty) t(RxStrings.missDose),
    if (v('frequency').isEmpty) t(RxStrings.missHowOften),
    if (int.tryParse(v('duration_days')) == null) t(RxStrings.missDuration),
    if (v('timing').isEmpty) t(RxStrings.missFood),
    if (v('route').isEmpty) t(RxStrings.missRoute),
    if (v('anupana').isEmpty) t(RxStrings.missAnupana),
  ];
}

/// Every line the doctor confirms: exactly what goes to Astra. The labels
/// are in the language of [t]; the medicine instructions ("Route: ...
/// Anupana: ...") and the advice lines are shown exactly as Astra gets them
/// (and prints them on the PDF), so they are never translated.
List<String> prescriptionReviewLines(Map<String, dynamic> createBody,
    {bool aiDiagnosis = false, RxTr t = RxStrings.fallback}) {
  final lines = <String>[
    RxStrings.fill(
        t(RxStrings.reviewPatient), {'name': createBody['patient_name']}),
    RxStrings.fill(
        t(aiDiagnosis
            ? RxStrings.reviewDiagnosisAi
            : RxStrings.reviewDiagnosis),
        {'diagnosis': createBody['diagnosis']}),
  ];
  final meds = createBody['medicines'] is List
      ? createBody['medicines'] as List
      : const [];
  for (var i = 0; i < meds.length; i++) {
    final m = meds[i] as Map;
    lines.add(RxStrings.fill(t(RxStrings.reviewMedicine), {
      'n': i + 1,
      'name': '${m['name']}',
      'dosage': '${m['dosage']}',
      'frequency': RxStrings.frequency('${m['frequency'] ?? ''}', t),
      'timing': RxStrings.food('${m['timing'] ?? ''}', t),
      'days': m['duration_days'] ?? '?',
      'instructions': m['instructions'] ?? '',
    }).trim());
  }
  lines.addAll('${createBody['lifestyle_advice'] ?? ''}'
      .split('\n')
      .where((l) => l.trim().isNotEmpty));
  final followUp = '${createBody['follow_up_date'] ?? ''}';
  if (followUp.isNotEmpty) {
    lines.add(RxStrings.fill(t(RxStrings.followUpOn), {'date': followUp}));
  }
  return lines;
}

/// The doctor's final, explicit confirmation of exactly this content.
/// True only when they ticked the review and tapped Confirm and send.
Future<bool?> showPrescriptionReview(BuildContext context,
    {required String patientName,
    required Map<String, dynamic> createBody,
    bool aiDiagnosis = false}) {
  bool ticked = false;
  final t = RxStrings.of(context);
  final lines =
      prescriptionReviewLines(createBody, aiDiagnosis: aiDiagnosis, t: t);
  return showPolishedDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: Text(t(RxStrings.reviewTitle)),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(l),
                  ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  key: const Key('rx-review-tick'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: ticked,
                  onChanged: (v) => setLocal(() => ticked = v ?? false),
                  title: Text(RxStrings.fill(
                      t(aiDiagnosis
                          ? RxStrings.reviewTickAi
                          : RxStrings.reviewTick),
                      {'name': patientName})),
                ),
                Text(t(RxStrings.reviewNote),
                    style: const TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              key: const Key('rx-review-cancel'),
              onPressed: () => Navigator.pop(context, false),
              child: Text(t(RxStrings.reviewBack))),
          TextButton(
              key: const Key('rx-review-confirm'),
              onPressed: ticked ? () => Navigator.pop(context, true) : null,
              child: Text(t(RxStrings.reviewConfirm))),
        ],
      ),
    ),
  );
}

class SearchMedicineSheet extends StatefulWidget {
  final Function(Map<String, dynamic>) onSelect;

  /// The catalogue shown on open and searched as the doctor types;
  /// defaults to Astra's available medicines. Tests pass their own.
  final Future<List<dynamic>> Function()? loadCatalogue;

  /// Astra's product search, for names the catalogue doesn't hold.
  final Future<List<dynamic>> Function(String query)? searchServer;

  const SearchMedicineSheet(
      {Key? key, required this.onSelect, this.loadCatalogue, this.searchServer})
      : super(key: key);

  @override
  _SearchMedicineSheetState createState() => _SearchMedicineSheetState();
}

class _SearchMedicineSheetState extends State<SearchMedicineSheet> {
  /// How long typing must pause before Astra is asked.
  static const Duration searchDebounce = Duration(milliseconds: 300);

  final _searchController = TextEditingController();
  final AstraApiService _astraApiService = AstraApiService();

  /// The catalogue loaded on open: typing filters it at once, on the phone.
  List _catalogue = [];
  List<Map> _results = [];
  bool _loadingCatalogue = false;
  bool _searching = false;
  Timer? _debounce;

  /// Only the latest query's answer is shown; a slower, older one is not.
  final LatestRequest _latest = LatestRequest();

  String _t(String key) => RxStrings.of(context)(key);

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _latest.cancelAll();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadAvailableMedicines();
  }

  Future<void> _loadAvailableMedicines() async {
    setState(() => _loadingCatalogue = true);
    try {
      final List results = await (widget.loadCatalogue ??
          _astraApiService.getAvailableMedicines)();
      if (!mounted) return;
      setState(() {
        _catalogue = results;
        // The doctor may have typed while it loaded.
        _results = filterMedicines(_catalogue, _searchController.text);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showPolishedSnackBar(
            SnackBar(content: Text(_t(RxStrings.loadMedicinesFailed))));
      }
    } finally {
      if (mounted) setState(() => _loadingCatalogue = false);
    }
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _latest.cancelAll(); // an answer for an earlier query is now stale
    // The loaded catalogue answers at once, whatever Astra's search does.
    setState(() {
      _results = filterMedicines(_catalogue, query);
      _searching = false;
    });
    if (query.trim().length < 2) return;
    _debounce = Timer(searchDebounce, () => _performSearch(query));
  }

  Future<void> _performSearch(String query) async {
    final id = _latest.start();
    setState(() => _searching = true);
    try {
      final results = await (widget.searchServer ??
          _astraApiService.searchMedicineProducts)(query.trim());
      if (!mounted || !_latest.isLatest(id)) return;
      setState(() {
        _results = mergeMedicineResults(
            filterMedicines(_catalogue, query), results, _catalogue);
      });
    } catch (e) {
      if (mounted && _latest.isLatest(id) && _results.isEmpty) {
        ScaffoldMessenger.of(context).showPolishedSnackBar(
            SnackBar(content: Text(_t(RxStrings.searchFailed))));
      }
    } finally {
      if (mounted && _latest.isLatest(id)) setState(() => _searching = false);
    }
  }

  void _select(Map item) => widget.onSelect(Map<String, dynamic>.from(item));

  @override
  Widget build(BuildContext context) {
    final busy = _loadingCatalogue || _searching;
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_t(RxStrings.searchTitle),
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 10),
          TextField(
            key: const Key('rx-medicine-search'),
            controller: _searchController,
            decoration: InputDecoration(
              hintText: _t(RxStrings.searchHint),
              prefixIcon: AppIcon(AppIcons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onChanged: _onSearchChanged,
          ),
          SizedBox(height: 4),
          // Results already found stay in view while Astra still searches.
          SizedBox(
              height: 3,
              child: busy && _results.isNotEmpty
                  ? LinearProgressIndicator()
                  : null),
          SizedBox(height: 6),
          Expanded(
            child: busy && _results.isEmpty
                ? Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final item = _results[index];
                      final price = formatRupees(medicinePrice(item));
                      final name = medicineTitle(item);
                      return ListTile(
                        title: Text(
                            name.isEmpty ? _t(RxStrings.unknownMedicine) : name),
                        subtitle: price == null ? null : Text(price),
                        trailing: IconButton(
                          key: Key('rx-search-add-$index'),
                          tooltip: _t(RxStrings.addMedicine),
                          icon: AppIcon(AppIcons.addCircle,
                              color: AyurezeTheme.clayGreen),
                          onPressed: () => _select(item),
                        ),
                        onTap: () => _select(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class DoctorSignaturePad extends StatefulWidget {
  final Function(Uint8List) onChanged;
  const DoctorSignaturePad({Key? key, required this.onChanged})
      : super(key: key);

  @override
  _DoctorSignaturePadState createState() => _DoctorSignaturePadState();
}

class _DoctorSignaturePadState extends State<DoctorSignaturePad> {
  final List<Offset?> _points = [];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (details) {
        setState(() {
          RenderBox renderBox = context.findRenderObject() as RenderBox;
          _points.add(renderBox.globalToLocal(details.globalPosition));
        });
      },
      onPanEnd: (details) async {
        _points.add(null);
        final bytes = await _captureSignature();
        // A pad cleared meanwhile (disposed) must not bring its image back.
        if (bytes != null && mounted) {
          widget.onChanged(bytes);
        }
      },
      child: CustomPaint(
        painter: SignaturePainter(points: List.from(_points)),
        size: Size.infinite,
      ),
    );
  }

  Future<Uint8List?> _captureSignature() async {
    try {
      final recorder = ui.PictureRecorder();
      final canvas =
          Canvas(recorder, Rect.fromPoints(Offset(0, 0), Offset(500, 200)));

      final paint = Paint()
        ..color = Colors.black
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.0;

      for (int i = 0; i < _points.length - 1; i++) {
        if (_points[i] != null && _points[i + 1] != null) {
          canvas.drawLine(_points[i]!, _points[i + 1]!, paint);
        }
      }

      final picture = recorder.endRecording();
      final img = await picture.toImage(500, 200);
      final ByteData? byteData =
          await img.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      return null;
    }
  }
}

class SignaturePainter extends CustomPainter {
  final List<Offset?> points;
  SignaturePainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.shade900
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.0;

    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, paint);
      }
    }
  }

  @override
  bool shouldRepaint(SignaturePainter oldDelegate) => true;
}
