import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:lottie/lottie.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/routes.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/providers/whitelist_provider.dart';
import 'package:nomnom/services/api/app.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/services/firebase/push_notification_handler.dart';
import 'package:nomnom/views/navigation_children/drawer_children/orders_page.dart';
import 'package:nomnom/views/navigation_children/drawer_children/user_address_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page.dart';
import 'package:nomnom/views/navigation_page.dart';
import 'package:upgrader/upgrader.dart';
import 'package:version/version.dart';

class _CustomIOSStore extends UpgraderStore {
  @override
  String get appStoreListingURL =>
      'https://apps.apple.com/us/app/nom-nom-delivery/id6739423049';

  @override
  Future<UpgraderVersionInfo> getVersionInfo({
    required UpgraderState state,
    required Version installedVersion,
    required String? country,
    required String? language,
  }) async {
    return UpgraderVersionInfo(
      appStoreListingURL: appStoreListingURL,
      releaseNotes: 'New features and bug fixes!',
    );
  } // <-- Replace with your real App ID
}

// class _CustomAndroidStore extends UpgraderStore {
//   @override
//   String get playStoreListingURL
//   @override
//   Future<UpgraderVersionInfo> getVersionInfo({
//     required UpgraderState state,
//     required Version installedVersion,
//     required String? country,
//     required String? language,
//   }) {
//     // TODO: implement getVersionInfo
//     throw UnimplementedError();
//   }
// }

class NewNavigationPage extends ConsumerStatefulWidget {
  const NewNavigationPage({super.key, this.index = 0});
  final int index;
  @override
  ConsumerState<NewNavigationPage> createState() => _NewNavigationPageState();
}

class _NewNavigationPageState extends ConsumerState<NewNavigationPage>
    with ColorPalette, SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final PushNotificationHandler _fcm = PushNotificationHandler.instance;
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  static final AppApi _appApi = AppApi();
  static final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  bool hasFetchedLocation = false;
  Future<void> initFCMListener() async {
    await _fcm.initialize(
      (bool f) async {
        if (f) {
          await _fcm.onMessageListen(context, onOrderReceived: () {});
        }
      },
      onFcmTokenCreated: (String token) async {
        final currentUser = ref.read(currentUserProvider);
        if (currentUser == null) return;
        await _firebase.addFcmToken(currentUser.id, token);
      },
    );
  }

  cartListen() {
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;
    _firebase.listenToCart(userID: currentUser.id).listen((cart) {
      ref
          .read(currentUserCartProvider.notifier)
          .update(cart.where((e) => e.isVisible).toList());
    });
  }

  initializeLocation() {
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;
    final d = currentUser.addresses
        .where((e) => e.id == currentUser.defaultAddress)
        .firstOrNull;
    ref
        .read(addressChoiceProvider.notifier)
        .update((r) => currentUser.addresses);
    ref.read(currentLocationProvider.notifier).update((r) => d);
    hasFetchedLocation = true;
    if (mounted) setState(() {});
  }

  late int currentIndex = widget.index;
  late final List<Widget> _contents = [
    NavigationPage(
      onIndexChange: (i) async {
        setState(() {
          currentIndex = i;
        });
        await _contrller.animateToPage(
          i,
          duration: 600.ms,
          curve: Curves.linearToEaseOut,
        );
      },
    ),
    RestaurantPage(serviceID: 1, returnable: false, tagName: ""),
    // PabiliMain(),
    OrdersPage(
      returnable: false,
      changeNav: (int i) async {
        setState(() {
          currentIndex = i;
        });
        await _contrller.animateToPage(
          i,
          duration: 600.ms,
          curve: Curves.linearToEaseOut,
        );
      },
    ),
  ];
  late final PageController _contrller = PageController(
    initialPage: currentIndex,
  );

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Upgrader().initialize();
      initializeLocation();
      cartListen();
      await Future.value([initFCMListener()]);
      // initStream();

      // await _fcm.initialize();
      // await initialLocation();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _contrller.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came to foreground
      WidgetsBinding.instance.addPostFrameCallback((f) async {
        // await initialLocation();
      });
    } else if (state == AppLifecycleState.paused) {
      // App is in background
    }
  }

  static final RouteConfig _config = RouteConfig.instance;
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.sizeOf(context);
    final UserAddress? selectedLocation = ref.watch(currentLocationProvider);
    ref.watch(whiteListProvider);
    final List<UserAddress> addresses = ref.watch(addressChoiceProvider) ?? [];
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }

    ref.watch(currentActiveRiders);
    if (!hasFetchedLocation) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator.adaptive()),
      );
    }
    return UpgradeAlert(
      upgrader: Upgrader(
        storeController: UpgraderStoreController(
          onAndroid: () => UpgraderPlayStore(),
          oniOS: () => UpgraderAppStore(),
        ),
        willDisplayUpgrade:
            ({
              required bool display,
              String? installedVersion,
              UpgraderVersionInfo? versionInfo,
            }) {
              print('Will display upgrade: $display');
              print('Installed: $installedVersion');
              print('Store version: ${versionInfo?.appStoreListingURL}');
            },
        debugDisplayAlways: false, // Always show for testing
      )..initialize(),

      showIgnore: false,
      showLater: false,
      dialogStyle: Platform.isIOS
          ? UpgradeDialogStyle.cupertino
          : UpgradeDialogStyle.material,
      shouldPopScope: () => false,
      navigatorKey: _config.router.routerDelegate.navigatorKey,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Scaffold(
              body: PageView.builder(
                physics: const NeverScrollableScrollPhysics(),
                controller: _contrller,
                itemBuilder: (_, i) => _contents[i],
              ),
              bottomNavigationBar: BottomNavigationBar(
                backgroundColor: Colors.white,
                selectedItemColor: orangePalette,
                showUnselectedLabels: true,
                showSelectedLabels: true,
                selectedLabelStyle: TextStyle(
                  color: orangePalette,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                unselectedLabelStyle: TextStyle(
                  color: Color(0xFF110000).withOpacity(.3),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
                unselectedItemColor: Color(0xFF110000).withOpacity(.3),
                onTap: (e) async {
                  setState(() {
                    currentIndex = e;
                  });
                  await _contrller.animateToPage(
                    e,
                    duration: 600.ms,
                    curve: Curves.linearToEaseOut,
                  );
                },
                currentIndex: currentIndex,
                items: [
                  BottomNavigationBarItem(
                    icon: ImageIcon(AssetImage("assets/icons/home2.png")),
                    label: "Home",
                  ),
                  BottomNavigationBarItem(
                    icon: ImageIcon(AssetImage("assets/icons/food.png")),
                    label: "Food",
                  ),
                  // BottomNavigationBarItem(
                  //     icon: ImageIcon(
                  //       AssetImage("assets/icons/pabili.png"),
                  //     ),
                  //     label: "Pabili"),
                  BottomNavigationBarItem(
                    icon: ImageIcon(AssetImage("assets/icons/orders.png")),
                    label: "Orders",
                  ),
                ],
              ),
            ),
          ),
          AnimatedPositioned(
            width: hasFetchedLocation && selectedLocation == null
                ? size.width
                : 0,
            height: hasFetchedLocation && selectedLocation == null
                ? size.height
                : 0,
            duration: 400.ms,
            child: Material(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white,
                ),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Lottie.asset(
                                  "assets/images/location.json",
                                  height: size.height * .3,
                                ),
                              ),
                              const Gap(20),
                              Text(
                                "Select address on the next screen or allow location access for:",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const Gap(15),
                              ListTile(
                                contentPadding: EdgeInsets.all(0),
                                leading: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: ColorPalette.sgrey.hasOpacity(.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.motorcycle),
                                ),
                                titleTextStyle: TextStyle(
                                  fontFamily: "Poppins",
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                                title: Text(
                                  "Finding the best retaurants near you",
                                ),
                              ),
                              ListTile(
                                contentPadding: EdgeInsets.all(0),
                                leading: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: ColorPalette.sgrey.hasOpacity(.2),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(Icons.store),
                                ),
                                titleTextStyle: TextStyle(
                                  fontFamily: "Poppins",
                                  color: Colors.black,
                                  fontWeight: FontWeight.w600,
                                ),
                                title: Text(
                                  "Faster and more accurate delivery",
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Gap(10),
                      MaterialButton(
                        elevation: 0,
                        height: 55,
                        color: ColorPalette.orange,
                        onPressed: () async {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => UserAddressPage(),
                            ),
                          );
                        },
                        child: Center(
                          child: Text(
                            "Continue",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
