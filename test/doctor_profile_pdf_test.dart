import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/services/doctor_profile_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

class _Adapter implements HttpClientAdapter {
  final List<RequestOptions> calls = [];
  ResponseBody Function(RequestOptions o) answer;
  _Adapter(this.answer);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options);
    return answer(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _bytes(List<int> b, [int status = 200]) =>
    ResponseBody.fromBytes(b, status, headers: {
      Headers.contentTypeHeader: ['application/pdf']
    });

void main() {
  final pdf = utf8.encode('%PDF-1.4 profile');

  DoctorProfilePdf make(_Adapter a, {String? token = 'fb-doc'}) {
    final dio = Dio()..httpClientAdapter = a;
    return DoctorProfilePdf(dio: dio, token: () async => token);
  }

  test('downloads from core on the VPS with the doctor\'s sign-in', () async {
    final a = _Adapter((_) => _bytes(pdf));
    final bytes = await make(a).download('83');
    expect(bytes, pdf);
    final o = a.calls.single;
    expect(o.method, 'GET');
    expect(o.uri.toString(),
        'https://astra.ayureze.in/api/v1/core/doctor_profile_pdf/83');
    expect(o.headers['Authorization'], 'Bearer fb-doc');
    expect(o.uri.host, isNot(contains('ayureze.org')));
  });

  test('not signed in, a bad id or a non-PDF answer is refused', () async {
    final a = _Adapter((_) => _bytes(utf8.encode('<html>spam</html>')));
    await expectLater(make(a, token: null).download('83'),
        throwsA(isA<DoctorProfilePdfException>()));
    await expectLater(make(a).download('../x'),
        throwsA(isA<DoctorProfilePdfException>()));
    expect(a.calls, isEmpty);
    await expectLater(
        make(a).download('83'), throwsA(isA<DoctorProfilePdfException>()));
  });

  test('a refusal from core (someone else\'s id) is an error', () async {
    final a = _Adapter((_) => ResponseBody.fromString(
        '{"success":false,"msg":"Not Found"}', 404,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType]
        }));
    await expectLater(make(a).download('84'), throwsA(isA<DioException>()));
  });
}
