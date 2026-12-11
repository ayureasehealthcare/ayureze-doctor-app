import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
/// server copies new doctors from AyurEze's database).
///
/// Files (live photo, signature, certificate, ID proof) go through the gate
/// too (`POST api/v1/registry/doctor/upload`, multipart `kind` + one file):
/// the gate picks the path from the sign-in, checks the type and size,
/// uploads with the server's key and answers a URL. The app never uploads
/// with the anon key. Photos and signatures go to the public
/// `doctor-profiles` bucket (patients see them); certificates and ID proofs
/// (S3, 2026-12-11) go to a private bucket and the URL is a gate reference
/// ([isPrivateDocument]) that opens only for this doctor through
/// [documentLink], a link that lasts a few minutes.
class SupabaseService {
  SupabaseService({Dio? dio, GateTokenGetter? token})
      : _dio = dio,
        _token = token ?? gateToken;

  final Dio? _dio;
  final GateTokenGetter _token;

  static const profilePath = 'api/v1/registry/doctor';
  static const verificationPath = 'api/v1/registry/doctor/verification';
  static const codePath = 'api/v1/registry/doctor/code';
  static const uploadPath = 'api/v1/registry/doctor/upload';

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
  Future<bool> _send(
      String method, String path, Map<String, dynamic> body) async {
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

  /// Upload captured live photo (through the gate).
  Future<String?> uploadProfilePhoto(File photoFile) async =>
      _upload(await photoFile.readAsBytes(), DoctorUploadKind.photo,
          name: photoFile.path);

  /// Upload a certificate or ID proof image (through the gate).
  Future<String?> uploadDocument(File file, DoctorUploadKind kind) async =>
      _upload(await file.readAsBytes(), kind, name: file.path);

  /// Upload cleaned signature PNG (through the gate). Null when it couldn't
  /// be saved (never throws).
  Future<String?> uploadSignature(Uint8List signatureBytes) async {
    try {
      return await _upload(signatureBytes, DoctorUploadKind.signature,
          name: 'signature.png');
    } catch (e) {
      debugPrint('Signature upload error: $e');
      return null;
    }
  }

  /// Sends one file to the gate, which stores it under the signed-in
  /// doctor's own folder (it picks the path; the app sends none) and answers
  /// its public URL. Null without a sign-in (nothing is sent); throws when
  /// the gate refuses or can't be reached.
  Future<String?> _upload(Uint8List bytes, DoctorUploadKind kind,
      {String name = 'file'}) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      debugPrint('Doctor file not uploaded: not signed in yet');
      return null;
    }
    final dio = _dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
    final file = name.split('/').last;
    final Response<dynamic> res;
    try {
      res = await dio.post<dynamic>(uploadPath,
          data: FormData.fromMap({
            'kind': kind.wire,
            'file': MultipartFile.fromBytes(bytes,
                filename: file.isEmpty ? 'file' : file),
          }),
          options: Options(
              headers: {'Authorization': 'Bearer $token'},
              validateStatus: (_) => true));
    } catch (e) {
      throw Exception('Upload failed: $e');
    }
    final data = res.data;
    final url = data is Map ? data['url'] : null;
    if ((res.statusCode == 200 || res.statusCode == 201) &&
        url is String &&
        url.startsWith('https://')) {
      return url;
    }
    final detail = data is Map ? data['detail'] : null;
    throw Exception(
        'Upload failed (${res.statusCode})${detail is String ? ': $detail' : ''}');
  }

  static const documentPath = 'api/v1/registry/doctor/document/';

  /// Whether [url] is the gate's reference to a private certificate or ID
  /// proof (not a public file link).
  static bool isPrivateDocument(String? url) =>
      url != null &&
      url.startsWith('https://') &&
      url.contains('/$documentPath');

  /// A short-lived link to this doctor's own private document [ref], or
  /// null (not signed in, not theirs, offline). Never throws.
  Future<String?> documentLink(String ref) async {
    if (!isPrivateDocument(ref)) return null;
    final token = await _token();
    if (token == null || token.isEmpty) return null;
    try {
      final path = ref.substring(ref.indexOf('/$documentPath') + 1);
      final dio = _dio ?? Dio(BaseOptions(baseUrl: Apis.astraBaseUrl));
      final res = await dio.get<dynamic>(path,
          options: Options(
              headers: {'Authorization': 'Bearer $token'},
              validateStatus: (_) => true));
      final data = res.data;
      final url = data is Map ? data['url'] : null;
      return res.statusCode == 200 &&
              url is String &&
              url.startsWith('https://')
          ? url
          : null;
    } catch (e) {
      debugPrint('Document link not fetched: $e');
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

/// What a doctor file is, as the gate's upload route names it.
enum DoctorUploadKind {
  photo('photo'),
  signature('signature'),
  certificate('certificate'),
  idProof('id_proof');

  const DoctorUploadKind(this.wire);
  final String wire;
}
