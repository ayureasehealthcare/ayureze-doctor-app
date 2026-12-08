import 'dart:convert';
import 'dart:io';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/setting.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:doctro/theme/app_look.dart';
import 'package:doctro/widgets/osler_toast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../model/purchaseSubscription.dart';
import '../../services/core_flags.dart';
import '../../services/subscription_checkout.dart';
import 'paypal/paypal_payment.dart';

enum SingingCharacter { PayPal, RazorPay, Stripe, FlutterWave, PayStack, COD }

class PaymentGatewayScreen extends StatefulWidget {
  //Get Data
  final String? plan;
  final int? value;
  final int? id;
  final String? name;

  PaymentGatewayScreen({this.plan, this.value, this.id, this.name});

  @override
  _PaymentGatewayScreenState createState() => _PaymentGatewayScreenState();
}

class _PaymentGatewayScreenState extends State<PaymentGatewayScreen> {
  SingingCharacter? _character;

  //All Payment Token Get
  String? aPaymentToken = "";

  //check payment status 0 or 1
  int? cod;
  int? stripe;
  int? payPal;
  int? razor;
  int? flutterWave;
  int? payStack;

  //payment type split
  late var str;
  var parts;
  var startPart;
  var paymentType;

  //decode pass id
  String? plan;
  int? value;
  int? id;

  /// settings parameter ///
  String? businessName;
  String? email;
  String? phone;
  String? stripePublicKey;
  String? paypalSandboxKey;
  String? paypalProductionKey;
  String? razorKey;
  String? flutterWaveKey;
  String? payStackPublicKey =
      SharedPreferenceHelper.getString(Preferences.payStack_public_key);

  ///razorpay payment///
  late Razorpay _razorpay;

  ///PayStack Payment ///
  // final plugin = PaystackPlugin();
  String? paymentToken;

  /// FlutterWave ///
  final String txRef = "";
  final String amount = "";

  String totalAmount = '';

  /// Radio Button ///
  int? selectedRadio;

  @override
  void initState() {
    super.initState();

    id = widget.id;
    plan = widget.plan;
    value = widget.value;

    var amountData = json.decode(plan!);

    totalAmount = amountData[value]['price'];

    settingRequest();

    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

    /// paystack payment ///
    // plugin.initialize(publicKey: payStackPublicKey!);
  }

  /// D4: with core_money_enabled the plan is paid through astra-payments
  /// (server price, Razorpay order, server check); only Razorpay is offered.
  bool get _serverCheckout => CoreFlags.isOn(CoreFlags.money);
  String? _orderId;

  Future<void> _openServerCheckout() async {
    final passData = json.decode(plan!);
    try {
      final checkout = SubscriptionCheckout(await RetroApi().dioData(context));
      final order = await checkout.order(id!, passData[value]['month']);
      _orderId = order.orderId;
      final contact = SharedPreferenceHelper.getString(Preferences.phone_no);
      final mail = SharedPreferenceHelper.getString(Preferences.email);
      _razorpay.open(SubscriptionCheckout.checkoutOptions(order,
          contact: contact == 'N_A' ? null : contact,
          email: mail == 'N_A' ? null : mail));
    } catch (_) {
      if (!mounted) return;
      OslerToast.error(context,
          getTranslated(context, AppString.payment_not_complete).toString());
    }
  }

  Future<void> _completeServerCheckout(PaymentSuccessResponse response) async {
    final orderId = _orderId;
    if (orderId == null || response.paymentId == null) {
      OslerToast.error(context,
          getTranslated(context, AppString.payment_not_complete).toString());
      return;
    }
    try {
      final checkout = SubscriptionCheckout(await RetroApi().dioData(context));
      await checkout.complete(
          orderId: orderId,
          paymentId: response.paymentId!,
          razorpayOrderId: response.orderId,
          signature: response.signature);
      if (!mounted) return;
      SharedPreferenceHelper.setInt(Preferences.subscription_status, 1);
      Navigator.pushNamed(context, "loginHome");
      OslerToast.success(
          context, getTranslated(context, AppString.payment_success).toString());
    } catch (_) {
      // The payment may have gone through: checking again is harmless and
      // never charges twice; the subscription shows once it is recorded.
      if (!mounted) return;
      OslerToast.warning(context,
          getTranslated(context, AppString.payment_not_complete).toString());
    }
  }

  ///RazorPay Payment///
  void openCheckout() async {
    if (_serverCheckout) return _openServerCheckout();
    String? mobileNo = SharedPreferenceHelper.getString(Preferences.phone_no);
    String? email = SharedPreferenceHelper.getString(Preferences.email);

    var parseData = json.decode(plan!);

    var options = {
      'key': SharedPreferenceHelper.getString(Preferences.razor_key),
      'amount': num.parse("${parseData[value]['price']}") * 100,
      'name': 'Doctro',
      'description': '',
      'currency': SharedPreferenceHelper.getString(Preferences.currency_code),
      'prefill': {'contact': mobileNo, 'email': email},
      'external': {
        'wallets': ['paytm']
      }
    };
    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error: e');
    }
  }

  @override
  void dispose() {
    super.dispose();
    _razorpay.clear();
  }

  @override
  Widget build(BuildContext context) {
    cod = SharedPreferenceHelper.getInt(Preferences.COD);
    payPal = SharedPreferenceHelper.getInt(Preferences.PayPal);
    razor = SharedPreferenceHelper.getInt(Preferences.RazorPay);
    stripe = SharedPreferenceHelper.getInt(Preferences.Stripe);
    payStack = SharedPreferenceHelper.getInt(Preferences.PayStack);
    flutterWave = SharedPreferenceHelper.getInt(Preferences.FlutterWave);
    // PayPal needs a secret key on the phone, which the app no longer keeps.
    payPal = 0;
    if (_serverCheckout) {
      cod = 0;
      stripe = 0;
      payStack = 0;
      flutterWave = 0;
      razor = 1;
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        title: Text(
          getTranslated(context, AppString.payment_method_heading).toString(),
          style: TextStyle(
            color: AyurezeTheme.textPrimary,
          ),
        ),
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AyurezeTheme.forestDeep,
            size: 20,
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Container(
        height: MediaQuery.of(context).size.height,
        width: MediaQuery.of(context).size.width,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 96, 16, 24),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: AyurezeTheme.heroDecoration(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppLook.card.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      "Checkout",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    "Choose the payment path that fits your clinic.",
                    style: TextStyle(
                      fontFamily: AyurezeTheme.fontSerif,
                      color: Colors.white,
                      fontSize: 26,
                      height: 1.1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "The payment methods below now sit inside the same Ayureze workspace language as the rest of the app.",
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                payPal == 1 &&
                        SharedPreferenceHelper.getString(
                                Preferences.device_platform) ==
                            "Android"
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: AyurezeTheme.textSecondary
                                        .withOpacity(0.2),
                                    spreadRadius: 2,
                                    blurRadius: 7,
                                    offset: Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(10, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      Image.asset(
                                        "assets/images/paypal.png",
                                        height: 30,
                                        width: 30,
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.03,
                                      ),
                                      Text(
                                          getTranslated(
                                                  context,
                                                  AppString
                                                      .payment_gateway_paypal)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.PayPal,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
                razor == 1
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: AyurezeTheme.textSecondary
                                        .withOpacity(0.2),
                                    spreadRadius: 2,
                                    blurRadius: 7,
                                    offset: Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(05, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      Image.asset(
                                        "assets/images/razorpay.png",
                                        height: 40,
                                        width: 40,
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.02,
                                      ),
                                      Text(
                                          getTranslated(
                                                  context,
                                                  AppString
                                                      .payment_gateway_razorpay)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.RazorPay,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
                stripe == 1
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: AyurezeTheme.textSecondary
                                        .withOpacity(0.2),
                                    spreadRadius: 2,
                                    blurRadius: 7,
                                    offset: Offset(
                                        0, 3), // changes position of shadow
                                  ),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(05, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      Image.asset(
                                        "assets/images/stripe.png",
                                        height: 40,
                                        width: 40,
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.02,
                                      ),
                                      Text(
                                          getTranslated(
                                                  context,
                                                  AppString
                                                      .payment_gateway_stripe)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.Stripe,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
                flutterWave == 1
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                      color: AyurezeTheme.textSecondary
                                          .withOpacity(0.2),
                                      spreadRadius: 2,
                                      blurRadius: 7,
                                      offset: Offset(0, 3)),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(05, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      Image.asset(
                                        "assets/images/flutterwave.png",
                                        height: 40,
                                        width: 40,
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.02,
                                      ),
                                      Text(
                                          getTranslated(
                                                  context,
                                                  AppString
                                                      .payment_gateway_flutter_wave)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.FlutterWave,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
                payStack == 1
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: AyurezeTheme.textSecondary
                                        .withOpacity(0.2),
                                    spreadRadius: 2,
                                    blurRadius: 7,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(05, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      Image.asset(
                                        "assets/images/paystack.png",
                                        height: 40,
                                        width: 40,
                                      ),
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.02,
                                      ),
                                      Text(
                                          getTranslated(
                                                  context,
                                                  AppString
                                                      .payment_gateway_pay_stack)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.PayStack,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
                cod == 1
                    ? Padding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                        child: Container(
                            decoration: BoxDecoration(
                                boxShadow: [
                                  BoxShadow(
                                    color: AyurezeTheme.textSecondary
                                        .withOpacity(0.2),
                                    spreadRadius: 2,
                                    blurRadius: 7,
                                    offset: Offset(0, 3),
                                  ),
                                ],
                                borderRadius: BorderRadius.circular(20),
                                color: AyurezeTheme.surface),
                            height: MediaQuery.of(context).size.height * 0.1,
                            width: MediaQuery.of(context).size.width,
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(05, 0, 0, 0),
                              child: Center(
                                child: RadioListTile<SingingCharacter>(
                                  controlAffinity:
                                      ListTileControlAffinity.trailing,
                                  title: Row(
                                    children: [
                                      SizedBox(
                                        width:
                                            MediaQuery.of(context).size.width *
                                                0.02,
                                      ),
                                      Text(
                                          getTranslated(context,
                                                  AppString.payment_gateway_cod)
                                              .toString(),
                                          style: TextStyle(
                                              fontSize: 16, color: colorBlack)),
                                    ],
                                  ),
                                  value: SingingCharacter.COD,
                                  activeColor: AyurezeTheme.clayGreen,
                                  groupValue: _character,
                                  onChanged: (SingingCharacter? value) {
                                    setState(() {
                                      _character = value;
                                    });
                                  },
                                ),
                              ),
                            )),
                      )
                    : Container(),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
          // Money: the orange raised button.
          child: ClayButton(
            label: getTranslated(context, AppString.payment_gateway_pay)
                .toString(),
            tone: ClayTone.orange,
            icon: Icons.lock_rounded,
            expand: true,
            onPressed: () {
              str = "$_character";
              parts = str.split(".");
              startPart = parts[0].trim();
              paymentType = parts.sublist(1).join('.').trim();

              if (_character!.index == 0) {
                var passData = json.decode(plan!);
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (BuildContext context) => PaypalPayment(
                      total: totalAmount,
                      duration: passData[value]['month'],
                      name: widget.name!,
                      onFinish: (number) async {
                        if (number != null && number.toString() != '') {
                          aPaymentToken = number.toString();
                          // print(aPaymentToken);
                          purchaseSubscriptions();
                        }
                      },
                    ),
                  ),
                );
              } else if (_character!.index == 1) {
                openCheckout();
              }
              // else if (_character!.index == 2) {
              //   Navigator.pushReplacement(
              //     context,
              //     MaterialPageRoute(
              //       builder: (context) => Stripe(
              //         id: id,
              //         plan: plan,
              //         value: value,
              //       ),
              //     ),
              //   );
              // }
              //  else if (_character!.index == 3) {
              //   _handlePaymentInitialization();
              // }
              // else if (_character!.index == 4) {
              //   payStackFunction();
              // }

              else if (_character!.index == 5) {
                purchaseSubscriptions();
                Navigator.pushNamed(context, "loginHome");
              }
            },
          ),
        ),
      ),
    );
  }

  Future<BaseModel<Setting>> settingRequest() async {
    Setting response;
    try {
      response =
          await RestClient(await RetroApi().dioData(context)).settingRequest();
      if (response.success == true) {
        if (response.data!.cod != null) {
          SharedPreferenceHelper.setInt(Preferences.COD, response.data!.cod!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.COD, 0);
        }

        if (response.data!.paypal != null) {
          SharedPreferenceHelper.setInt(
              Preferences.PayPal, response.data!.paypal!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.PayPal, 0);
        }

        if (response.data!.paystack != null) {
          SharedPreferenceHelper.setInt(
              Preferences.PayStack, response.data!.paystack!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.PayStack, 0);
        }

        if (response.data!.razor != null) {
          SharedPreferenceHelper.setInt(
              Preferences.RazorPay, response.data!.razor!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.RazorPay, 0);
        }

        if (response.data!.flutterwave != null) {
          SharedPreferenceHelper.setInt(
              Preferences.FlutterWave, response.data!.flutterwave!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.FlutterWave, 0);
        }

        if (response.data!.stripe != null) {
          SharedPreferenceHelper.setInt(
              Preferences.Stripe, response.data!.stripe!);
        } else {
          SharedPreferenceHelper.setInt(Preferences.Stripe, 0);
        }

        setState(() {
          businessName = response.data!.businessName;
          email = response.data!.email;
          phone = response.data!.phone;
          paypalSandboxKey = response.data!.paypalSandboxKey;
          paypalProductionKey = response.data!.paypalProducationKey;
          payStackPublicKey = response.data!.paystackPublicKey;
          payStackPublicKey = response.data!.paystackPublicKey;
          razorKey = response.data!.razorKey;
          stripePublicKey = response.data!.stripePublicKey;
          flutterWaveKey = response.data!.flutterwaveKey;
        });
      }
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<PurchaseSubscription>> purchaseSubscriptions() async {
    var parseData = json.decode(plan!);

    Map<String, dynamic> body = {
      "subscription_id": id,
      "payment_token": _character!.index == 5 ? '' : aPaymentToken,
      "payment_status": _character!.index == 5 ? 0 : 1,
      "payment_type": paymentType,
      "duration": ("${parseData[value]['month']}"),
      "amount": ("${parseData[value]['price']}"),
    };

    PurchaseSubscription response;

    try {
      response = await RestClient(await RetroApi().dioData(context))
          .purchaseSubscriptionRequest(body);
      setState(() {
        SharedPreferenceHelper.setInt(Preferences.subscription_status, 1);
        Navigator.pushNamed(context, "loginHome");
        OslerToast.success(context,
            getTranslated(context, AppString.payment_success).toString());
      });
    } catch (error, stacktrace) {
      // print("Exception occur: $error stackTrace: $stacktrace");
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  ///FlutterWave Payment ///
  _handlePaymentInitialization() async {
    var parseData = json.decode(plan!);
    var amountToFlutterwave = num.parse("${parseData[value]['price']}");
    // final Customer customer = Customer(
    //     name: SharedPreferenceHelper.getString(Preferences.name),
    //     phoneNumber: SharedPreferenceHelper.getString(Preferences.phone_no),
    //     email: SharedPreferenceHelper.getString(Preferences.email));
    // final flutterwave = Flutterwave(
    //     context: context,
    //     publicKey:
    //         SharedPreferenceHelper.getString(Preferences.flutterWave_key),
    //     currency: SharedPreferenceHelper.getString(Preferences.currency_code),
    //     txRef: Uuid().v1(),
    //     amount: amountToFlutterwave.toString(),
    //     customer: customer,
    //     paymentOptions: "card",
    //     customization: Customization(title: "Doctro Patient"),
    //     redirectUrl: "https://www.google.com",
    //     isTestMode: true);
    // final ChargeResponse response = await flutterwave.charge();

    // if (response.transactionId!.isNotEmpty) {
    //   setState(() {
    //     aPaymentToken = response.transactionId;
    //     // print("dsd ${response.transactionId}");
    //     aPaymentToken != ""
    //         ? purchaseSubscriptions()
    //         : Fluttertoast.showToast(
    //             gravity: ToastGravity.BOTTOM,
    //             msg: getTranslated(context, AppString.payment_not_complete)
    //                 .toString(),
    //             toastLength: Toast.LENGTH_SHORT);
    //   });
    // }
  }

  /// payStack payment ///

  // payStackFunction() async {
  //   String? peMail = SharedPreferenceHelper.getString(Preferences.email);
  //   var parseData = json.decode(plan!);
  //   int convertAmount = int.parse("${parseData[value]['price']}") * 100;
  //   int amountToPaystack = convertAmount * 100;

  //   Charge charge = Charge()
  //     ..amount = amountToPaystack
  //     ..reference = _getReference()
  //     ..currency = SharedPreferenceHelper.getString(Preferences.currency_code)
  //     ..email = peMail;
  //   CheckoutResponse response = await plugin.checkout(
  //     context,
  //     method: CheckoutMethod.card,
  //     charge: charge,
  //   );
  //   if (response.status == true) {
  //     paymentToken = response.reference;
  //     aPaymentToken != "" ? purchaseSubscriptions() : Fluttertoast.showToast(gravity: ToastGravity.BOTTOM, msg: getTranslated(context, AppString.payment_not_complete).toString(), toastLength: Toast.LENGTH_SHORT);
  //     setState(() {
  //       // print("token:${response.reference}");
  //       paymentToken = response.reference;
  //     });
  //   } else {
  //     // print('error : ' + response.message);
  //   }
  // }

  String _getReference() {
    String platform;
    if (Platform.isIOS) {
      platform = 'iOS';
    } else {
      platform = 'Android';
    }
    return 'ChargedFrom${platform}_${DateTime.now().millisecondsSinceEpoch}';
  }

  // RazorPay Success Method //

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    if (_serverCheckout) {
      _completeServerCheckout(response);
      return;
    }
    aPaymentToken = response.paymentId;
    // print(response.paymentId);
    aPaymentToken != ""
        ? purchaseSubscriptions()
        : OslerToast.error(context,
            getTranslated(context, AppString.payment_not_complete).toString());
  }

  void _handlePaymentError(PaymentFailureResponse response) {}

  void _handleExternalWallet(ExternalWalletResponse response) {
    OslerToast.warning(context, "EXTERNAL_WALLET: " + response.walletName!);
  }
}
