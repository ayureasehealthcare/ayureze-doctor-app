import 'package:doctro/constant/desk_strings.dart';
import 'dart:async';
import 'package:doctro/theme/motion.dart';
import 'package:doctro/widgets/app_icon.dart';

import 'package:doctro/constant/app_string.dart';
import 'package:doctro/constant/color_constant.dart';
import 'package:doctro/constant/common_function.dart';
import 'package:doctro/constant/prefConstatnt.dart';
import 'package:doctro/constant/preferences.dart';
import 'package:doctro/localization/localization_constant.dart';
import 'package:doctro/model/payment.dart';
import 'package:doctro/retrofit/api_header.dart';
import 'package:doctro/retrofit/base_model.dart';
import 'package:doctro/retrofit/network_api.dart';
import 'package:doctro/retrofit/server_error.dart';
import 'package:doctro/screens/auth/SignIn.dart';
import 'package:doctro/theme/ayureze_theme.dart';
import 'package:doctro/widgets/modern_drawer.dart';
import 'package:doctro/widgets/clay_ui.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:doctro/chat/providers/auth_provider.dart' as chat;

class PaymentScreen extends StatefulWidget {
  @override
  _PaymentScreen createState() => _PaymentScreen();
}

class _PaymentScreen extends State<PaymentScreen> {
  late double width;
  late double height;

  final _scaffoldKey = GlobalKey<ScaffoldState>();
  Future? payments;

  static double sum = 0;

  String? dName;
  String? dFullImage;
  String? phone;

  final TextEditingController _search = TextEditingController();
  final List<Payments> _searchResult = [];
  final List<Payments> _userPayment = [];

  @override
  void initState() {
    super.initState();

    Future.delayed(Duration.zero, () {
      // setState: the FutureBuilder must see the new future, or a failed
      // load leaves the spinner up for good.
      if (mounted) {
        setState(() {
          payments = paymentsFunction();
        });
      }
      dName = SharedPreferenceHelper.getString(Preferences.name);
      dFullImage = SharedPreferenceHelper.getString(Preferences.image);
      phone = SharedPreferenceHelper.getString(Preferences.phone_no);
    });
  }

  bool _paymentRequest = false;
  final List<Payments> paymentsRequest = [];

  @override
  Widget build(BuildContext context) {
    width = MediaQuery.of(context).size.width;
    height = MediaQuery.of(context).size.height;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pushNamedAndRemoveUntil(
          context,
          'loginHome',
          (route) => false,
        );
      },
      child: RefreshIndicator(
        onRefresh: paymentsFunction,
        color: AyurezeTheme.forestDeep,
        child: Scaffold(
          key: _scaffoldKey,
          drawer: const ModernDrawer(),
          appBar: AppBar(
            title: Text(
              getTranslated(context, AppString.payment_title).toString(),
              style: TextStyle(
                color: AyurezeTheme.textPrimary,
              ),
            ),
          ),
          body: FutureBuilder(
            future: payments,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(
                  child: CircularProgressIndicator(
                    color: AyurezeTheme.forestDeep,
                  ),
                );
              }
              final result = snapshot.data;
              if (result is BaseModel && result.data == null) {
                // A failed load is not "no payments" (nor a total of 0).
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AyurezeTheme.screenPadding,
                  children: [
                    ClayEmptyState(
                      key: const ValueKey('payments-load-failed'),
                      icon: 'wallet',
                      message: tr(context, 'load_failed',
                          "Couldn't load. Check your internet and try again."),
                      actionLabel: tr(context, 'load_retry', 'Try again'),
                      onAction: () => setState(() {
                        payments = paymentsFunction();
                      }),
                    ),
                  ],
                );
              }

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  FocusScope.of(context).requestFocus(FocusNode());
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: AyurezeTheme.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHero(),
                      const SizedBox(height: 18),
                      _buildSearchCard(),
                      const SizedBox(height: 18),
                      if (paymentsRequest.isEmpty)
                        _buildEmptyState()
                      else ...[
                        _buildHeaderSummary(),
                        const SizedBox(height: 12),
                        ..._buildPaymentItems(),
                        if (!_searching() &&
                            !_paymentRequest &&
                            paymentsRequest.length > 5) ...[
                          const SizedBox(height: 10),
                          _buildViewAllCard(),
                        ],
                        const SizedBox(height: 14),
                        _buildTotalBar(),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    final t = DeskStrings.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: AyurezeTheme.heroDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0x29000000),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              t(DeskStrings.payChip),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            t(DeskStrings.payHeadline),
            style: const TextStyle(
              fontFamily: AyurezeTheme.fontSerif,
              color: Colors.white,
              fontSize: 26,
              height: 1.1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(DeskStrings.payLead),
            style: TextStyle(
              color: Colors.white.withOpacity(0.92),
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchCard() {
    return Container(
      decoration: AyurezeTheme.panelDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              decoration: InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                hintText:
                    getTranslated(context, AppString.payment_search).toString(),
                hintStyle: TextStyle(color: AyurezeTheme.textSecondary),
              ),
              onChanged: onSearchTextChanged,
            ),
          ),
          AppIcon(AppIcons.search, size: 21, color: Clay.muted),
        ],
      ),
    );
  }

  Widget _buildHeaderSummary() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          getTranslated(context, AppString.payment_patient_list).toString(),
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AyurezeTheme.textPrimary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AyurezeTheme.lightGreenSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            "${getTranslated(context, AppString.payment_total).toString()} ${paymentsRequest.length}",
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AyurezeTheme.forestDeep,
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildPaymentItems() {
    final List<Payments> source = _searching()
        ? _searchResult
        : paymentsRequest
            .take(_paymentRequest ? paymentsRequest.length : 5)
            .toList();

    if (_searching() && source.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Center(
            child: Text(
              getTranslated(context, AppString.result_not_found).toString(),
            ),
          ),
        ),
      ];
    }

    return source.map((payment) => _buildPaymentRow(payment)).toList();
  }

  Widget _buildPaymentRow(Payments payment) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: AyurezeTheme.panelDecoration(),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AyurezeTheme.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: AppIcon(
              AppIcons.payments,
              color: AyurezeTheme.forestDeep,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  payment.user?.name ?? "",
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AyurezeTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DeskStrings.of(context)(DeskStrings.payCompleted),
                  style: TextStyle(
                    fontSize: 12,
                    color: AyurezeTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            "${SharedPreferenceHelper.getString(Preferences.currency_symbol)}${payment.amount}",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AyurezeTheme.forestDeep,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildViewAllCard() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _paymentRequest = true;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: AyurezeTheme.mutedPanelDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Text(
                getTranslated(context, AppString.view_all_payment).toString(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AyurezeTheme.textPrimary,
                ),
              ),
            ),
            AppIcon(AppIcons.arrowForward, size: 20, color: Clay.deep),
            const SizedBox(width: 10),
            Text(
              "${paymentsRequest.length}",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AyurezeTheme.forestDeep,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: AyurezeTheme.forestDeepFill,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            getTranslated(context, AppString.payment_rs_total).toString(),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            "${SharedPreferenceHelper.getString(Preferences.currency_symbol)}$sum",
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return ClayEmptyState(
        icon: 'wallet',
        message: getTranslated(context, AppString.payments_empty) ??
            'No payments yet.');
  }

  bool _searching() => _search.text.isNotEmpty;

  Future<void> logoutUser() async {
    // Sign out of Firebase/Google too, or the next Google sign-in silently
    // reuses this account.
    await Provider.of<chat.AuthProvider>(context, listen: false)
        .handleSignOut();
    await SharedPreferenceHelper.clearPref();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (BuildContext context) => SignIn()),
      ModalRoute.withName('SignIn'),
    );
  }

  Future<BaseModel<Payment>> paymentsFunction() async {
    Payment response;
    try {
      paymentsRequest.clear();
      _userPayment.clear();
      response =
          await RestClient(await RetroApi().dioData(context)).paymentRequest();
      setState(() {
        paymentsRequest.addAll(response.paymentData!);
        _userPayment.addAll(response.paymentData!);

        sum = 0;
        for (int i = 0; i < paymentsRequest.length; i++) {
          sum += double.parse(paymentsRequest[i].amount!);
        }
      });
    } catch (error, stacktrace) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  Future<BaseModel<Payment>> allMedicinesReq() async {
    Payment response;
    try {
      paymentsRequest.clear();
      _userPayment.clear();
      response =
          await RestClient(await RetroApi().dioData(context)).paymentRequest();
      setState(() {
        paymentsRequest.addAll(response.paymentData!);
        _userPayment.addAll(response.paymentData!);

        sum = 0;
        for (int i = 0; i < paymentsRequest.length; i++) {
          sum += double.parse(paymentsRequest[i].amount!);
        }
      });
    } catch (error, stacktrace) {
      return BaseModel()..setException(ServerError.withError(error: error));
    }
    return BaseModel()..data = response;
  }

  showAlertDialog(BuildContext context) {
    Widget cancel = TextButton(
      child: Text(
        getTranslated(context, AppString.cancel_button).toString(),
        style: TextStyle(color: hintColor),
      ),
      onPressed: () {
        Navigator.pop(context);
      },
    );
    Widget okButton = TextButton(
      child: Text(
        getTranslated(context, AppString.logout_button).toString(),
        style: TextStyle(color: hintColor),
      ),
      onPressed: () {
        CommonFunction.checkNetwork().then((value) {
          if (value == true) {
            logoutUser();
          }
        });
      },
    );

    AlertDialog alert = AlertDialog(
      content: Text(
        getTranslated(context, AppString.are_you_sure_logout).toString(),
      ),
      actions: [cancel, okButton],
    );
    showPolishedDialog(
      context: context,
      builder: (BuildContext context) {
        return alert;
      },
    );
  }

  onSearchTextChanged(String text) async {
    _searchResult.clear();
    if (text.isEmpty) {
      setState(() {});
      return;
    }

    _userPayment.forEach((payment) {
      if ((payment.user?.name ?? "")
          .toLowerCase()
          .contains(text.toLowerCase())) {
        _searchResult.add(payment);
      }
    });
    setState(() {});
  }
}
