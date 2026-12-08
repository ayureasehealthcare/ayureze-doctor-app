import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/helpers/account_deletion.dart';
import 'package:doctro/services/supabase_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers each request with [status] and keeps what was asked.
class FakeGate implements HttpClientAdapter {
  FakeGate([this.status = 200, this.body = const {'saved': true}]);
  final int status;
  final Object body;
  final List<RequestOptions> asked = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    asked.add(options);
    return ResponseBody.fromString(jsonEncode(body), status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        });
  }

  @override
  void close({bool force = false}) {}
}

Dio dioWith(FakeGate gate) =>
    Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate;

void main() {
  group('Supabase doctor writes go through the gate', () {
    test('profile: PUT to the registry with the sign-in, allowlisted fields only',
        () async {
      final gate = FakeGate();
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      final ok = await s.saveDoctorProfile(
          doctorId: 'DOC-2026-AB12',
          name: 'Dr Mani',
          email: 'm@x.in',
          phone: '+919123456780',
          gender: 'female',
          dob: '1980-01-02',
          photoUrl: '');
      expect(ok, isTrue);
      final r = gate.asked.single;
      expect(r.method, 'PUT');
      expect(r.path, SupabaseService.profilePath);
      expect(r.headers['Authorization'], 'Bearer tok');
      expect((r.data as Map).keys.toSet(), {
        'unique_id', 'name', 'email', 'phone', 'gender', 'dob', 'photo_url'
      });
      expect(r.data['photo_url'], isNull);
      // face verification is server-side only, never sent by the app
      expect((r.data as Map).containsKey('is_face_verified'), isFalse);
    });

    test('a new doctor id comes from the gate, bound to the sign-in', () async {
      final gate = FakeGate(200, {'unique_id': 'DOC-0123456789ABCDEF'});
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      expect(await s.newDoctorId(), 'DOC-0123456789ABCDEF');
      expect(gate.asked.single.path, SupabaseService.codePath);
      expect(gate.asked.single.method, 'POST');
      final off = SupabaseService(dio: dioWith(FakeGate(503)), token: () async => 'tok');
      expect(await off.newDoctorId(), startsWith('DOC-'));
      final none = SupabaseService(dio: dioWith(gate), token: () async => null);
      expect(await none.newDoctorId(), startsWith('DOC-'));
      expect(gate.asked.length, 1);
    });

    test('no sign-in: nothing is sent and nothing throws', () async {
      final gate = FakeGate();
      final s = SupabaseService(dio: dioWith(gate), token: () async => null);
      expect(await s.updateSignatureUrl('DOC-1', 'https://x/s.png'), isFalse);
      expect(gate.asked, isEmpty);
    });

    test('a refusal is reported, not thrown', () async {
      final gate = FakeGate(403);
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      expect(
          await s.logVerificationDocument(
              doctorId: 'DOC-1',
              docType: 'registration',
              docNumber: 'TN-1',
              wasabiUrl: 'https://s3/x'),
          isFalse);
      expect(gate.asked.single.path, SupabaseService.verificationPath);
      expect(gate.asked.single.method, 'POST');
    });

    test('the service has no direct table writes with the anon key', () {
      final src = File('lib/services/supabase_service.dart').readAsStringSync();
      expect(src.contains(".from('doctors')"), isFalse);
      expect(src.contains(".from('doctor_verification_logs')"), isFalse);
    });
  });

  group('Doctor file uploads go through the gate', () {
    const url =
        'https://sb.example/storage/v1/object/public/doctor-profiles/fb-u/photo_1_ab.jpg';

    test('photo: multipart kind + one file with the sign-in, no path sent',
        () async {
      final gate = FakeGate(201, {'url': url, 'path': 'fb-u/photo_1_ab.jpg'});
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      final dir = Directory.systemTemp.createTempSync('upl');
      final f = File('${dir.path}/live.jpg')
        ..writeAsBytesSync([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
      expect(await s.uploadProfilePhoto(f), url);
      final r = gate.asked.single;
      expect(r.method, 'POST');
      expect(r.path, SupabaseService.uploadPath);
      expect(r.headers['Authorization'], 'Bearer tok');
      final form = r.data as FormData;
      expect(Map.fromEntries(form.fields), {'kind': 'photo'});
      expect(form.files.single.key, 'file');
      expect(form.files.single.value.filename, 'live.jpg');
      expect(form.files.single.value.length, 7);
      dir.deleteSync(recursive: true);
    });

    test('documents and signatures name their kind', () async {
      final gate = FakeGate(201, {'url': url});
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      final dir = Directory.systemTemp.createTempSync('upl');
      final f = File('${dir.path}/c.png')..writeAsBytesSync([1, 2]);
      await s.uploadDocument(f, DoctorUploadKind.certificate);
      await s.uploadDocument(f, DoctorUploadKind.idProof);
      expect(await s.uploadSignature(Uint8List.fromList([1, 2])), url);
      expect(
          gate.asked
              .map((r) => Map.fromEntries((r.data as FormData).fields)['kind'])
              .toList(),
          ['certificate', 'id_proof', 'signature']);
      dir.deleteSync(recursive: true);
    });

    test('no sign-in: nothing is sent', () async {
      final gate = FakeGate(201, {'url': url});
      final s = SupabaseService(dio: dioWith(gate), token: () async => null);
      expect(await s.uploadSignature(Uint8List.fromList([1])), isNull);
      expect(gate.asked, isEmpty);
    });

    test('a refusal: photo/document throw (as before), signature is null',
        () async {
      final gate = FakeGate(415, {'detail': 'Only JPEG, PNG or WebP'});
      final s = SupabaseService(dio: dioWith(gate), token: () async => 'tok');
      final dir = Directory.systemTemp.createTempSync('upl');
      final f = File('${dir.path}/x.jpg')..writeAsBytesSync([1]);
      await expectLater(s.uploadProfilePhoto(f), throwsException);
      await expectLater(
          s.uploadDocument(f, DoctorUploadKind.idProof), throwsException);
      expect(await s.uploadSignature(Uint8List.fromList([1])), isNull);
      // a 2xx without an https URL is not a saved file either
      final odd = SupabaseService(
          dio: dioWith(FakeGate(201, {'url': 'http://x'})),
          token: () async => 'tok');
      await expectLater(odd.uploadProfilePhoto(f), throwsException);
      dir.deleteSync(recursive: true);
    });

    test('no anon-key storage upload is left in the app', () {
      final hits = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))
          .where((f) {
        final src = f.readAsStringSync();
        return src.contains('storage.from(') ||
            src.contains('getPublicUrl(') ||
            src.contains('uploadBinary(');
      }).map((f) => f.path);
      expect(hits, isEmpty);
    });
  });

  group('Doctor deletion request', () {
    test('filed with the gate as a doctor erasure with the exact word',
        () async {
      final gate = FakeGate(201);
      final r = await DoctorAccountDeletion.fileWithGate('tok',
          dio: dioWith(gate));
      expect(r, DeletionRequestResult.filed);
      expect(gate.asked.single.path, DoctorAccountDeletion.requestPath);
      expect(gate.asked.single.data, {'confirm': 'DELETE', 'kind': 'doctor'});
    });

    test('falls back (email) without a sign-in or when the gate refuses',
        () async {
      expect(await DoctorAccountDeletion.fileWithGate(null),
          DeletionRequestResult.unavailable);
      final gate = FakeGate(503);
      expect(await DoctorAccountDeletion.fileWithGate('tok', dio: dioWith(gate)),
          DeletionRequestResult.unavailable);
    });
  });
}
