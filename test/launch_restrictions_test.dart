import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/localization/language_model.dart';
import 'package:doctro/services/app_update.dart';
import 'package:doctro/services/supabase_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Gate implements HttpClientAdapter {
  _Gate(this.status, this.body);
  final int status;
  final Object body;
  final List<RequestOptions> asked = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

Dio _dio(_Gate g) =>
    Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = g;

/// Phase R (launch restrictions) in the doctor app: the languages Settings
/// offers come from the gate; private ID proofs / certificates (S3).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Language.serverCodes = null;
    AppUpdate.reset();
    AppUpdate.debugOwnBuild = 22;
  });

  group('R1 languages', () {
    test('never told: every language', () {
      expect(Language.offered().length, Language.languageList().length);
    });

    test('the gate list narrows Settings; the current language stays', () {
      final codes = Language.parseCodes('ta');
      expect(codes, ['en', 'ta']);
      expect(Language.offered(codes: codes).map((l) => l.languageCode),
          ['en', 'ta']);
      expect(
          Language.offered(codes: codes, keep: 'hi')
              .map((l) => l.languageCode),
          ['en', 'ta', 'hi']);
      expect(Language.parseCodes(''), isNull);
      expect(Language.parseCodes(7), isNull);
    });

    test('auth/config carries the list; it is kept for the next start',
        () async {
      final g = _Gate(200, {'min_build': 0, 'app_languages': 'en,ta'});
      await AppUpdate.check(dio: _dio(g));
      expect(Language.serverCodes, ['en', 'ta']);
      // an answer without the list (old gate) keeps the last one
      await AppUpdate.check(dio: _dio(_Gate(200, {'min_build': 0})));
      expect(Language.serverCodes, ['en', 'ta']);
      Language.serverCodes = null;
      await Language.loadServerCodes();
      expect(Language.serverCodes, ['en', 'ta']);
    });
  });

  group('S3 private documents', () {
    const ref = 'https://astra.ayureze.in/api/v1/registry/doctor/document/'
        'fb-uid/id_proof_1700000000000_0123456789abcdef.pdf';

    test('recognises the gate reference, not public links', () {
      expect(SupabaseService.isPrivateDocument(ref), isTrue);
      expect(
          SupabaseService.isPrivateDocument('https://sb.example/storage/v1/'
              'object/public/doctor-profiles/a.jpg'),
          isFalse);
      expect(SupabaseService.isPrivateDocument(null), isFalse);
    });

    test('asks the gate with the sign-in for a short link', () async {
      final g = _Gate(200, {'url': 'https://sb.example/signed?t=1'});
      final s = SupabaseService(dio: _dio(g), token: () async => 'tok');
      expect(await s.documentLink(ref), 'https://sb.example/signed?t=1');
      expect(g.asked.single.path,
          'api/v1/registry/doctor/document/fb-uid/id_proof_1700000000000_0123456789abcdef.pdf');
      expect(g.asked.single.headers['Authorization'], 'Bearer tok');
    });

    test('not theirs, not signed in or not a reference: nothing', () async {
      final s404 =
          SupabaseService(dio: _dio(_Gate(404, {})), token: () async => 'tok');
      expect(await s404.documentLink(ref), isNull);
      final g = _Gate(200, {'url': 'https://x'});
      expect(
          await SupabaseService(dio: _dio(g), token: () async => null)
              .documentLink(ref),
          isNull);
      expect(
          await SupabaseService(dio: _dio(g), token: () async => 'tok')
              .documentLink('https://elsewhere/a.pdf'),
          isNull);
      expect(g.asked, isEmpty);
    });
  });
}
