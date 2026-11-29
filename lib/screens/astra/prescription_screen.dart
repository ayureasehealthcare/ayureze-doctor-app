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
  }) : super(key: key);

  @override
  _PrescriptionScreenState createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  final _diagnosisController = TextEditingController();
  final AstraApiService _astraApiService = AstraApiService();

  /// Kept for the life of the screen, so a retry reuses the prescription
  /// already created in Astra instead of creating another.
  late final PrescriptionSubmitter _submitter = PrescriptionSubmitter(
    create: _astraApiService.createPrescription,
    execute: _astraApiService.executePrescriptionWorkflow,
    existingPrescriptionId: widget.prescriptionId,
  );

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
    for (final m in widget.initialMedicines ?? const <Map<String, dynamic>>[]) {
      _medicines.add(Map<String, dynamic>.from(m));
    }
    final diagnosis = widget.initialDiagnosis?.trim() ?? '';
    if (diagnosis.isNotEmpty) _diagnosisController.text = diagnosis;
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
              return Column(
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
                ],
              );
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

  Future<void> _submitPrescription() async {
    if (_medicines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Please add at least one medicine")));
      return;
    }

    final incomplete =
        _medicines.where((m) => prescriptionMissing(m).isNotEmpty).toList();
    if (incomplete.isNotEmpty) {
      final m = incomplete.first;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              "Fill in ${prescriptionMissing(m).join(', ')} for ${m['medicine_name'] ?? 'a medicine'} "
              "(tap the pencil).")));
      return;
    }

    if (_signatureBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Please provide your signature")));
      return;
    }

    setState(() => _isLoading = true);
    try {
      // "0" / "N_A" / empty are placeholders, never a real doctor id.
      final String? doctorId =
          SharedPreferenceHelper.isUsableDoctorId(widget.doctorId)
              ? widget.doctorId!.trim()
              : SharedPreferenceHelper.doctorIdOrNull();
      if (doctorId == null) {
        throw Exception("Doctor ID missing. Please re-login once.");
      }

      bool allHaveShopify = _medicines.every((m) =>
          m['shopify_variant_id'] != null &&
          m['shopify_variant_id'].toString().isNotEmpty);
      const lifestyleAdvice = "Rest and hydration";

      // Astra needs the prescription to exist before the workflow runs:
      // create it, then run the workflow on the id Astra returns.
      final createBody = buildCreatePrescriptionBody(
        patientId: widget.patientId,
        patientName: widget.patientName,
        patientPhone: widget.patientPhone,
        doctorId: doctorId,
        appointmentId: widget.appointmentId,
        diagnosis: _diagnosisController.text,
        medicines: _medicines,
        lifestyleAdvice: lifestyleAdvice,
      );
      final workflowBody = {
        "doctor_id": doctorId,
        "patient_id": widget.patientId,
        "patient_name": widget.patientName,
        "patient_phone": widget.patientPhone,
        "diagnosis": _diagnosisController.text,
        "medicines": _medicines,
        "lifestyle_advice": lifestyleAdvice,
        "auto_process": true,
        "create_shopify_cart": allHaveShopify,
        "signature_image": base64Encode(_signatureBytes!),
      };

      await _submitter.submit(
          createBody: createBody, workflowBody: workflowBody);

      if (!mounted) return;

      String msg = "Prescription Sent via WhatsApp!";
      if (allHaveShopify) {
        msg += " & Shopify Cart Created!";
      } else {
        msg += "\n(Note: Some items were not in stock, Shopify cart skipped)";
      }

      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor:
            allHaveShopify ? AyurezeTheme.forestDeep : AyurezeTheme.warning,
        duration: Duration(seconds: 4),
      ));

      // The patient page offers a care plan from what was just sent.
      Navigator.pop(
          context,
          PrescriptionSent(
              prescriptionId: _submitter.prescriptionId,
              medicines: [
                for (final m in _medicines) Map<String, dynamic>.from(m)
              ],
              aiPlanNote: widget.aiPlanNote ?? ''));
    } catch (e) {
      final String message = prescriptionSubmitErrorMessage(e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
                  SizedBox(height: 20),
                  TextField(
                    controller: _diagnosisController,
                    decoration: InputDecoration(
                      labelText: "Diagnosis",
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.medical_services_rounded),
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
                  SizedBox(height: 32),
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
                    onPressed: _isLoading ? null : _submitPrescription,
                  ),
                ],
              ),
            ),
    );
  }
}

/// What a prescription row still lacks before it can be sent: a dictated
/// item carries only what the doctor said.
List<String> prescriptionMissing(Map med) {
  String v(String k) => '${med[k] ?? ''}'.trim();
  return [
    if (v('dosage').isEmpty) 'dose',
    if (v('frequency').isEmpty) 'how often',
    if (int.tryParse(v('duration_days')) == null) 'duration',
    if (v('timing').isEmpty) 'before/after food',
  ];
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
