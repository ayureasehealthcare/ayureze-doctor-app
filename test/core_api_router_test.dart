import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/retrofit/apis.dart';
import 'package:doctro/retrofit/core_api_router.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/services/core_flags.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeAdapter implements HttpClientAdapter {
  final List<String> calls = [];
  ResponseBody Function(RequestOptions o) core;
  ResponseBody Function(RequestOptions o) laravel;

  FakeAdapter({required this.core, required this.laravel});

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls.add('${options.method} ${options.uri}');
    return options.uri.host == 'astra.ayureze.in'
        ? core(options)
        : laravel(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody json(Object body, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });

Map<String, Object?> lookups(String who) => {
      'success': true,
      'data': [
        {'id': 1, 'name': 'Panchakarma', 'fullImage': null}
      ],
      'msg': who,
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAdapter adapter;
  late Dio dio;
  var on = true;

  setUp(() {
    on = true;
    CoreApiRouter.reset();
    adapter = FakeAdapter(
        core: (o) => json(lookups('core')),
        laravel: (o) => json(lookups('laravel')));
    dio = Dio(BaseOptions(baseUrl: Apis.baseUrl));
    dio.httpClientAdapter = adapter;
    dio.interceptors.add(CoreApiRouter(dio, enabled: (_) => on));
  });

  test('switched on: the doctor app catalog goes to ayureze-core', () async {
    final t = await RestClient(dio).treatmentRequest();
    expect(t.msg, 'core');
    expect(t.data!.single.name, 'Panchakarma');
    await RestClient(dio).categoryRequest(1);
    await RestClient(dio).expertiseRequest(2);
    await RestClient(dio).hospitalRequest();
    expect(adapter.calls, [
      'GET https://astra.ayureze.in/api/v1/core/treatment',
      'GET https://astra.ayureze.in/api/v1/core/categories/1',
      'GET https://astra.ayureze.in/api/v1/core/expertise/2',
      'GET https://astra.ayureze.in/api/v1/core/hospitals',
    ]);
  });

  test('setting parses from core with the secrets null', () async {
    adapter.core = (o) => json({
          'success': true,
          'data': {
            'currency_symbol': '₹',
            'agora_app_id': 'app',
            'stripe_secret_key': null,
            'paypal_secret_key': null,
            'cod': 1,
            'razor': 1,
          },
          'msg': 'Setting',
        });
    final s = await RestClient(dio).settingRequest();
    expect(s.data!.currencySymbol, '₹');
    expect(s.data!.stripeSecretKey, isNull);
  });

  test('switched off: Laravel, as before', () async {
    on = false;
    expect((await RestClient(dio).treatmentRequest()).msg, 'laravel');
    expect(adapter.calls, ['GET ${Apis.baseUrl}treatment']);
  });

  test('other endpoints stay on Laravel', () async {
    adapter.laravel = (o) => json({'success': true, 'data': [], 'msg': 'l'});
    await RestClient(dio).workinghours();
    expect(adapter.calls.single, 'GET ${Apis.baseUrl}working_hours');
  });

  test('core failing: Laravel answers instead; a 4xx is final', () async {
    adapter.core = (o) => json({'detail': 'down'}, 502);
    expect((await RestClient(dio).hospitalRequest()).msg, 'laravel');
    expect(adapter.calls.last, 'GET ${Apis.baseUrl}hospitals');
    adapter.calls.clear();
    adapter.core = (o) => json({'success': false, 'msg': 'no'}, 403);
    await expectLater(
        RestClient(dio).hospitalRequest(), throwsA(isA<DioException>()));
    expect(adapter.calls.length, 1);
  });

  group('CoreFlags', () {
    final now = DateTime.now();
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      CoreFlags.reset();
    });

    test('off with no answer, on only with master and group', () async {
      expect(CoreFlags.isOn(CoreFlags.catalog, now: now), isFalse);
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {'core_catalog_enabled': true}
              });
      expect(CoreFlags.isOn(CoreFlags.catalog, now: now), isFalse);
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {
                  'core_api_enabled': true,
                  'core_catalog_enabled': true,
                  'swastu_voice_enabled': true,
                }
              });
      expect(CoreFlags.isOn(CoreFlags.catalog, now: now), isTrue);
      expect(CoreApiRouter.groupEnabled(CoreGroup.catalog), isTrue);
    });

    test('kept across starts for 3 days, then off again', () async {
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {
                  'core_api_enabled': true,
                  'core_catalog_enabled': true
                }
              });
      CoreFlags.reset();
      await CoreFlags.load();
      expect(CoreFlags.isOn(CoreFlags.catalog, now: now), isTrue);
      expect(
          CoreFlags.isOn(CoreFlags.catalog,
              now: now.add(const Duration(days: 4))),
          isFalse);
    });

    test('an error or no sign-in keeps what there was', () async {
      await CoreFlags.refresh(force: true, now: now, fetch: () async => null);
      await CoreFlags.refresh(
          force: true, now: now, fetch: () async => throw Exception('x'));
      expect(CoreFlags.isOn(CoreFlags.catalog, now: now), isFalse);
    });
  });
}
