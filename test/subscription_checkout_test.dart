import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:doctro/services/subscription_checkout.dart';
import 'package:flutter_test/flutter_test.dart';

class Recorder implements HttpClientAdapter {
  final List<(String, Map)> sent = [];
  ResponseBody Function(RequestOptions o, Map body) answer;
  Recorder(this.answer);

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final body = options.data is Map ? options.data as Map : const {};
    sent.add((options.uri.toString(), body));
    return answer(options, body);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody out(Object body, [int status = 200]) =>
    ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });

void main() {
  const base = 'https://astra.ayureze.in/api/v1/payments/';

  test('the order, checkout and record use the server price only', () async {
    final rec = Recorder((o, b) {
      final path = o.uri.path;
      if (path.endsWith('/orders')) {
        return out({
          'success': true,
          'order_id': 'order_1',
          'key_id': 'rzp_live_public',
          'amount': 129900,
          'currency': 'INR'
        });
      }
      if (path.endsWith('/verify')) {
        return out({'success': true, 'payment_reference': 'pay_1'});
      }
      return out({'success': true, 'subscription_id': 9});
    });
    final dio = Dio()..httpClientAdapter = rec;
    final c = SubscriptionCheckout(dio);
    final order = await c.order(2, '3');
    final opts = SubscriptionCheckout.checkoutOptions(order, contact: '98');
    expect(opts['amount'], 129900);
    expect(opts['order_id'], 'order_1');
    expect(opts['key'], 'rzp_live_public');
    final id = await c.complete(
        orderId: 'order_1',
        paymentId: 'pay_1',
        razorpayOrderId: 'order_1',
        signature: 'sig');
    expect(id, 9);
    expect(rec.sent.map((s) => s.$1), [
      '${base}orders',
      '${base}verify',
      '${base}doctor_subscription/activate',
    ]);
    expect(rec.sent.first.$2['reference'], {'subscription_id': 2, 'month': '3'});
    for (final (_, body) in rec.sent) {
      final text = jsonEncode(body);
      for (final word in ['amount', 'payment_status', '"status"', 'price']) {
        expect(text.contains(word), isFalse, reason: '$word in $text');
      }
    }
  });

  test('no order from the server: nothing is opened', () async {
    final dio = Dio()..httpClientAdapter = Recorder((o, b) => out({'success': true}));
    await expectLater(
        SubscriptionCheckout(dio).order(2, 1), throwsA(isA<StateError>()));
  });

  test('a subscription the server did not record is an error', () async {
    final dio = Dio()
      ..httpClientAdapter = Recorder((o, b) => o.uri.path.endsWith('/verify')
          ? out({'success': true, 'payment_reference': 'pay_1'})
          : out({'success': false, 'msg': 'no'}, 409));
    await expectLater(
        SubscriptionCheckout(dio).complete(orderId: 'o', paymentId: 'pay_1'),
        throwsA(isA<DioException>()));
  });
}
