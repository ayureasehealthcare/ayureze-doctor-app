import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../retrofit/core_api_router.dart';
import 'gate_token.dart';

class DoctorProfilePdfException implements Exception {
  final String message;
  const DoctorProfilePdfException(this.message);
  @override
  String toString() => message;
}

/// The doctor's profile PDF from ayureze-core (`GET doctor_profile_pdf/{id}`
/// through the gate; the doctor's own id only), downloaded with the doctor's
/// sign-in. Replaces opening Laravel's ayureze.org page in a browser, which
/// could not carry the sign-in.
class DoctorProfilePdf {
  DoctorProfilePdf({Dio? dio, Future<String?> Function()? token})
      : _dio = dio ?? Dio(),
        _token = token ?? gateToken;

  final Dio _dio;
  final Future<String?> Function() _token;

  static String url(String id) =>
      '${CoreApiRouter.coreBase}doctor_profile_pdf/$id';

  /// The PDF's bytes. Throws [DoctorProfilePdfException] when the id is not
  /// a number, nobody is signed in or the answer is not a PDF; a refusal
  /// (404 for someone else's or a missing PDF) comes as a DioException.
  Future<Uint8List> download(String id) async {
    if (!RegExp(r'^\d{1,18}$').hasMatch(id)) {
      throw const DoctorProfilePdfException('Unknown doctor');
    }
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const DoctorProfilePdfException('Please sign in again');
    }
    final r = await _dio.get<List<int>>(
      url(id),
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: false,
        receiveTimeout: const Duration(seconds: 60),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/pdf',
        },
      ),
    );
    final bytes = Uint8List.fromList(r.data ?? const <int>[]);
    if (bytes.length < 5 || String.fromCharCodes(bytes.sublist(0, 5)) != '%PDF-') {
      throw const DoctorProfilePdfException('The profile PDF is not available');
    }
    return bytes;
  }

  /// Downloads the PDF into the app's temporary folder and returns the file.
  Future<File> downloadToFile(String id) async {
    final bytes = await download(id);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/doctor_profile_$id.pdf');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
