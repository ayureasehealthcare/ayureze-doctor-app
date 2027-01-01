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
    await RestClient(dio).addPrescriptionRequest({'appointment_id': 1});
    expect(adapter.calls.single, 'POST ${Apis.baseUrl}add_prescription');
  });

  group('G2/D2 profile', () {
    void only(Set<CoreGroup> groups) {
      dio.interceptors
        ..clear()
        ..add(CoreApiRouter(dio, enabled: groups.contains));
    }

    test(
        'profile group on: the doctor profile, hours and notifications go to core',
        () async {
      only({CoreGroup.profile});
      adapter.core = (o) => json({
            'success': true,
            'data': {
              'id': 8,
              'user_id': 25,
              'name': 'Dr Near',
              'hospital_id': '5',
              'appointment_fees': '600',
              'status': 1,
              'patient_vcall': 0,
              'email': 'dn@x',
              'agora_token': '',
              'channel_name': '',
              'fullImage': 'https://x/d8.png'
            },
            'msg': 'login doctor details'
          });
      final p = await RestClient(dio).doctorProfile();
      expect(p.data!.id, 8);
      expect(p.data!.appointmentFees, '600');
      adapter.core = (o) => json({
            'success': true,
            'data': [
              {
                'id': 155,
                'doctor_id': 8,
                'day_index': 'Sunday',
                'period_list':
                    '[{"start_time":"08:00 am","end_time":"08:00 pm"}]',
                'status': 1
              }
            ],
            'msg': 'Doctor Timming'
          });
      final w = await RestClient(dio).workinghours();
      expect(w.data!.single.periodList, contains('08:00 am'));
      adapter.core = (o) => json({
            'success': true,
            'data': [
              {
                'id': 3,
                'user_id': 1,
                'doctor_id': 8,
                'title': 'New visit',
                'message': 'x',
                'user_type': 'doctor',
                'user': {
                  'id': 1,
                  'name': 'Asha',
                  'image': 'a.png',
                  'fullImage': 'https://x/a.png'
                }
              }
            ]
          });
      final n = await RestClient(dio).notifications();
      expect(n.data!.single.user!.name, 'Asha');
      expect(adapter.calls, [
        'GET https://astra.ayureze.in/api/v1/core/doctor_profile',
        'GET https://astra.ayureze.in/api/v1/core/working_hours',
        'GET https://astra.ayureze.in/api/v1/core/notification',
      ]);
      // the catalog group is still off here
      await RestClient(dio).treatmentRequest();
      expect(adapter.calls.last, 'GET ${Apis.baseUrl}treatment');
    });

    test('form-encoded app: writes go to core as JSON, Laravel retry as form',
        () async {
      dio.options.headers['Content-Type'] =
          'application/x-www-form-urlencoded';
      String? coreType, laravelType;
      adapter.core = (o) {
        coreType = o.contentType;
        return json({'success': true, 'msg': 'Timming updated'});
      };
      final r = await RestClient(dio).updateTimingRequest({
        'id': '7',
        'period_list': [
          {'start_time': '10:00 am', 'end_time': '11:30 am'}
        ],
        'status': 1
      });
      expect(r.msg, 'Timming updated');
      expect(coreType, startsWith('application/json'));
      adapter.calls.clear();
      adapter.core = (o) => throw DioException.connectionError(
          requestOptions: o, reason: 'no route');
      adapter.laravel = (o) {
        laravelType = o.contentType;
        return json({'success': true, 'msg': 'l'});
      };
      await RestClient(dio).updatePatientVcallRequest({'patient_vcall': 1});
      expect(laravelType, 'application/x-www-form-urlencoded');
    });

    test('profile group off: Laravel', () async {
      only({CoreGroup.catalog});
      adapter.laravel = (o) => json({'success': true, 'msg': 'l'});
      await RestClient(dio)
          .updateTimingRequest({'id': '1', 'period_list': [], 'status': 1});
      expect(adapter.calls.single, 'POST ${Apis.baseUrl}update_time');
    });

    test(
        'writes: no repeat on Laravel once core was reached; repeat if never sent',
        () async {
      adapter.core = (o) => json({'detail': 'down'}, 502);
      await expectLater(RestClient(dio).updateProfile({'name': 'D'}),
          throwsA(isA<DioException>()));
      expect(adapter.calls,
          ['POST https://astra.ayureze.in/api/v1/core/update_doctor']);
      adapter.calls.clear();
      adapter.core = (o) => throw DioException.connectionError(
          requestOptions: o, reason: 'no route');
      adapter.laravel = (o) => json({'success': true, 'msg': 'l'});
      final r =
          await RestClient(dio).updatePatientVcallRequest({'patient_vcall': 1});
      expect(r.msg, 'l');
      expect(adapter.calls.last, 'POST ${Apis.baseUrl}updatePatientVcall');
    });

    test('another doctor\'s hours: core\'s 404 is final', () async {
      adapter.core = (o) =>
          json({'success': false, 'msg': 'Working hours not found'}, 404);
      await expectLater(
          RestClient(dio).updateTimingRequest(
              {'id': '200', 'period_list': [], 'status': 1}),
          throwsA(isA<DioException>()));
      expect(adapter.calls.length, 1);
    });

    test('reads fall back on 5xx', () async {
      adapter.core = (o) => json({'detail': 'down'}, 504);
      adapter.laravel = (o) => json({'success': true, 'data': [], 'msg': 'l'});
      final w = await RestClient(dio).workinghours();
      expect(w.msg, 'l');
    });

    test('route table', () {
      Uri u(String p) => Uri.parse('${Apis.baseUrl}$p');
      for (final p in ['doctor_profile', 'working_hours', 'notification']) {
        expect(CoreApiRouter.routeFor('GET', u(p))?.readOnly, isTrue,
            reason: p);
      }
      for (final p in [
        'update_doctor',
        'doctor_update_image',
        'updatePatientVcall',
        'update_time'
      ]) {
        expect(CoreApiRouter.routeFor('POST', u(p))?.readOnly, isFalse,
            reason: p);
        expect(CoreApiRouter.routeFor('POST', u(p))?.group, CoreGroup.profile);
      }
    });
  });

  group('G3/D3 visits and video', () {
    Uri u(String p) => Uri.parse('${Apis.baseUrl}$p');

    test('route table', () {
      for (final (m, p, g, ro) in [
        ('GET', 'doctor_appointment', CoreGroup.bookings, true),
        ('GET', 'appointment_details/52', CoreGroup.bookings, true),
        ('GET', 'appointment_history', CoreGroup.bookings, true),
        ('POST', 'status_change', CoreGroup.bookings, false),
        ('GET', 'cancel_appointment', CoreGroup.bookings, true),
        ('GET', 'doctor_review', CoreGroup.bookings, true),
        ('POST', 'generateDoctorAgoraToken', CoreGroup.video, false),
        ('POST', 'add_call_history', CoreGroup.video, false),
        ('GET', 'video_call_history', CoreGroup.video, true),
      ]) {
        final r = CoreApiRouter.routeFor(m, u(p));
        expect(r?.group, g, reason: p);
        expect(r!.readOnly, ro, reason: p);
      }
      expect(CoreApiRouter.routeFor('GET', u('appointment_details/x')), isNull);
    });

    test('bookings on: visit lists parse from core, status change goes there',
        () async {
      adapter.core = (o) => json({
            'success': true,
            'data': {
              'today': [],
              'tomorrow': [
                {
                  'id': 61,
                  'hospital_id': 5,
                  'time': '09:00 AM',
                  'date': '2026-12-06',
                  'age': 36,
                  'patient_name': 'Asha',
                  'amount': '500.00',
                  'patient_address': '19',
                  'user_id': 1,
                  'rate': 5,
                  'review': 1,
                  'appointment_status': 'approve',
                  'appointment_type': 'video',
                  'user': {
                    'id': 1,
                    'image': 'u.png',
                    'fullImage': 'https://x/u.png'
                  },
                  'hospital': {'id': 5, 'name': 'Clinic', 'address': ''},
                }
              ],
              'upcoming': [],
            },
            'msg': 'Doctor Today appointment'
          });
      final r = await RestClient(dio).todayAppointments();
      expect(r.data!.tomorrow!.single.id, 61);
      expect(adapter.calls.single,
          'GET https://astra.ayureze.in/api/v1/core/doctor_appointment');
      adapter.core =
          (o) => json({'success': true, 'msg': 'appointment status change'});
      final s = await RestClient(dio)
          .doctorStatusChangeRequest({'id': 61, 'status': 'complete'});
      expect(s.success, isTrue);
      expect(adapter.calls.last,
          'POST https://astra.ayureze.in/api/v1/core/status_change');
    });

    test('another doctor\'s visit: core\'s 404 is final, no Laravel retry',
        () async {
      adapter.core =
          (o) => json({'success': false, 'msg': 'Appointment not found'}, 404);
      await expectLater(
          RestClient(dio).appointmentDetails(63), throwsA(isA<DioException>()));
      expect(adapter.calls.length, 1);
    });

    test('a status change that reached core is never repeated on Laravel',
        () async {
      adapter.core = (o) => throw DioException.receiveTimeout(
          timeout: const Duration(seconds: 30), requestOptions: o);
      await expectLater(
          RestClient(dio)
              .doctorStatusChangeRequest({'id': 61, 'status': 'approve'}),
          throwsA(isA<DioException>()));
      expect(adapter.calls,
          ['POST https://astra.ayureze.in/api/v1/core/status_change']);
    });

    test('groups off: visits and calls stay on Laravel', () async {
      dio.interceptors
        ..clear()
        ..add(CoreApiRouter(dio,
            enabled: {CoreGroup.catalog, CoreGroup.profile}.contains));
      adapter.laravel = (o) => json({'success': true, 'data': [], 'msg': 'l'});
      await RestClient(dio).cancelAppointmentRequest();
      await RestClient(dio).videoCallHistoryShowRequest();
      expect(adapter.calls, [
        'GET ${Apis.baseUrl}cancel_appointment',
        'GET ${Apis.baseUrl}video_call_history'
      ]);
    });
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
      // the profile group has its own switch, off unless the gate says on
      expect(CoreFlags.isOn(CoreFlags.profile, now: now), isFalse);
      expect(CoreApiRouter.groupEnabled(CoreGroup.profile), isFalse);
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {
                  'core_api_enabled': true,
                  'core_profile_enabled': true
                }
              });
      expect(CoreApiRouter.groupEnabled(CoreGroup.profile), isTrue);
      expect(CoreApiRouter.groupEnabled(CoreGroup.catalog), isFalse);
      // bookings and video: their own switches, off unless the gate says on
      expect(CoreApiRouter.groupEnabled(CoreGroup.bookings), isFalse);
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {
                  'core_api_enabled': true,
                  'core_bookings_enabled': true
                }
              });
      expect(CoreApiRouter.groupEnabled(CoreGroup.bookings), isTrue);
      expect(CoreApiRouter.groupEnabled(CoreGroup.video), isFalse);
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

  group('D4 money and D5 medicines', () {
    Uri u(String p) => Uri.parse('${Apis.baseUrl}$p');

    test('route table: reads only; plans and settlements are retired', () {
      for (final (m, p, g) in [
        ('GET', 'payment', CoreGroup.money),
        ('GET', 'allMedicines', CoreGroup.prescriptions),
      ]) {
        final r = CoreApiRouter.routeFor(m, u(p));
        expect(r?.group, g, reason: p);
        expect(r!.readOnly, isTrue, reason: p);
      }
      expect(CoreApiRouter.routeFor('POST', u('purchase_subscrption')), isNull);
      expect(CoreApiRouter.routeFor('GET', u('subscription')), isNull);
      expect(CoreApiRouter.routeFor('GET', u('finance_details')), isNull);
      expect(CoreApiRouter.routeFor('POST', u('add_prescription')), isNull);
    });

    test('flag on: earnings go to core',
        () async {
      adapter.core = (o) => json({
            'success': true,
            'data': [
              {
                'id': 60,
                'user_id': 1,
                'amount': '500.00',
                'user': {'id': 1, 'name': 'Asha', 'fullImage': null}
              }
            ]
          });
      final p = await RestClient(dio).paymentRequest();
      expect(p.paymentData!.single.amount, '500.00');
      expect(adapter.calls.single,
          'GET https://astra.ayureze.in/api/v1/core/payment');
    });

    test('a read falls back on 5xx; a refusal is final', () async {
      adapter.core = (o) => json({'success': false, 'msg': 'down'}, 502);
      adapter.laravel = (o) => json({'success': true, 'data': []});
      await RestClient(dio).paymentRequest();
      expect(adapter.calls.last, 'GET ${Apis.baseUrl}payment');
      adapter.calls.clear();
      CoreApiRouter.reset();
      adapter.core =
          (o) => json({'success': false, 'msg': 'Only doctors can do this.'}, 403);
      await expectLater(RestClient(dio).paymentRequest(),
          throwsA(isA<DioException>()));
      expect(adapter.calls.length, 1);
    });

    test('the money and prescriptions flags need the master switch', () async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({});
      CoreFlags.reset();
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {'core_money_enabled': true}
              });
      expect(CoreApiRouter.groupEnabled(CoreGroup.money), isFalse);
      await CoreFlags.refresh(
          force: true,
          now: now,
          fetch: () async => {
                'flags': {'core_api_enabled': true, 'core_money_enabled': true}
              });
      expect(CoreApiRouter.groupEnabled(CoreGroup.money), isTrue);
      expect(CoreApiRouter.groupEnabled(CoreGroup.prescriptions), isFalse);
      CoreFlags.reset();
    });
  });
}
