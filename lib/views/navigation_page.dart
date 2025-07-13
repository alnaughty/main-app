import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/cart_button.dart';
import 'package:nomnom/app/widgets/custom_carousel.dart';
import 'package:nomnom/app/widgets/debounced_textfield.dart';
import 'package:nomnom/models/firebase_coin.dart';
import 'package:nomnom/models/news.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/orders_providers.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/services/firebase/push_notification_handler.dart';
import 'package:nomnom/views/navigation_children/drawer_children/user_address_page.dart';
import 'package:nomnom/views/navigation_children/drawer_display.dart';
import 'package:nomnom/views/navigation_children/order_status_card.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/search_menu_page.dart';
import 'package:nomnom/views/navigation_children/show_addresses.dart';

class NavigationPage extends ConsumerStatefulWidget {
  const NavigationPage({super.key, required this.onIndexChange});
  final ValueChanged<int> onIndexChange;
  @override
  ConsumerState<NavigationPage> createState() => _NavigationPageState();
}

class _NavigationPageState extends ConsumerState<NavigationPage>
    with ColorPalette, WidgetsBindingObserver {
  final PushNotificationHandler _fcm = PushNotificationHandler.instance;
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  static final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  late final StreamSubscription _deliveryStreamSubscription;
  late final Stream<List<DeliveryModel>> _deliveryStream;
  late final StreamSubscription<FirebaseCoin> coinSubscription;
  late final Stream<FirebaseCoin> coinStream;

  initStream() {
    final UserModel? curentUser = ref.watch(currentUserProvider);
    if (curentUser == null) return;
    coinStream = _firebase.listenCoins(userID: curentUser.id);
    coinSubscription = coinStream.listen((e) {
      final data = ref.read(clientPointProvider.notifier).update((r) => e);
    });
    _deliveryStream = _firebase.listenToDeliveries(
      value: curentUser.id,
      key: "user_id",
    );
    _deliveryStreamSubscription = _deliveryStream.listen((r) {
      final data = ref
          .read(activeOrdersProvider.notifier)
          .update(
            r
                .where(
                  (e) =>
                      e.deliveryDate.isSameDay(DateTime.now()) && e.status < 5,
                )
                .toList(),
          );
    });
  }

  // Future<void> initialLocation() async {
  //   final bool isGranted = await _locationPermission.locationIsGranted;

  //   if (!isGranted) {
  //     // final UserAddress? selectedLocation = ref.read(currentLocationProvider);
  //     final List<UserAddress> addresses = ref.read(addressChoiceProvider) ?? [];
  //     final UserModel? currentUser = ref.read(currentUserProvider);
  //     if (addresses.isEmpty) {
  //       ref.read(currentLocationProvider.notifier).update(
  //             (state) => null,
  //           );
  //       ref.read(defaultAddressIdProvider.notifier).update((r) => null);
  //     } else if (addresses.length == 1) {
  //       ref.read(currentLocationProvider.notifier).update(
  //             (state) => addresses.first,
  //           );
  //       ref
  //           .read(defaultAddressIdProvider.notifier)
  //           .update((r) => addresses.first.id);
  //     } else {
  //       ref.read(currentLocationProvider.notifier).update(
  //             (state) => addresses.last,
  //           );
  //       ref
  //           .read(defaultAddressIdProvider.notifier)
  //           .update((r) => addresses.last.id);
  //     }
  //     return;
  //   }
  //
  //   await _locationPermission.onGrantedCallback(
  //     addressCallback: (v) async {
  //       ref.read(currentLocationProvider.notifier).update(
  //             (state) => v,
  //           );
  //       ref.read(defaultAddressIdProvider.notifier).update((r) => v.id);
  //       _firebase.listenToActiveRiders(cityName: v.city).listen((ondata) {
  //         ref
  //             .read(currentActiveRidersStateProvider.notifier)
  //             .update((r) => ondata);
  //       });
  //       final user = ref.read(currentUserProvider);
  //       if (user == null) return;
  //       ref.invalidate(currentActiveRiders);
  //       await _appApi.areaSettings(city: v.city).then(
  //         (v) {
  //           ref.read(areaSettingsProvider.notifier).update((r) => v);
  //         },
  //       );
  //     },
  //   );
  //   // await _locationPermission.onGrantedCallback(onCity: (v) {

  //   // });
  // }

  // @override
  // void didChangeAppLifecycleState(AppLifecycleState state) async {
  //   if (state == AppLifecycleState.resumed) {
  //     // App is returning to foreground
  //     final UserAddress? myLocation = ref.watch(currentLocationProvider);
  //     if (myLocation == null) {
  //       await initialLocation();
  //     }
  //   } else if (state == AppLifecycleState.paused) {}
  // }

  // Future<void> initFCMListener() async {
  //   await _fcm.initialize((
  //     bool f,
  //   ) async {
  //     if (f) {
  //       await _fcm.onMessageListen(context, onOrderReceived: () {
  //
  //         // ref.invalidate(futureActiveOrderProvider);
  //         // ref.invalidate(futureHistoryOrderProvider);
  //       });
  //     }
  //   }, onFcmTokenCreated: (String token) async {
  //     final currentUser = ref.watch(currentUserProvider);
  //     if (currentUser == null) return;
  //     await _firebase.addFcmToken(currentUser.id, token);
  //     final tokens = await _firebase.getTokens(currentUser.id);
  //   });
  // }

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // await initialLocation();
      initStream();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _deliveryStreamSubscription.cancel();
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    final msEpoch = DateTime.now().microsecondsSinceEpoch;
    // ref.watch(futureClientPointsProvider);
    final UserAddress? myLocation = ref.watch(currentLocationProvider);
    final currentCity = ref.watch(currentCityProvider);
    final Size size = MediaQuery.of(context).size;
    final List<UserAddress>? addresses = ref.watch(addressChoiceProvider);
    final restaurantResult = ref.watch(navigationRestaurantFutureProvider(1));
    final newsResult = ref.watch(newsFutureProvider);
    // final bool showAddress = ref.watch(addressVisibilityProvider);
    final appbarTag = 'navigation-appbar-$msEpoch';
    ref.watch(currentActiveRiders);
    return PopScope(
      canPop: false,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          drawer: DrawerDisplay(),
          body: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: Column(
              children: [
                Material(
                  color: Colors.transparent,
                  elevation: 0,
                  child: Container(
                    width: double.infinity,
                    // padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: orangePalette,
                      // image: const DecorationImage(
                      //   fit: BoxFit.cover,
                      //   image: AssetImage(
                      //     "assets/images/vector_background.png",
                      //   ),
                      // ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            "assets/images/vector_background.png",
                            color: Colors.white.withOpacity(.5),
                            fit: BoxFit.cover,
                          ),
                        ),
                        Column(
                          children: [
                            PreferredSize(
                              preferredSize: Size.fromHeight(56),
                              child: AppBar(
                                iconTheme: IconThemeData(color: Colors.white),
                                backgroundColor: Colors.transparent,
                                elevation: 0,
                                title: InkWell(
                                  onTap: () async {
                                    if (addresses == null) {
                                      await Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              UserAddressPage(),
                                        ),
                                      );
                                    } else {
                                      await showModalBottomSheet(
                                        context: context,
                                        isScrollControlled: true,
                                        constraints: BoxConstraints(
                                          maxHeight: size.height * .5,
                                        ),
                                        useSafeArea: true,
                                        builder: (_) => ShowAddresses(),
                                      );
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (myLocation == null) ...{
                                            Text(
                                              "Select location",
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            Text(
                                              "No location, please select or add",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w500,
                                                color: Colors.white,
                                              ),
                                            ),
                                          } else ...{
                                            Text(
                                              "${myLocation.barangay}, ${myLocation.city}, ${myLocation.state}",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            ConstrainedBox(
                                              constraints: BoxConstraints(
                                                maxWidth: size.width * .35,
                                              ),
                                              child: Text(
                                                myLocation.city
                                                    .capitalizeWords(),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          },
                                        ],
                                      ),
                                      // if (addresses != null &&
                                      //     myLocation != null) ...{
                                      //   const Gap(10),
                                      //   Icon(
                                      //     Icons.keyboard_arrow_down_rounded,
                                      //     color: Colors.white,
                                      //   )
                                      // }
                                    ],
                                  ),
                                ),
                                centerTitle: false,
                                actions: [
                                  CartButton(
                                    badgeColor: red,
                                    mainColor: Colors.black,
                                    textColor: Colors.white,
                                  ),
                                  const Gap(10),
                                ],
                              ),
                            ),
                            const Gap(10),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: DebouncedTextField(
                                textColor: Colors.white,
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: Colors.white.withOpacity(1),
                                ),
                                hintText: "Search for stores/menu",
                                onDebouncedChange: (text) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => SearchMenuPage(
                                        keyword: text,
                                        classification: null,
                                        type: 3,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const Gap(15),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // const Gap(20),
                // // CAROUSEL FOR NEWS
                // Container(
                //   width: double.infinity,
                //   height: 200,
                //   color: Colors.red,
                // ),
                const Gap(25),
                CustomCarousel(),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 0,
                  ),
                  child: Column(
                    children: [
                      ///didi an news

                      ///
                      OrderStatusCard(),

                      GestureDetector(
                        onTap: () {
                          widget.onIndexChange(1);
                          // context.push(
                          //   '/navigation-page/restaurant-listing-page/1/$appbarTag',
                          // );
                        },
                        child: SizedBox(
                          width: double.infinity,
                          height: 150,
                          child: Stack(
                            children: [
                              Positioned(
                                top: 20,
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: orangePalette,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "nom nom",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              height: 1,
                                            ),
                                          ),
                                          Text(
                                            "Food Delivery",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 22,
                                              height: 1,
                                            ),
                                          ),
                                          Text(
                                            "We deliver your cravings",
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Spacer(),
                                      restaurantResult.when(
                                        skipLoadingOnRefresh: true,
                                        skipLoadingOnReload: true,
                                        data: (list) {
                                          return Text(
                                            "${list.length} Restaurants",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          );
                                        },
                                        error: (error, s) => Container(),
                                        loading: () => Container(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                bottom: 10,
                                child: Image.asset(
                                  "assets/images/food_delivery.png",
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Gap(5),
                      // GestureDetector(
                      //   onTap: () {
                      //     context.push(
                      //       '/navigation-page/restaurant-listing-page/2/$appbarTag',
                      //     );
                      //   },
                      //   child: SizedBox(
                      //     width: double.infinity,
                      //     height: 150,
                      //     child: Stack(
                      //       children: [
                      //         Positioned(
                      //           top: 20,
                      //           bottom: 0,
                      //           left: 0,
                      //           right: 0,
                      //           child: Container(
                      //             padding: const EdgeInsets.all(20),
                      //             width: double.infinity,
                      //             decoration: BoxDecoration(
                      //               color: orangePalette,
                      //               borderRadius: BorderRadius.circular(6),
                      //             ),
                      //             child: Column(
                      //               crossAxisAlignment:
                      //                   CrossAxisAlignment.start,
                      //               mainAxisAlignment: MainAxisAlignment.center,
                      //               children: [
                      //                 Text(
                      //                   "nom nom",
                      //                   style: TextStyle(
                      //                       color: Colors.white,
                      //                       fontWeight: FontWeight.w600,
                      //                       height: 1),
                      //                 ),
                      //                 Text(
                      //                   "Food Pickup",
                      //                   style: TextStyle(
                      //                       color: Colors.white,
                      //                       fontWeight: FontWeight.w600,
                      //                       fontSize: 22,
                      //                       height: 1),
                      //                 ),
                      //                 const Spacer()
                      //               ],
                      //             ),
                      //           ),
                      //         ),
                      //         Positioned(
                      //           right: 0,
                      //           child: Image.asset(
                      //             "assets/images/food_pick-up.png",
                      //             height: 120,
                      //             fit: BoxFit.fitHeight,
                      //           ),
                      //         )
                      //       ],
                      //     ),
                      //   ),
                      // ),
                      // const Gap(5),
                      GestureDetector(
                        onTap: () async {
                          // widget.onIndexChange(2);
                          await Fluttertoast.showToast(msg: "Coming Soon");
                          // context.push(
                          //   '/navigation-page/restaurant-listing-page/2/$appbarTag',
                          // );
                        },
                        child: SizedBox(
                          width: double.infinity,
                          height: 150,
                          child: Stack(
                            children: [
                              Positioned(
                                top: 20,
                                bottom: 0,
                                left: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(20),
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: orangePalette,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "nom nom",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          height: 1,
                                        ),
                                      ),
                                      Text(
                                        "Pabili",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 22,
                                          height: 1,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        "Coming Soon",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 0,
                                child: Image.asset(
                                  "assets/images/pabili.png",
                                  height: 120,
                                  fit: BoxFit.fitHeight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // GridView.count(
                      //   mainAxisSpacing: 20,
                      //   crossAxisSpacing: 20,
                      //   crossAxisCount: 2,
                      //   shrinkWrap: true,
                      //   childAspectRatio: 1.35,
                      //   padding: const EdgeInsets.all(0),
                      //   physics: const NeverScrollableScrollPhysics(),
                      //   children: [
                      //     card(
                      //       imagePath: "assets/images/food_pick-up.png",
                      //       title: "nom nom",
                      //       label: "Food\nPick-Up",
                      //       onTap: () async {
                      //         context.push(
                      //           '/navigation-page/restaurant-listing-page/2/$appbarTag',
                      //         );
                      //       },
                      //     ),
                      //     card(
                      //       imagePath: "assets/images/grocery.png",
                      //       title: "Coming Soon",
                      //       subLabel: "nom nom",
                      //       label: "Grocery",
                      //     ),
                      //     card(
                      //       imagePath: "assets/images/medicine.png",
                      //       title: "Coming Soon",
                      //       subLabel: "nom nom",
                      //       label: "Medicine",
                      //     ),
                      //     card(
                      //       imagePath: "assets/images/document.png",
                      //       title: "Coming Soon",
                      //       subLabel: "nom nom",
                      //       label: "Document",
                      //     ),
                      //   ],
                      // )
                    ],
                  ),
                ),
                const SafeArea(top: false, child: SizedBox(height: 20)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  card({
    required String imagePath,
    required String title,
    required String label,
    String? subLabel,
    Function()? onTap,
  }) => GestureDetector(
    onTap: onTap,
    child: LayoutBuilder(
      builder: (context, c) => SizedBox(
        width: c.maxWidth,
        height: c.maxHeight,
        child: Stack(
          children: [
            Positioned(
              top: 10,
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 15,
                ),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: orangePalette,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ),
                    const Spacer(),
                    if (subLabel != null) ...{
                      Text(
                        subLabel,
                        style: TextStyle(
                          height: 1,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: Colors.white,
                        ),
                      ),
                    },
                    Text(
                      label,
                      style: TextStyle(
                        height: 1,
                        fontWeight: FontWeight.w600,
                        fontSize: 20,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(top: 0, right: 5, child: Image.asset(imagePath)),
          ],
        ),
      ),
    ),
  );
}
