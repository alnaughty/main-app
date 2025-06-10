import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/online_payment.dart';
import 'package:webview_flutter/webview_flutter.dart';

// // Import for Android features.
// import 'package:webview_flutter_android/webview_flutter_android.dart';
// // Import for iOS/macOS features.
// import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';
class TransactionCallback {
  final String transactionID;
  final String refNo;
  final String message;
  final String digest;
  const TransactionCallback({
    required this.digest,
    required this.message,
    required this.refNo,
    required this.transactionID,
  });
  factory TransactionCallback.fromUrl(String url) {
    final uri = Uri.parse(url);
    return TransactionCallback(
      transactionID: uri.queryParameters["txnid"] ?? "",
      refNo: uri.queryParameters["refno"] ?? "",
      message: Uri.decodeComponent(uri.queryParameters["message"] ?? ""),
      digest: uri.queryParameters["digest"] ?? "",
    );
  }
  Map<String, String> toJson() => {
    "txn_id": transactionID,
    'ref_no': refNo,
    "message": message,
    "digest": digest,
  };

  @override
  String toString() => "${toJson()}";
}

class DragonpayPage extends StatefulWidget {
  const DragonpayPage({
    super.key,
    required this.data,
    required this.onTransactionSuccess,
  });
  final ValueChanged<TransactionCallback> onTransactionSuccess;
  final OnlinePayment data;
  @override
  State<DragonpayPage> createState() => _DragonpayPageState();
}

class _DragonpayPageState extends State<DragonpayPage> {
  late final WebViewController _controller;

  @override
  void initState() {
    _controller = WebViewController();
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onUrlChange: (UrlChange nUrl) async {
            //
            // setState(() {
            //   currentUrl = nUrl.url ?? currentUrl;
            // });
            if (nUrl.url == null) return;
            final TransactionCallback callback = TransactionCallback.fromUrl(
              nUrl.url!,
            );
            if (callback.message.isNotEmpty) {
              await Fluttertoast.showToast(
                msg: callback.message,
                toastLength: Toast.LENGTH_LONG,
                gravity: ToastGravity.CENTER,
              );
            }
            widget.onTransactionSuccess(callback);
          },
        ),
      )
      ..loadRequest(widget.data.url.toUri);
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // _controller.
    // TODO: implement dispose
    super.dispose();
  }

  late String currentUrl = widget.data.url;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Container(
            child: Stack(
              children: [
                Positioned.fill(
                  child: Container(
                    color: ColorPalette.orange,
                    child: Image.asset(
                      "assets/images/vector_background.png",
                      fit: BoxFit.fitWidth,
                      color: Colors.white.withOpacity(.5),
                    ),
                  ),
                ),
                PreferredSize(
                  preferredSize: Size.fromHeight(55),
                  child: AppBar(
                    actions: [
                      InkWell(
                        onTap: () async {
                          if (await _controller.canGoBack()) {
                            await _controller.goBack();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Text(
                            "Prev Page",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                    iconTheme: IconThemeData(color: Colors.white),
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    title: Text("Online Payment"),
                    titleTextStyle: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFamily: "Poppins",
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
