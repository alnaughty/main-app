import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/auth.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with ColorPalette {
  final DataCacher _cacher = DataCacher.instance;
  final AuthApi _api = AuthApi();
  bool isMaintenance = false;
  // late final NomnomLocationPermission _locationPermission =
  //     NomnomLocationPermission.instance;
  final FirebaseFirestoreSupport _ffs = FirebaseFirestoreSupport();
  Future<void> init() async {
    // await Future.delayed(1500.ms);
    // check remoteConfig
    final config = await _ffs.getRemoteConfig();
    ref.read(appRemoteConfigProvider.notifier).update((r) => config);
    final String? token = _cacher.getUserToken();
    setState(() {
      isMaintenance = config.isMaintenance;
    });
    if (config.isMaintenance) {
      await Fluttertoast.showToast(
        msg: "App is under maintenance, please try again later",
        gravity: ToastGravity.CENTER,
      );
      return;
    }
    if (token == null) {
      context.pushReplacement('/landing-page');
    } else {
      // print("${await FirebaseAuth.instance.currentUser?.getIdToken()}");
      print("${_cacher.getUserToken()}");
      // ;
      final UserEx<UserModel, Exception> res = await _api.getUserDetails();
      res.fold(
        (UserModel user) {
          if (user.firstname.isEmpty ||
              user.lastname.isEmpty ||
              user.email.isEmpty ||
              (user.phoneNumber == null || user.phoneNumber!.isEmpty)) {
            print("DD");
            context.pushReplacement("/account-completion-page", extra: user);
            return;
          }
          //  if (addresses.length == 1 && selectedLocation == null) {
          // ref
          //     .read(currentLocationProvider.notifier)
          //     .update((r) => addresses.first);
          // }
          ref
              .read(addressChoiceProvider.notifier)
              .update((r) => user.addresses);

          if (user.addresses.length == 1) {
            ref
                .read(currentLocationProvider.notifier)
                .update((r) => user.addresses.first);
          } else if (user.addresses.length > 1) {
            ref
                .read(defaultAddressIdProvider.notifier)
                .update((r) => user.defaultAddress);
            ref
                .read(currentLocationProvider.notifier)
                .update(
                  (r) => user.addresses
                      .where((e) => e.id == user.defaultAddress)
                      .firstOrNull,
                );
          }
          ref.read(currentUserProvider.notifier).update(user);
          context.pushReplacement("/navigation-page");
          return;
        },
        (err) {
          if (err is SocketException) {
            context.go('/no-internet-page');
            // GO TO SOCKET PAGE
          } else {
            print("DD LUGOD : $err");
            context.pushReplacement("/account-completion-page");
            return;
          }
        },
      );
      //go to validation page
      // context.go('/login-page');
    }
    // ignore: use_build_context_synchronously
  }

  // Future<void> checkLocationPermission() async {
  //   Permission.location.onGrantedCallback(() async {
  //
  //     final UserAddress? myLocation = ref.watch(selectedLocationProvider);
  //     if (myLocation == null) {
  //       await init();
  //     }
  //   }).onDeniedCallback(() async {
  //     await Fluttertoast.showToast(
  //         msg: "To ensure best user experience please enable location",
  //         toastLength: Toast.LENGTH_LONG);
  //     await openAppSettings();
  //   }).onRestrictedCallback(() async {
  //
  //     await Fluttertoast.showToast(
  //         msg: "To ensure best user experience please enable location",
  //         toastLength: Toast.LENGTH_LONG);
  //     await openAppSettings();
  //   }).onPermanentlyDeniedCallback(() async {
  //
  //     await Fluttertoast.showToast(
  //         msg: "To ensure best user experience please enable location",
  //         toastLength: Toast.LENGTH_LONG);
  //     await openAppSettings();
  //   }).request();
  //   // if (_perm.isGranted || _perm.isProvisional) {
  //   // } else {}
  //   // await _locationPermission.onGrantedCallback(onCity: (v) {
  //   //   // _firebase.listenToActiveRiders(cityName: v).listen((ondata) {
  //   //   //
  //   //   //   ref
  //   //   //       .read(currentActiveRidersStateProvider.notifier)
  //   //   //       .update((r) => ondata);
  //   //   // });
  //   // });
  // }

  @override
  void initState() {
    // WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        // await Future
        // await checkLocationPermission();
        await init();
      }
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    return Scaffold(
      body: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                "assets/images/splash_gif.gif",
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: Container(color: Colors.black.withOpacity(.2)),
            ),
            Positioned.fill(
              child: Center(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset("assets/images/logo.png", height: 135),
                    const Gap(20),
                    // const Spacer(),
                    CustomLoader(
                      color: Colors.white,
                      label: isMaintenance
                          ? "App is under maintenance"
                          : "Checking data, Please wait",
                    ),
                    // const SafeArea(
                    //     child: SizedBox(
                    //   height: 150,
                    // ))
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
