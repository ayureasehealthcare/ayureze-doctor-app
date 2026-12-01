import 'package:doctro/constant/screen_strings.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class DoctorListScreen extends StatefulWidget {
  const DoctorListScreen({super.key});

  @override
  _DoctorListScreenState createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  List<dynamic> _doctors = [];
  List<dynamic> _filteredDoctors = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    // Placeholder until dedicated API endpoint is finalized.
    setState(() {
      _doctors = [];
      _filteredDoctors = [];
      _isLoading = false;
    });
  }

  void _filterDoctors(String query) {
    setState(() {
      _filteredDoctors = _doctors
          .where((doc) =>
              doc.name!.toLowerCase().contains(query.toLowerCase()) ||
              doc.uniqueId!.toLowerCase().contains(query.toLowerCase()))
          .toList();
    });
  }

  Future<void> _downloadPDF(String id) async {
    final url = "https://ayureze.org/doctor_profile_pdf/$id";
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $url';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = ScreenStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(t(ScreenStrings.drTitle)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              controller: _searchController,
              onChanged: _filterDoctors,
              decoration: InputDecoration(
                hintText: t(ScreenStrings.drSearch),
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    itemCount: _filteredDoctors.length,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemBuilder: (context, index) {
                      final doc = _filteredDoctors[index];
                      return _buildDoctorCard(doc);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDoctorCard(dynamic doc) {
    final t = ScreenStrings.of(context);
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          PersonAvatar(name: doc.name, imageUrl: doc.image, size: 54),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doc.name ?? t(ScreenStrings.drUnknown),
                    style: Clay.text(16, weight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text(doc.uniqueId ?? "ID: ---", style: Clay.label(size: 11.5)),
                const SizedBox(height: 3),
                Text(doc.treatmentName ?? t(ScreenStrings.drGeneral),
                    style: Clay.text(13.5, color: Clay.muted)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'PDF',
            icon: const Icon(Icons.picture_as_pdf_rounded,
                size: 22, color: Clay.deep),
            onPressed: () => _downloadPDF(doc.id.toString()),
          ),
        ],
      ),
    );
  }
}
