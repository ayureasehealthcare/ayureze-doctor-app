import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/screens/profile/focus_languages_screen.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:doctro/services/routing_profile_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The gate as the doctor app sees it: GET/PUT api/v1/doctor/routing-profile.
class FakeGate implements HttpClientAdapter {
  final List<(String, String, Object?, String?)> calls = [];
  Map<String, dynamic> profile = {'doctor_id': '7', 'focus_areas': ['skin'], 'languages': ['ta']};
  int status = 200;

  static final config = {
    'sign_off': 'needs medical director sign-off',
    'max_focus': 2,
    'focus_areas': [
      {'key': 'diabetes', 'en': 'Diabetes / sugar', 'ta': 'சர்க்கரை நோய்'},
      {'key': 'joints_pain', 'en': 'Joints and pain', 'ta': 'மூட்டு, வலி'},
      {'key': 'skin', 'en': 'Skin', 'ta': 'தோல்'},
    ],
    'languages': [
      {'key': 'ta', 'en': 'Tamil', 'ta': 'தமிழ்'},
      {'key': 'en', 'en': 'English', 'ta': 'ஆங்கிலம்'},
    ],
  };

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? body, Future<void>? cancel) async {
    final sent = o.data;
    calls.add((o.method, o.path, sent, o.headers['Authorization'] as String?));
    if (status != 200) {
      return ResponseBody.fromString(jsonEncode({'detail': 'Pick focus areas and languages from the list.'}), status,
          headers: {
            Headers.contentTypeHeader: ['application/json']
          });
    }
    if (o.method == 'PUT' && sent is Map) {
      profile = {'doctor_id': '7', 'focus_areas': sent['focus_areas'], 'languages': sent['languages']};
    }
    return ResponseBody.fromString(jsonEncode({'profile': profile, 'config': config}), 200, headers: {
      Headers.contentTypeHeader: ['application/json']
    });
  }

  @override
  void close({bool force = false}) {}
}

RoutingProfileService service(FakeGate gate) =>
    RoutingProfileService(dio: Dio(BaseOptions(baseUrl: 'https://gate.test/'))..httpClientAdapter = gate,
        token: () async => 'doctor-token');

void main() {
  test('off unless the gate says on', () {
    CoreFlags.setForTest({});
    expect(RoutingProfileService.enabled, isFalse);
    CoreFlags.setForTest({CoreFlags.doctorSuggestion: true});
    expect(RoutingProfileService.enabled, isTrue);
    expect(CoreFlags.known, contains('swastu_doctor_suggestion_enabled'));
  });

  test('loads and saves only the keys, as the signed-in doctor, never an id', () async {
    final gate = FakeGate();
    final s = service(gate);
    final p = await s.load();
    expect(p.focusAreas, ['skin']);
    expect(p.focusChoices.map((c) => c.key), ['diabetes', 'joints_pain', 'skin']);
    expect(p.signOff, 'needs medical director sign-off');
    final saved = await s.save(['joints_pain'], ['ta', 'en']);
    expect(saved.languages, ['ta', 'en']);
    final put = gate.calls.last;
    expect(put.$1, 'PUT');
    expect(put.$2, 'api/v1/doctor/routing-profile');
    expect(put.$3, {'focus_areas': ['joints_pain'], 'languages': ['ta', 'en']});
    expect(put.$4, 'Bearer doctor-token');
    gate.status = 422;
    expect(() => s.save(['cancer'], []),
        throwsA(isA<RoutingProfileException>().having((e) => e.message, 'message', contains('from the list'))));
  });

  testWidgets('the doctor ticks focus areas (capped) and languages and saves', (tester) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final gate = FakeGate();
    await tester.pumpWidget(MaterialApp(home: FocusLanguagesScreen(service: service(gate))));
    await tester.pumpAndSettle();
    expect(find.textContaining('The patient always chooses'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-diabetes')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('focus-joints_pain'))); // a third one: over the cap of 2
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('lang-en')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('routing-save')));
    await tester.pumpAndSettle();
    expect(gate.calls.last.$3, {
      'focus_areas': ['diabetes', 'skin'],
      'languages': ['ta', 'en']
    });
    expect(find.text('Saved.'), findsOneWidget);
  });
}
