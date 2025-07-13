import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/online_payment_page.dart';

class PaymentData {
  final bool isPaid;
  final String paymentMethod;
  const PaymentData({required this.isPaid, required this.paymentMethod});
}

class PlatformOnlinePaymentButton extends StatefulWidget {
  const PlatformOnlinePaymentButton({
    super.key,
    required this.isValid,
    required this.onSuccess,
    required this.userID,
    required this.reshow,
    required this.isPayable,
    required this.total,
    required this.onFail,
  });
  final int userID;
  final bool Function() isValid;
  final VoidCallback onFail;
  final Function(String, String) onSuccess;
  final double total;
  final VoidCallback reshow;
  final Future<bool> Function() isPayable;

  @override
  State<PlatformOnlinePaymentButton> createState() =>
      _PlatformOnlinePaymentButtonState();
}

class _PlatformOnlinePaymentButtonState
    extends State<PlatformOnlinePaymentButton> {
  late final externalID =
      "nomnom-${widget.userID}-${DateTime.now().microsecondsSinceEpoch}";
  final String _apiKey =
      "xnd_production_YcS0n0hXkJRTsSh7KRsNhD47HqCKFnEX5MQKjOaBPUtWItwiObaCPPgSWdxE4q";
  // "xnd_development_dWK4CO8zY41fw36Yg9snUpx4nOlY4wCLI1gwe0vD9mTTsEAdSLqhpM58ve7"; //secret_key

  Future<void> xenditCreateLink() async {
    try {
      const String password = ""; // Empty password for Xendit
      String basicAuth =
          'BASIC ${base64Encode(utf8.encode('$_apiKey:$password'))}';
      final response = await http.post(
        "https://api.xendit.co/v2/invoices".toUri,
        headers: {"Authorization": basicAuth, 'Accepts': 'application/json'},
        body: {
          "amount": widget.total.toStringAsFixed(2),
          "external_id": externalID,
        },
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => OnlinePaymentPage(
              reshowPopup: widget.reshow,
              url: data['invoice_url'],
              onSuccess: (String txID) {
                widget.onSuccess(txID, externalID);
              },
            ),
          ),
        );
        return;
      }
      widget.onFail();
    } catch (e) {
      widget.onFail();
      return;
    }
  }

  Future<void> pay() async {
    await xenditCreateLink();

    // final AuthenticationResult res =
    //     await xendit.createAuthentication("", amount: 1, currency: 'PHP');
    //
  }

  @override
  void initState() {
    // if (Platform.isAndroid) {
    //   _preparePaymentResultStream();
    // }
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // _paymentResultSubscription?.cancel();
    // _paymentResultSubscription = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialButton(
      onPressed: () async {
        final bool r = widget.isValid();
        if (!r) {
          return;
        }
        final bool checkoutPassed = await widget.isPayable();
        if (!checkoutPassed) return;
        await pay();
        // final result = await payClient.showPaymentSelector(
        //   Platform.isAndroid
        //       ? PayProvider.google_pay
        //       : PayProvider.apple_pay,
        //   widget.items,
        // );
        // return;
        // if (Platform.isIOS) {
        //   widget.onResult(result);
        // }
      },
      height: 50,
      color: ColorPalette.orange,
      elevation: 0,
      child: Center(
        child: Text(
          "Place Order",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
