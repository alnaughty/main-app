import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:webview_flutter/webview_flutter.dart';

class OnlinePaymentPage extends StatefulWidget {
  const OnlinePaymentPage({
    super.key,
    required this.url,
    required this.onSuccess,
    required this.reshowPopup,
  });
  final String url;
  final ValueChanged<String> onSuccess;
  final Function() reshowPopup;
  @override
  State<OnlinePaymentPage> createState() => _OnlinePaymentPageState();
}

class _OnlinePaymentPageState extends State<OnlinePaymentPage> {
  late final WebViewController _controller;
  Timer? timer;
  bool hasProcessed = false;
  @override
  void initState() {
    _controller = WebViewController();
    _controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onUrlChange: (UrlChange nUrl) async {
            if (nUrl.url == null) return;
            if (hasProcessed) {
              widget.onSuccess(nUrl.url!.split('/').last);
              timer = Timer.periodic(1.seconds, (t) async {
                if (t.tick >= 10) {
                  timer?.cancel();
                  Navigator.of(context).pop();
                  await Future.delayed(1.seconds);
                  Navigator.of(context).pop();
                  widget.reshowPopup();
                }
              });
              return;
            }
            setState(() {
              hasProcessed = nUrl.url!.split('/').last == "processing";
            });
          },
        ),
      )
      ..loadRequest(widget.url.toUri);
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    timer?.cancel();
    // _controller.
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: WebViewWidget(controller: _controller),
    );
  }
}
