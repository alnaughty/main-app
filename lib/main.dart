import 'dart:io';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_notification/in_app_notification.dart';
import 'package:nomnom/app/widgets/restart_widget.dart';
import 'package:nomnom/firebase_options.dart';
import 'package:nomnom/nomnom_app.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:upgrader/upgrader.dart';

final GlobalKey<RestartWidgetState> restartKey =
    GlobalKey<RestartWidgetState>();
void main() async {
  final DataCacher cacher = DataCacher.instance;
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Upgrader().initialize();
  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.playIntegrity,
    appleProvider: AppleProvider.deviceCheck,
  );
  await cacher.init();
  await dotenv.load();
  if (Platform.isAndroid) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  runApp(
    RestartWidget(
      key: restartKey,
      child: ProviderScope(child: InAppNotification(child: NomnomApp())),
    ),
  );
}
