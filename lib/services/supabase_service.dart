import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../retrofit/apis.dart';
import 'gate_token.dart';

typedef GateTokenGetter = Future<String?> Function();

/// The doctor's Astra (Supabase) profile.
///
/// Table writes (`doctors`, `doctor_verification_logs`) go through the gate
/// (`PUT api/v1/registry/doctor`, `POST api/v1/registry/doctor/verification`):
/// it checks the doctor's sign-in, that the row is theirs and which columns
/// may change, and writes with the server's key. The app never writes those
/// tables with the public anon key. Without a sign-in nothing is written (the
/// server copies new doctors from AyurEze's database). File uploads to the
/// `doctor-profiles` bucket still use the anon key (see
/// docs/backend/sql/2026-12-08_interlink.sql in the patient repository).
class SupabaseService {
  SupabaseService({Dio? dio, GateTokenGetter? token})
      : _dio = dio,
        _token = token ?? gateToken;

  final Dio? _dio;
  final GateTokenGetter _token;

  static const profilePath = 'api/v1/registry/doctor';
  static const verificationPath = 'api/v1/registry/doctor/verification';
  static const codePath = 'api/v1/registry/doctor/code';

  SupabaseClient get _client {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception(
          "Supabase is not initialized. Configure SUPABASE_URL and SUPABASE_ANON_KEY.");
    }
  }

  /// Generate a unique Doctor ID
  String generateDoctorID() {
    final year = DateTime.now().year;
    final randomPart = const Uuid().v4().substring(0, 4).toUpperCase();
    return 'DOC-$year-$randomPart';
  }

  /// A new doctor id issued by the gate (bound to this sign-in; only such an
  /// id can create a new Astra profile). Without the gate (not signed in,
  /// offline) a local id is used: registration goes on, and the server copies
  /// the doctor to Astra from AyurEze's database instead.
  Future<String> newDoctorId() async {
    final token = await _token();
    if (token != null && token.isNotEmpty) {
      try {
        final dio = _dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
        final res = await dio.post<dynamic>(codePath,
            options: Options(
                headers: {'Authorization': 'Bearer $token'},
                validateStatus: (_) => true));
        final data = res.data;
        final id = data is Map ? data['unique_id'] : null;
        if (res.statusCode == 200 && id is String && id.startsWith('DOC-')) {
          return id;
        }
      } catch (e) {
        debugPrint('Doctor id not issued by the gate: $e');
      }
    }
    return generateDoctorID();
  }

  /// Sends one write to the gate. True when saved; never throws (a failed
  /// copy must not stop registration).
  Future<bool> _send(String method, String path, Map<String, dynamic> body) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      debugPrint('Doctor profile not saved to Astra: not signed in yet');
      return false;
    }
    try {
      final dio = _dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
      final res = await dio.request<dynamic>(path,
          data: body,
          options: Options(
              method: method,
              headers: {'Authorization': 'Bearer $token'},
              validateStatus: (_) => true));
      final ok = (res.statusCode ?? 0) >= 200 && (res.statusCode ?? 0) < 300;
      if (!ok) debugPrint('Doctor profile not saved: ${res.statusCode}');
      return ok;
    } catch (e) {
      debugPrint('Doctor profile not saved: $e');
      return false;
    }
  }

  /// Store doctor registration data in Astra (through the gate). Face
  /// verification is never sent: only the server may set it.
  Future<bool> saveDoctorProfile({
    required String doctorId,
    required String name,
    required String email,
    required String phone,
    required String gender,
    required String dob,
    required String? photoUrl,
  }) {
    return _send('PUT', profilePath, {
      'unique_id': doctorId,
      'name': name,
      'email': email,
      'phone': phone,
      'gender': gender,
      'dob': dob,
      'photo_url': (photoUrl == null || photoUrl.isEmpty) ? null : photoUrl,
    });
  }

  /// Upload captured live photo to Supabase Storage
  Future<String?> uploadProfilePhoto(File photoFile, String doctorId) async {
    try {
      final fileName =
          '$doctorId/profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path =
          await _client.storage.from('doctor-profiles').upload(fileName, photoFile);

      if (path.isNotEmpty) {
        return _client.storage.from('doctor-profiles').getPublicUrl(fileName);
      }
      return null;
    } catch (e) {
      throw Exception("Supabase Storage Error: $e");
    }
  }

  /// Upload cleaned signature PNG to Supabase Storage
  Future<String?> uploadSignature(Uint8List signatureBytes, String doctorId) async {
    try {
      final fileName =
          '$doctorId/signature_${DateTime.now().millisecondsSinceEpoch}.png';
      await _client.storage.from('doctor-profiles').uploadBinary(
          fileName, signatureBytes,
          fileOptions: const FileOptions(contentType: 'image/png'));
      return _client.storage.from('doctor-profiles').getPublicUrl(fileName);
    } catch (e) {
      debugPrint("Supabase Signature Upload Error: $e");
      return null;
    }
  }

  /// Update the signature URL in the doctor's record (through the gate).
  Future<bool> updateSignatureUrl(String doctorId, String signatureUrl) {
    return _send('PUT', profilePath,
        {'unique_id': doctorId, 'signature_url': signatureUrl});
  }

  /// Log document verification metadata (through the gate).
  Future<bool> logVerificationDocument({
    required String doctorId,
    required String docType,
    required String docNumber,
    required String wasabiUrl,
  }) {
    return _send('POST', verificationPath, {
      'doctor_unique_id': doctorId,
      'document_type': docType,
      'document_number': docNumber,
      'wasabi_url': wasabiUrl,
    });
  }
}
