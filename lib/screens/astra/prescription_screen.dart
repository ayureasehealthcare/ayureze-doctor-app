import 'package:flutter/material.dart';
import 'package:doctro/constant/app_icons.dart';
import 'package:doctro/services/astra_api_service.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/constant/app_string.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:doctro/widgets/osler_dropdown.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/widgets/astra_fill_display.dart';
import 'package:doctro/screens/astra/prescription_submit.dart';
import 'package:doctro/screens/astra/prescription_delivery.dart';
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
  Map<String, dynamic>? _patientData;
  Uint8List? _signatureBytes;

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
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Failed to load patient AI view")));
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

    final dynamic variantPrice = medicine['price'] ?? firstVariant?['price'];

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
    final Map<String, String> frequencyLabelToValue = const {
      'Once daily': 'once_daily',
      'Twice daily': 'twice_daily',
      'Thrice daily': 'thrice_daily',
    };
    final Map<String, String> frequencyValueToLabel = const {
      'once_daily': 'Once daily',
      'twice_daily': 'Twice daily',
      'thrice_daily': 'Thrice daily',
    };
    final rawFrequency =
        (med['frequency'] ?? 'twice_daily').toString().toLowerCase();
    String frequencyLabel =
        frequencyValueToLabel[rawFrequency] ?? 'Twice daily';
    const foodLabels = ['Before Food', 'After Food', 'With Food'];
    String foodLabel = foodLabels.contains(med['timing'])
        ? med['timing'] as String
        : 'After Food';

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit Dosage"),
          content: StatefulBuilder(
            builder: (context, setLocalState) {
              return SingleChildScrollView(
                  child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: dosageController,
                    decoration: const InputDecoration(
                        labelText: "Dosage (e.g. 1 tablet)"),
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    label: '',
                    hint: "Select frequency",
                    value: frequencyLabel,
                    items: const ['Once daily', 'Twice daily', 'Thrice daily'],
                    onChanged: (v) {
                      if (v != null) {
                        setLocalState(() => frequencyLabel = v);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    label: '',
                    hint: "Before or after food",
                    value: foodLabel,
                    items: foodLabels,
                    onChanged: (v) {
                      if (v != null) {
                        setLocalState(() => foodLabel = v);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: "Duration (days)"),
                  ),
                  const SizedBox(height: 10),
                  OslerDropdown(
                    key: const Key('rx-route'),
                    label: '',
                    hint: "Route (how it is taken)",
                    value: route,
                    items: prescriptionRoutes,
                    onChanged: (v) => setLocalState(() => route = v),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const Key('rx-anupana'),
                    controller: anupanaController,
                    decoration: const InputDecoration(
                        labelText: "Anupana (e.g. warm water, honey; or None)"),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: instructionsController,
                    decoration: const InputDecoration(
                        labelText: "Instructions for this medicine (optional)"),
                  ),
                ],
              ));
            },
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            TextButton(
              onPressed: () {
                final int? parsedDays =
                    int.tryParse(durationController.text.trim());
                setState(() {
                  // Left empty, it stays empty: the doctor fills it in before sending.
                  _medicines[index]['dosage'] = dosageController.text.trim();
                  _medicines[index]['frequency'] =
                      frequencyLabelToValue[frequencyLabel] ?? 'twice_daily';
                  _medicines[index]['duration_days'] = parsedDays == null
                      ? null
                      : (parsedDays < 1 ? 1 : parsedDays);
                  _medicines[index]['timing'] = foodLabel;
                  _medicines[index]['route'] = route ?? '';
                  _medicines[index]['anupana'] = anupanaController.text.trim();
                  _medicines[index]['instructions'] =
                      instructionsController.text.trim();
                  // Saved by the doctor: no longer an unchecked AI draft.
                  _medicines[index].remove('_ai');
                });
                Navigator.pop(context);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  void _say(String text, {Color? color, int seconds = 4}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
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
    if (_medicines.isEmpty) return "Please add at least one medicine";
    final ai = _medicines.where((m) => m['_ai'] == true).toList();
    if (ai.isNotEmpty) {
      return "Check the AI-drafted medicine ${ai.first['medicine_name'] ?? ''} "
          "(tap the pencil, then Save).";
    }
    final incomplete =
        _medicines.where((m) => prescriptionMissing(m).isNotEmpty).toList();
    if (incomplete.isNotEmpty) {
      final m = incomplete.first;
      return "Fill in ${prescriptionMissing(m).join(', ')} for ${m['medicine_name'] ?? 'a medicine'} "
          "(tap the pencil).";
    }
    final form = prescriptionFormMissing(
      diagnosis: _diagnosisController.text,
      instructions: _instructionsController.text,
      pathya: _pathyaController.text,
      apathya: _apathyaController.text,
      followUpDate: _followUpText,
      noFollowUp: _noFollowUp,
    );
    if (form.isNotEmpty) return "Fill in ${form.join(', ')}.";
    if (_signatureBytes == null) return "Please provide your signature";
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
    final String? doctorId =
        SharedPreferenceHelper.isUsableDoctorId(widget.doctorId)
            ? widget.doctorId!.trim()
            : SharedPreferenceHelper.doctorIdOrNull();
    if (doctorId == null) {
      _say(prescriptionSubmitErrorMessage(
          Exception("Doctor ID missing. Please re-login once.")));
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
    } on PrescriptionNotConfirmed catch (e) {
      setState(() => _confirmedFingerprint = null);
      _say(e.toString());
    } catch (e) {
      _say(prescriptionSubmitErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
    if (outcome == null || !mounted) return;

    if (outcome.result == RxSendResult.unknown) {
      final again = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Was it sent?"),
          content: const Text(
              "We couldn't confirm whether the last send finished. Sending again "
              "may make a second medicine order and second reminders for the "
              "patient. Check its status first, or send again anyway."),
          actions: [
            TextButton(
                key: const Key('rx-unknown-status'),
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Check status")),
            TextButton(
                key: const Key('rx-unknown-resend'),
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Send again")),
          ],
        ),
      );
      if (!mounted) return;
      if (again == true) return _submitPrescription(resend: true);
    }

    final delivery = RxDelivery.fromJson(outcome.delivery);
    _say(rxSendSummary(outcome.result, delivery),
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
    return showModalBottomSheet<void>(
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
    showModalBottomSheet(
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Prescription for ${widget.patientName}",
            style: Clay.heading(21)),
        surfaceTintColor: Colors.transparent,
        foregroundColor: Clay.deep,
        elevation: 0,
      ),
      body: _isLoading && _patientData == null
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_patientData != null &&
                      _patientData!['latest_astra_fill'] != null)
                    AstraFillCompactWidget(
                        astraFillData: _patientData!['latest_astra_fill']),
                  for (final e in _openSends)
                    Card(
                      key: Key('rx-open-send-${e.prescriptionId}'),
                      color: AyurezeTheme.warning.withValues(alpha: 0.1),
                      child: ListTile(
                        leading: Icon(Icons.hourglass_top_rounded,
                            color: AyurezeTheme.warning),
                        title: Text(
                            "A prescription (${e.prescriptionId}) is still being checked"),
                        subtitle: const Text(
                            "It may have been sent before the app closed. Check its status before sending it again."),
                        trailing: TextButton(
                          onPressed: () => _showDelivery(
                              e.prescriptionId, RxSendResult.checking),
                          child: const Text("Status"),
                        ),
                      ),
                    ),
                  SizedBox(height: 20),
                  TextField(
                    controller: _diagnosisController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: "Diagnosis",
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.medical_services_rounded),
                      helperText: _aiDiagnosis != null &&
                              _diagnosisController.text.trim() ==
                                  _aiDiagnosis!.trim()
                          ? "AI suggestion from the patient's intake: check and edit"
                          : null,
                    ),
                  ),
                  SizedBox(height: 20),
                  Text("Medicines",
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
                              border: Border.all(color: Colors.white, width: 2),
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
                                  child: Text(med['medicine_name'] ?? 'Unknown',
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold))),
                              if (noShopify)
                                Tooltip(
                                  message: "Not available for Auto-Cart",
                                  child: Icon(Icons.warning_amber_rounded,
                                      color: AyurezeTheme.warning, size: 20),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${med['dosage']} | ${((med['frequency'] ?? '').toString().replaceAll('_', ' '))} | ${med['duration_days'] ?? '-'} days",
                              ),
                              if ('${med['route'] ?? ''}${med['anupana'] ?? ''}'
                                  .trim()
                                  .isNotEmpty)
                                Text(
                                    "Route: ${med['route'] ?? '-'} | Anupana: ${med['anupana'] ?? '-'}"),
                              if (med['_ai'] == true)
                                Text(
                                  "AI draft from your dictation: check it (tap the pencil, then Save)",
                                  key: Key('rx-ai-row-$idx'),
                                  style: TextStyle(
                                      color: AyurezeTheme.warning,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              if (prescriptionMissing(med).isNotEmpty)
                                Text(
                                  "Needed: ${prescriptionMissing(med).join(', ')}",
                                  style: TextStyle(
                                      color: AyurezeTheme.danger,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600),
                                ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.edit_rounded,
                                        size: 18,
                                        color: AyurezeTheme.forestDeep),
                                    tooltip: "Edit dosage",
                                    onPressed: () => _editMedicineDetails(idx),
                                  ),
                                  Text("Qty: ",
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
                                  if (med['price'] != null)
                                    Text("₹ ${med['price']}",
                                        style: TextStyle(
                                            color: AyurezeTheme.forestDeep,
                                            fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ],
                          ),
                          trailing: IconButton(
                            icon: Icon(AppIcons.delete,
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
                    label:
                        tr(context, AppString.rx_add_medicine, 'Add medicine'),
                    tone: ClayTone.white,
                    leading: const ClayIcon('capsule', size: 22),
                    expand: true,
                    onPressed: _showSearchSheet,
                  ),
                  SizedBox(height: 24),
                  TextField(
                    key: const Key('rx-instructions'),
                    controller: _instructionsController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: "Instructions for the patient",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    key: const Key('rx-pathya'),
                    controller: _pathyaController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: "Pathya (diet and habits to follow)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  TextField(
                    key: const Key('rx-apathya'),
                    controller: _apathyaController,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      labelText: "Apathya (what to avoid)",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _noFollowUp
                              ? "Follow-up: not needed"
                              : _followUp == null
                                  ? "Follow-up date: not set"
                                  : "Follow-up: $_followUpText",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      TextButton(
                        key: const Key('rx-follow-up'),
                        onPressed: _pickFollowUp,
                        child: const Text("Pick date"),
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    key: const Key('rx-no-follow-up'),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _noFollowUp,
                    title: const Text("No follow-up needed"),
                    onChanged: (v) => setState(() {
                      _noFollowUp = v ?? false;
                      if (_noFollowUp) _followUp = null;
                    }),
                  ),
                  SizedBox(height: 24),
                  Text("Doctor Digital Signature",
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AyurezeTheme.textPrimary)),
                  SizedBox(height: 12),
                  Container(
                    height: 160,
                    width: double.infinity,
                    decoration: AyurezeTheme.panelDecoration(),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: DoctorSignaturePad(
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
                        label: tr(context, AppString.rx_clear_signature,
                            'Clear signature'),
                        tone: ClayTone.white,
                        small: true,
                        icon: Icons.clear_rounded,
                        onPressed: () => setState(() => _signatureBytes = null),
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  ClayButton(
                    label: tr(context, AppString.rx_submit,
                        'Send prescription (PDF + WhatsApp)'),
                    icon: Icons.send_rounded,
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
/// are never prefilled.
List<String> prescriptionMissing(Map med) {
  String v(String k) => '${med[k] ?? ''}'.trim();
  return [
    if (v('medicine_name').isEmpty && v('name').isEmpty) 'medicine',
    if (v('dosage').isEmpty) 'dose',
    if (v('frequency').isEmpty) 'how often',
    if (int.tryParse(v('duration_days')) == null) 'duration',
    if (v('timing').isEmpty) 'before/after food',
    if (v('route').isEmpty) 'route',
    if (v('anupana').isEmpty) 'Anupana',
  ];
}

/// Every line the doctor confirms: exactly what goes to Astra.
List<String> prescriptionReviewLines(Map<String, dynamic> createBody,
    {bool aiDiagnosis = false}) {
  final lines = <String>[
    "Patient: ${createBody['patient_name']}",
    "Diagnosis${aiDiagnosis ? ' (AI suggestion, unchanged)' : ''}: ${createBody['diagnosis']}",
  ];
  final meds = createBody['medicines'] is List ? createBody['medicines'] as List : const [];
  for (var i = 0; i < meds.length; i++) {
    final m = meds[i] as Map;
    lines.add("${i + 1}. ${m['name']}: ${m['dosage']}, "
        "${'${m['frequency'] ?? ''}'.replaceAll('_', ' ')}, ${m['timing'] ?? ''}, "
        "${m['duration_days'] ?? '?'} days. ${m['instructions'] ?? ''}"
            .trim());
  }
  lines.addAll('${createBody['lifestyle_advice'] ?? ''}'
      .split('\n')
      .where((l) => l.trim().isNotEmpty));
  final followUp = '${createBody['follow_up_date'] ?? ''}';
  if (followUp.isNotEmpty) lines.add("Follow-up: $followUp");
  return lines;
}

/// The doctor's final, explicit confirmation of exactly this content.
/// True only when they ticked the review and tapped Confirm and send.
Future<bool?> showPrescriptionReview(BuildContext context,
    {required String patientName,
    required Map<String, dynamic> createBody,
    bool aiDiagnosis = false}) {
  bool ticked = false;
  final lines = prescriptionReviewLines(createBody, aiDiagnosis: aiDiagnosis);
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) => StatefulBuilder(
      builder: (context, setLocal) => AlertDialog(
        title: const Text("Review and confirm"),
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
                  title: Text(
                      "I have reviewed this prescription for $patientName and it is correct"
                      "${aiDiagnosis ? ', including the AI-suggested diagnosis' : ''}."),
                ),
                const Text(
                    "It goes to Astra for the PDF, reminders and order, and the patient is told on WhatsApp. Any change after this needs a new confirmation.",
                    style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              key: const Key('rx-review-cancel'),
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Back to edit")),
          TextButton(
              key: const Key('rx-review-confirm'),
              onPressed: ticked ? () => Navigator.pop(context, true) : null,
              child: const Text("Confirm and send")),
        ],
      ),
    ),
  );
}

class SearchMedicineSheet extends StatefulWidget {
  final Function(Map<String, dynamic>) onSelect;
  const SearchMedicineSheet({Key? key, required this.onSelect})
      : super(key: key);

  @override
  _SearchMedicineSheetState createState() => _SearchMedicineSheetState();
}

class _SearchMedicineSheetState extends State<SearchMedicineSheet> {
  final _searchController = TextEditingController();
  final AstraApiService _astraApiService = AstraApiService();
  List _results = [];
  bool _isLoading = false;
  bool _isSyncing = false;
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadAvailableMedicines();
  }

  Future<void> _loadAvailableMedicines() async {
    setState(() => _isLoading = true);
    try {
      List results = await _astraApiService.getAvailableMedicines();
      if (results.isEmpty) {
        final all = await _astraApiService.getAllShopifyProducts();
        if (all['success'] == true && all['products'] is List) {
          results = List.from(all['products']);
        }
      }
      if (mounted) {
        setState(() => _results = results);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Failed to load medicines")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _syncShopify() async {
    setState(() => _isSyncing = true);
    try {
      await _astraApiService.syncShopifyProducts();
      await _loadAvailableMedicines();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Shopify Sync Complete")));
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Sync failed")));
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.isNotEmpty) {
        _performSearch(query);
      } else {
        _loadAvailableMedicines();
      }
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    try {
      final results = await _astraApiService.searchMedicineProducts(query);
      if (mounted) {
        setState(() => _results = results);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Search failed")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Search Medicines",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              if (_isSyncing)
                SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2))
              else
                TextButton.icon(
                  onPressed: _syncShopify,
                  icon: Icon(Icons.sync_rounded, size: 16),
                  label: Text("Sync Shopify"),
                ),
            ],
          ),
          SizedBox(height: 10),
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: "Type medicine name",
              prefixIcon: Icon(AppIcons.search),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onChanged: _onSearchChanged,
          ),
          SizedBox(height: 10),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _results.length,
                    itemBuilder: (context, index) {
                      final item = _results[index];
                      return ListTile(
                        title: Text(item['medicine_name'] ??
                            item['title'] ??
                            'Unknown'),
                        subtitle: Text("₹ ${item['price'] ?? '0'}"),
                        trailing: Icon(Icons.add_circle_rounded,
                            color: AyurezeTheme.clayGreen),
                        onTap: () => widget.onSelect(item),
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
        if (bytes != null) {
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
