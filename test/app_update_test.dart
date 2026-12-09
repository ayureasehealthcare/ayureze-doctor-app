import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/screens/update_required_screen.dart';
import 'package:doctro/services/app_update.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Gate implements HttpClientAdapter {
  final List<Uri> calls = [];
  ResponseBody Function() answer;
  _Gate(this.answer);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add(options.uri);
    return answer();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object body, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });

Dio _dio(_Gate g) =>
    Dio(BaseOptions(baseUrl: Apis.astraBaseUrl))..httpClientAdapter = g;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppUpdate.reset();
    AppUpdate.debugOwnBuild = 21;
  });
  tearDown(AppUpdate.reset);

  group('isBelow', () {
    test('only a known, older build must update', () {
      expect(AppUpdate.isBelow(20, 21), isTrue);
      expect(AppUpdate.isBelow(21, 21), isFalse);
      expect(AppUpdate.isBelow(22, 21), isFalse);
      expect(AppUpdate.isBelow(20, 0), isFalse, reason: '0 = any build');
      expect(AppUpdate.isBelow(20, null), isFalse);
      expect(AppUpdate.isBelow(null, 21), isFalse, reason: 'unknown own build');
      expect(AppUpdate.isBelow(0, 21), isFalse);
    });
  });

  group('check', () {
    test('asks auth/config as the doctor app', () async {
      final g = _Gate(() => _json({'core_auth': false, 'min_build': 0}));
      await AppUpdate.check(dio: _dio(g));
      expect(g.calls.single.path, endsWith('/api/v1/core/auth/config'));
      expect(g.calls.single.queryParameters['app'], 'doctor');
    });

    test('min_build above this build -> required', () async {
      final g = _Gate(() => _json({'core_auth': false, 'min_build': 22}));
      expect(await AppUpdate.check(dio: _dio(g)), isTrue);
      expect(AppUpdate.required.value, isTrue);
    });

    test('min_build at or below this build, or 0 -> not required', () async {
      for (final m in [0, 20, 21]) {
        AppUpdate.required.value = true;
        final g = _Gate(() => _json({'core_auth': false, 'min_build': m}));
        expect(await AppUpdate.check(dio: _dio(g)), isFalse, reason: 'min $m');
      }
    });

    test('an old gate without min_build never blocks', () async {
      final g = _Gate(() => _json({'core_auth': true}));
      expect(await AppUpdate.check(dio: _dio(g)), isFalse);
    });

    test('network or server errors keep the last answer (fail open)',
        () async {
      final g = _Gate(() => _json({'detail': 'x'}, 503));
      expect(await AppUpdate.check(dio: _dio(g)), isFalse);
      AppUpdate.required.value = true;
      expect(await AppUpdate.check(dio: _dio(g)), isTrue,
          reason: 'a blip does not unblock either');
    });

    test('update_url only taken when https', () async {
      var g = _Gate(() => _json(
          {'min_build': 22, 'update_url': 'http://evil.example/app.apk'}));
      await AppUpdate.check(dio: _dio(g));
      expect(AppUpdate.updateUrl, AppUpdate.defaultUpdateUrl);
      g = _Gate(() => _json(
          {'min_build': 22, 'update_url': 'https://ayureze.in/doctor-app'}));
      await AppUpdate.check(dio: _dio(g));
      expect(AppUpdate.updateUrl, 'https://ayureze.in/doctor-app');
    });
  });

  group('screen', () {
    testWidgets('shows the update text, download and check-again buttons',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        builder: (context, child) => Stack(children: [
          if (child != null) child,
          Positioned.fill(
            child: Overlay(initialEntries: [
              OverlayEntry(builder: (_) => const UpdateRequiredScreen()),
            ]),
          ),
        ]),
        home: const Scaffold(body: Text('home')),
      ));
      expect(find.text('Update required'), findsOneWidget);
      expect(find.byKey(const Key('update_required_download')), findsOneWidget);
      expect(find.byKey(const Key('update_required_retry')), findsOneWidget);
    });
  });

  test('every language file has the update texts', () {
    const keys = [
      'update_required_title',
      'update_required_body',
      'update_required_button',
      'update_required_retry',
      'update_required_open_failed',
    ];
    for (final f in Directory('lib/localization/language')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))) {
      final raw = f.readAsStringSync().replaceFirst('﻿', '');
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      for (final k in keys) {
        expect((map[k] as String?)?.isNotEmpty, isTrue, reason: '${f.path} $k');
      }
    }
  });
}
