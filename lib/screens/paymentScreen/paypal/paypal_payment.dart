import 'dart:core';

import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:flutter/material.dart';

import 'paypal_services.dart';

class PaypalPayment extends StatefulWidget {
  final Function onFinish;
  final String total;
  final String duration;
  final String name;

  PaypalPayment(
      {required this.total,
      required this.onFinish,
      required this.duration,
      required this.name});

  @override
  State<StatefulWidget> createState() {
    return PaypalPaymentState();
  }
}

class PaypalPaymentState extends State<PaypalPayment> {
  GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  String? checkoutUrl;
  String? executeUrl;
  String? accessToken;
  PaypalServices services = PaypalServices();

  Map<dynamic, dynamic> defaultCurrency = {
    "symbol": SharedPreferenceHelper.getString(Preferences.currency_code),
    "decimalDigits": 1,
    "symbolBeforeTheNumber": true,
    "currency": SharedPreferenceHelper.getString(Preferences.currency_code),
  };

  bool isEnableShipping = false;
  bool isEnableAddress = false;

  String returnURL = 'return.example.com';
  String cancelURL = 'cancel.example.com';
  String totalAmount = '';

  void getToken() async {
    Future.delayed(const Duration(seconds: 1), () async {
      try {
        accessToken = await services.getAccessToken();
        final transactions = getOrderParams();
        final res =
            await services.createPaypalPayment(transactions, accessToken);
        setState(() {
          checkoutUrl = res["approvalUrl"];
          executeUrl = res["executeUrl"];
        });
      } catch (e) {
        // print('exception:  $e');
        final snackBar = SnackBar(
          content: Text('$e'),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(label: 'Close', onPressed: () {}),
        );
        ScaffoldMessenger.of(context).showSnackBar(snackBar);
      }
    });
  }

  @override
  void initState() {
    super.initState();

    totalAmount = widget.total;

    getToken();
  }

  Map<String, dynamic> getOrderParams() {
    List items = [
      {
        "name": widget.name,
        "quantity": 1,
        "price": totalAmount,
        "currency": defaultCurrency["currency"]
      }
    ];

    Map<String, dynamic> temp = {
      "intent": "sale",
      "payer": {"payment_method": "paypal"},
      "transactions": [
        {
          "amount": {
            "total": totalAmount,
            "currency": defaultCurrency["currency"],
            "details": {
              "subtotal": totalAmount,
            }
          },
          "description": "The payment transaction description.",
          "payment_options": {
            "allowed_payment_method": "INSTANT_FUNDING_SOURCE"
          },
          "item_list": {
            "items": items,
          }
        }
      ],
      "note_to_payer": "Contact us for any questions on your order.",
      "redirect_urls": {"return_url": returnURL, "cancel_url": cancelURL}
    };
    return temp;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        elevation: 0.0,
        backgroundColor: Theme.of(context).colorScheme.background,
        leading: GestureDetector(
          child: const Icon(Icons.arrow_back_ios_new_rounded),
          onTap: () => Navigator.pop(context),
        ),
      ),
      body: const Center(
          child:
              CircularProgressIndicator(color: AyurezeTheme.sunshineYellow50)),
    );
  }
}
