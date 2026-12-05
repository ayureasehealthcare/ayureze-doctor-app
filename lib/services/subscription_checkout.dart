import 'package:dio/dio.dart';

import '../retrofit/apis.dart';

/// A Razorpay order astra-payments made for a subscription plan.
class SubscriptionOrder {
  final String orderId;
  final String keyId;
  final int amountPaise;
  final String currency;

  const SubscriptionOrder(
      this.orderId, this.keyId, this.amountPaise, this.currency);
}

/// D4 (docs/backend/LARAVEL_MIGRATION.md in the patient repository): a
/// subscription is bought through astra-payments when `core_money_enabled`
/// is on. The server prices the plan from its own table, makes the Razorpay
/// order, checks the payment with Razorpay and only then records the
/// subscription as paid. The app never says what was paid, how much, or the
/// subscription's status, and holds no payment secret.
class SubscriptionCheckout {
  static const base = '${Apis.astraBaseUrl}api/v1/payments/';
  static final _json = Options(contentType: Headers.jsonContentType);

  final Dio _dio;

  SubscriptionCheckout(this._dio);

  /// Asks for an order for [months] months of plan [subscriptionId].
  Future<SubscriptionOrder> order(int subscriptionId, Object months) async {
    final r = await _dio.post('${base}orders',
        data: {
          'purpose': 'doctor_subscription',
          'reference': {'subscription_id': subscriptionId, 'month': '$months'},
        },
        options: _json);
    final d = r.data;
    final id = d is Map ? d['order_id'] : null;
    final key = d is Map ? d['key_id'] : null;
    final amount = d is Map ? d['amount'] : null;
    if (id is! String || key is! String || amount is! int || amount <= 0) {
      throw StateError('The payment service sent no order.');
    }
    return SubscriptionOrder(id, key, amount, '${d['currency'] ?? 'INR'}');
  }

  /// Razorpay's checkout options: the key, amount and order are the server's.
  static Map<String, dynamic> checkoutOptions(SubscriptionOrder o,
          {String? contact, String? email}) =>
      {
        'key': o.keyId,
        'amount': o.amountPaise,
        'currency': o.currency,
        'order_id': o.orderId,
        'name': 'AyurEze',
        'description': '',
        'prefill': {
          if (contact != null) 'contact': contact,
          if (email != null) 'email': email,
        },
      };

  /// After Razorpay's success: the server checks the payment, then records
  /// the subscription (repeating this is harmless). Returns its id.
  Future<int?> complete(
      {required String orderId,
      required String paymentId,
      String? razorpayOrderId,
      String? signature}) async {
    final v = await _dio.post('${base}verify',
        data: {
          'order_id': orderId,
          'razorpay_order_id': razorpayOrderId ?? '',
          'razorpay_payment_id': paymentId,
          'razorpay_signature': signature ?? '',
        },
        options: _json);
    final ref = v.data is Map ? v.data['payment_reference'] : null;
    final a = await _dio.post('${base}doctor_subscription/activate',
        data: {'payment_reference': ref is String ? ref : paymentId},
        options: _json);
    final d = a.data;
    if (d is! Map || d['success'] != true) {
      throw StateError('The subscription was not recorded.');
    }
    final id = d['subscription_id'];
    return id is num ? id.toInt() : null;
  }
}
