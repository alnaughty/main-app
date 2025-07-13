// import 'dart:isolate';

import 'dart:isolate';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/extensions/duration.dart';
import 'package:nomnom/app/extensions/geo_point_ext.dart';
import 'package:nomnom/app/extensions/int_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/custom_radio_button.dart';
import 'package:nomnom/app/widgets/has_cutlery_switcher.dart';
import 'package:nomnom/app/widgets/quantity_button.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/cart/checkout_data.dart';
import 'package:nomnom/models/cart/delivery_pricing.dart';
import 'package:nomnom/models/cart/delivery_type.dart';
import 'package:nomnom/models/cart/menu_options/selected_option.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/merchant/merchant.dart';
import 'package:nomnom/models/merchant/operating_day.dart';
import 'package:nomnom/models/merchant/promo.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/drawer_display.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/merchant_promo_codes.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details.dart';

class PortAndVal<T> {
  final T value;
  final SendPort port;
  const PortAndVal({required this.port, required this.value});
}

class CartMenuListing extends ConsumerStatefulWidget {
  const CartMenuListing({super.key, required this.onCheckout});
  // final ValueChanged<List<CartModel>> selectedCart;
  final ValueChanged<CheckoutData> onCheckout;
  @override
  ConsumerState<CartMenuListing> createState() => CartMenuListingState();
}

class CartMenuListingState extends ConsumerState<CartMenuListing>
    with ColorPalette {
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
  final CartApi _api = CartApi();
  bool hasUtensils = true;
  CartModel? selectedCartModel;
  DeliveryPricing? selectedPricing;
  late DeliveryType selectedDeliveryType = deliveryType.first;
  final List<DeliveryType> deliveryType = [
    DeliveryType(
      id: 1,
      photoPath: "assets/images/food_delivery.png",
      title: "Food Delivery",
    ),
    DeliveryType(
      id: 2,
      photoPath: "assets/images/food_pick-up.png",
      title: "Food Pick-up",
    ),
  ];
  final DateFormat format = DateFormat('MMM. dd');
  DateTime deliveryDate = DateTime.now().toLocal();
  TimeOfDay deliveryTime = TimeOfDay.now();
  double calculateDeliveryFee({required GeoPoint store}) {
    final double totalDistance = calculateTotalDistance(store: store);

    final settings = ref.read(areaSettingsProvider);
    if (settings != null) {
      final double dst = calculateTotalDistance(store: store);

      double ratePerKm = 0;
      if (dst < settings.setting.applicableDistance) {
        ratePerKm =
            settings.setting.deliveryBaseFare +
            (dst * settings.setting.deliveryRatePerKm);
      } else {
        ratePerKm =
            settings.setting.deliveryBaseFare +
            (dst * settings.setting.deliveryRatePerKmBeyond);
      }

      //
      return (ratePerKm).ceilToDouble();
    }
    //
    return 0.0;
  }

  double calculateTotalDistance({required GeoPoint store}) {
    final deliveryAddress = ref.watch(currentLocationProvider);
    if (deliveryAddress == null) {
      Fluttertoast.showToast(msg: "Enable Location");
      return 0.0;
    }
    double totalDistance = 0.0;
    double distance = store.calculateDistance(deliveryAddress.coordinates);
    totalDistance += distance;
    double averageDistance = totalDistance;
    return averageDistance;
  }

  int calculateAverageETA({required GeoPoint store, double speed = 30}) {
    // if (stores.isEmpty) {
    //   throw ArgumentError("At least one store is required.");
    // }
    final deliveryAddress = ref.watch(currentLocationProvider);
    if (deliveryAddress == null) {
      Fluttertoast.showToast(msg: "Enable Location");
      throw "";
    }
    // double totalDistance = calculateTotalDistance(store: store);
    double eta = store.calculateETAMinutes(
      deliveryAddress.coordinates,
      speed: speed,
    );
    int maxPrice = 0;
    if (selectedCartModel != null) {
      maxPrice = selectedCartModel!.items
          .map((e) => e.prepTime)
          .toList()
          .reduce((curr, next) => curr > next ? curr : next);
    }
    // [].reduce(max);

    // totalDistance += distance;
    // for (var store in stores) {

    // }
    // double averageDistance = totalDistance;
    return (eta + maxPrice).ceil();
  }

  int calculateETA(double distance, double speed) {
    // ETA = Distance / Speed
    // Speed is assumed in km/h, so ETA will be in hours
    return ((distance / speed) * 1000).ceil();
  }

  late String selectedItemUnavailability = unavialbleList.first;
  final List<String> unavialbleList = [
    "Remove it from my order",
    "Cancel entire order",
  ];
  bool isPreorder = false;
  double calculateOptions(List<SelectedOptionCat> cats) {
    double s = 0.0;
    for (SelectedOptionCat cat in cats) {
      for (SelectedOption opt in cat.options) {
        s += (opt.suboption?.price ?? opt.price ?? 0);
      }
    }
    return s;
  }

  double _calculateSubtotal(double markupRate, CartItem item) {
    // return 0;
    double subtotal = 0;

    /// option block
    for (SelectedOptionCat cat in item.options) {
      if (cat.options.isNotEmpty) {
        for (SelectedOption opt in cat.options) {
          subtotal +=
              ((opt.suboption?.price ?? opt.price ?? 0) * (1 + markupRate))
                  .ceilToDouble();
          // if (opt.suboption == null) {
          //   subtotal += ((opt.price ?? 0) * (1 + (markupRate)));
          // } else {
          //   subtotal += ((opt.suboption?.price ?? 0) * (1 + (markupRate)));
          // }
        }
      }
    }

    ///
    ///
    /// variant/ price block

    final double markedUpPrice =
        ((item.selectedVariant?.price ?? item.rawPrice) * (1 + markupRate))
            .ceilToDouble();

    return ((subtotal + markedUpPrice) * item.quantity).ceilToDouble();
  }

  // double _calcMarkups() {}
  double _calculateTotalMarkups(CartModel model, double markupRate) {
    if (selectedDeliveryType.id == 1) return 0;
    double total = 0.0;
    for (CartItem item in model.items) {
      double optionSum = item.options
          .map(
            (e) => e.options.map((ee) => ee.suboption?.price ?? ee.price ?? 0),
          )
          .toList()
          .fold(
            0,
            (prev, curr) => double.parse((prev + curr.first).toString()),
          );

      // total += (item.rawPrice * markupRate) +
      //     (item.options
      //         .map(
      //             (e) => e.options.map((ee) => ee.suboption?.price ?? ee.price))
      //         .fold(0, (a, b) => a + b));
    }
    return total;
  }

  double calculateTotalSubtotal(CartModel cartModel) {
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final markUpRate = selectedDeliveryType.id == 1
        ? settings == null
              ? .03
              : settings.setting.markupRate / 100
        : 0.0;
    // double subtotal = 0;

    final double merchantTotal = cartModel.items.fold(0, (subtotal, cartItem) {
      final newSubtotal = _calculateSubtotal(markUpRate, cartItem);
      // cartItem.quantity *
      //     ((cartItem.rawPrice + calculateOptions(cartItem.options)) *
      //         (1 + markUpRate))
      return subtotal + newSubtotal;
    });
    return merchantTotal;
  }

  int determineOrderTime(Merchant store) {
    final now = DateTime.now();
    final startTime = store.currentSchedule.startTime.toTimeOfDay.toDateTime();
    final endTime = store.currentSchedule.endTime.toTimeOfDay.toDateTime();
    if (now.isAfter(startTime) && now.isBefore(endTime)) {
      return 0; // now
    } else if (now.isBefore(startTime)) {
      return 1; // later
    } else if (now.isAfter(endTime)) {
      return 2; // tomorrow
    }

    return 2;
  }

  int getNextOperatingDay(Merchant store) {
    final now = DateTime.now();
    final currentDayOfWeek = now.weekday; // 1 (Monday) to 7 (Sunday)
    final List<OperatingDay> operatingDays = store.operatingDays;

    // Filter only enabled operating days
    final activeDays = operatingDays.where((day) => day.enable).toList();

    // Sort by dayOfWeek
    activeDays.sort((a, b) => a.day.compareTo(b.day));

    // Find the next valid operating day
    for (var day in activeDays) {
      if (day.day == currentDayOfWeek) {
        // Include the current day if within operating hours
        if (now.isBefore(day.endTime.toDateTime())) {
          return 0; // Operating today
        }
      } else if (day.day > currentDayOfWeek) {
        // Future days in the current week
        return day.day - currentDayOfWeek;
      }
    }

    // If no day in the current week, wrap around to the next week
    if (activeDays.isNotEmpty) {
      final firstDay = activeDays.first;
      return (7 - currentDayOfWeek) + firstDay.day;
    }

    // Return 0 if no operating days are enabled
    return 0;
  }

  int? next;
  int? orderTime;
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {});
    // TODO: implement initState
    super.initState();
  }

  selectCart(UserAddress loc, CartModel cartModel) {
    if (cartModel.merchant.city.mergedIds.contains(loc.cityID)) {
      selectedCartModel = cartModel;
      final double subtotal = calculateTotalSubtotal(cartModel);

      // final double total = cal
      final double deliveryFee = calculateDeliveryFee(
        store: cartModel.merchant.coordinates,
      );
      final f = DeliveryPricing(
        totalItemMarkup: 0,
        promoCode: "",
        deliveryFee: deliveryFee,
        promoDeduction: 0,
        subtotal: subtotal,
        total: subtotal + deliveryFee,
      );
      selectedPricing = f;
      next = getNextOperatingDay(selectedCartModel!.merchant);
      orderTime = determineOrderTime(selectedCartModel!.merchant);
    }
  }

  @override
  Widget build(BuildContext context) {
    // if (selectedCartModel != null) {
    //
    // }
    final UserAddress? loc = ref.watch(currentLocationProvider);

    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final markUpRate = settings == null
        ? .03
        : settings.setting.markupRate / 100;
    // late bool isDeliveryDateTimeNow =
    //     deliveryTime.toDateTime().isSameDay(DateTime.now());
    // final result = ref.watch(futureCartProvider);
    final riders = ref.watch(currentActiveRiders);
    // final ridersListenable = ref.watch(currentActiveRidersStateProvider);
    // ref.watch(futureCartProvider);
    final cartData = ref.watch(currentUserCartProvider).toList();

    if (cartData.length == 1 && selectedCartModel == null) {
      if (loc != null &&
          cartData.first.merchant.city.mergedIds.contains(loc.cityID)) {
        selectCart(loc, cartData.first);
        print("${cartData.first.merchant.city.mergedIds.contains(loc.cityID)}");
      }
      print("DAS");
      // if (loc != null && loc.cityID == cartData.first.merchant.city.id) {
      //   selectCart(loc, cartData.first);
      //   // selectedCartModel = cartData.first;
      //   // final double subtotal = calculateTotalSubtotal(cartData.first);
      //   // // final double total = cal
      //   // final double deliveryFee =
      //   //     calculateDeliveryFee(store: cartData.first.merchant.coordinates);
      //   // final f = DeliveryPricing(
      //   //   totalItemMarkup: 0,
      //   //   promoCode: "",
      //   //   deliveryFee: deliveryFee,
      //   //   promoDeduction: 0,
      //   //   subtotal: subtotal,
      //   //   total: subtotal + deliveryFee,
      //   // );
      //   // selectedPricing = f;
      //   // next = getNextOperatingDay(selectedCartModel!.merchant);
      //   // orderTime = determineOrderTime(selectedCartModel!.merchant);
      // }
    } else if (cartData.isEmpty) {
      selectedPricing = null;
      selectedCartModel = null;
    }
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                // selected Delivery Type
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      Image.asset(selectedDeliveryType.photoPath, height: 100),
                      const Gap(10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "nom nom",
                              style: TextStyle(
                                fontSize: 12,
                                height: 1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              selectedDeliveryType.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Divider(color: grey),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.access_time,
                                            color: orangePalette,
                                            size: 20,
                                          ),
                                          const Gap(10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                if (selectedCartModel !=
                                                    null) ...{
                                                  Text(
                                                    isPreorder ||
                                                            selectedDeliveryType
                                                                    .id ==
                                                                2
                                                        ? selectedDeliveryType
                                                                      .id ==
                                                                  2
                                                              ? "Pick-up"
                                                              : "Pre-order"
                                                        : calculateAverageETA(
                                                                store: selectedCartModel!
                                                                    .merchant
                                                                    .coordinates,
                                                              )
                                                              .toDuration()
                                                              .etaFormatDuration(),
                                                    // ",",
                                                    style: TextStyle(
                                                      color: orangePalette,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                } else ...{
                                                  Text(
                                                    "-- min(s)",
                                                    // ",",
                                                    style: TextStyle(
                                                      color: orangePalette,
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                },
                                                if (isPreorder ||
                                                    selectedDeliveryType.id ==
                                                        2) ...{
                                                  Text.rich(
                                                    TextSpan(
                                                      text: format
                                                          .format(deliveryDate)
                                                          .toUpperCase(),
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                      children: [
                                                        TextSpan(
                                                          text:
                                                              " (${deliveryTime.format(context)})",
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.black
                                                                .withOpacity(
                                                                  .5,
                                                                ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  // Text(
                                                  // format
                                                  //     .format(deliveryDate)
                                                  //     .toUpperCase(),
                                                  // style: TextStyle(
                                                  //   fontSize: 12,
                                                  //   fontWeight: FontWeight.w600,
                                                  // ),
                                                  // )
                                                } else ...{
                                                  Text(
                                                    "Estimated delivery",
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                },
                                                // Text("data")
                                              ],
                                            ),
                                          ),
                                          // const Gap(10),
                                          // SizedBox(
                                          //   width: 57,
                                          //   child: MaterialButton(
                                          //     padding: const EdgeInsets.symmetric(
                                          //         horizontal: 10, vertical: 10),
                                          //     elevation: 0,
                                          //     color: const Color(0xFFF1f1f1),
                                          //     onPressed: selectedCartModel == null
                                          //         ? null
                                          //         : () async {
                                          //             await showModalBottomSheet(
                                          //               context: context,
                                          //               isScrollControlled: true,
                                          //               builder: (context) =>
                                          //                   ChangeTypeModal(
                                          //                 merchant:
                                          //                     selectedCartModel!
                                          //                         .merchant,
                                          //                 merchantOperatingDay:
                                          //                     selectedCartModel
                                          //                             ?.merchant
                                          //                             .operatingDays ??
                                          //                         [],
                                          //                 initDate: deliveryDate,
                                          //                 initTime: deliveryTime,
                                          //                 initDeliveryType:
                                          //                     selectedDeliveryType,
                                          //                 onTypeChanged: (d) {
                                          //                   setState(() {
                                          //                     selectedDeliveryType =
                                          //                         d;
                                          //                   });
                                          //                   if (selectedCartModel ==
                                          //                       null) {
                                          //                     return;
                                          //                   }
                                          //                   final double
                                          //                       subtotal =
                                          //                       calculateTotalSubtotal(
                                          //                     selectedCartModel!,
                                          //                   );
                                          //                   // final double total = cal
                                          //                   final double
                                          //                       deliveryFee =
                                          //                       calculateDeliveryFee(
                                          //                           store: selectedCartModel!
                                          //                               .merchant
                                          //                               .coordinates);
                                          //                   final f =
                                          //                       DeliveryPricing(
                                          //                     totalItemMarkup:
                                          //                         _calculateTotalMarkups(
                                          //                             selectedCartModel!,
                                          //                             markUpRate),
                                          //                     promoCode: "",
                                          //                     deliveryFee:
                                          //                         selectedDeliveryType
                                          //                                     .id ==
                                          //                                 1
                                          //                             ? deliveryFee
                                          //                             : 0,
                                          //                     promoDeduction: 0,
                                          //                     subtotal: subtotal,
                                          //                     total: subtotal +
                                          //                         deliveryFee,
                                          //                   );
                                          //                   selectedPricing = f;
                                          //                   setState(() {});
                                          //                 },
                                          //                 onDateChanged: (d) {
                                          //                   isPreorder =
                                          //                       d.isAfter(DateTime
                                          //                           .now());
                                          //                   //
                                          //                   setState(() {
                                          //                     deliveryDate = d;
                                          //                   });
                                          //                 },
                                          //                 onTimeChanged: (t) {
                                          //                   setState(() {
                                          //                     deliveryTime = t;
                                          //                   });
                                          //                 },
                                          //               ),
                                          //             );
                                          //           },
                                          //     child: Center(
                                          //       child: Text(
                                          //         "Change",
                                          //         style: TextStyle(
                                          //           fontSize: 9,
                                          //         ),
                                          //       ),
                                          //     ),
                                          //   ),
                                          // )
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Container(
                //   margin: const EdgeInsets.symmetric(vertical: 10),
                //   child: Center(
                //     child: SizedBox(
                //         width: 218,
                //         child: Text(
                //           "You can order from up to 2 restaurants.",
                //           textAlign: TextAlign.center,
                //           style: TextStyle(
                //             fontWeight: FontWeight.w500,
                //             color: grey,
                //           ),
                //         )),
                //   ),
                // ),
                if (selectedCartModel == null) ...{
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      "Please select a store",
                      style: TextStyle(
                        color: ColorPalette.orange,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                },
                const Gap(10),
                ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 0,
                  ),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (_, i) {
                    final CartModel model = cartData[i];
                    return StreamBuilder(
                      stream: _firestore.listenMerchantSchedule(
                        id: model.merchant.id,
                      ),
                      builder: (context, asyncSnapshot) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CustomRadioButton(
                              enabled: loc != null,
                              disabledMessage:
                                  "Please enable location to calculate estimated delivery",
                              removeButton:
                                  cartData.length == 1 ||
                                  !model.merchant.city.mergedIds.contains(
                                    loc?.cityID,
                                  ),
                              currentState: selectedCartModel == model,
                              callback: (bool f) async {
                                // final bool isGranted =
                                //     await _locationPermission
                                //         .locationIsGranted;
                                if (loc == null) {
                                  Fluttertoast.showToast(
                                    msg:
                                        "Please select address to calculate estimated delivery",
                                  );
                                  return;
                                } else if (!model.merchant.city.mergedIds
                                    .contains(loc.cityID)) {
                                  await showGeneralDialog(
                                    context: context,
                                    barrierColor: Colors.black12,
                                    transitionBuilder:
                                        (context, a1, a2, child) =>
                                            FadeTransition(
                                              opacity: a1,
                                              child: ScaleTransition(
                                                scale: a1,
                                                child: child,
                                              ),
                                            ),
                                    barrierDismissible: true,
                                    barrierLabel: "",
                                    transitionDuration: 300.ms,
                                    pageBuilder: (context, a1, a2) =>
                                        AlertDialog.adaptive(
                                          backgroundColor: Colors.white,
                                          title: Text("Address Mismatch!"),
                                          contentTextStyle: TextStyle(
                                            fontFamily: "Poppins",
                                            color: Colors.black,
                                            fontWeight: FontWeight.w500,
                                          ),
                                          content: Text(
                                            "Merchant and your selected address are in different cities. Kindly update your selected address and make sure it matches with merchant's city.",
                                          ),
                                          actions: [
                                            AdaptiveDialogButton(
                                              onPressed: () {
                                                Navigator.of(context).pop();
                                              },
                                              child: Text("OK"),
                                            ),
                                          ],
                                        ),
                                  );
                                  return;
                                }
                                selectedCartModel = model;
                                deliveryDate =
                                    selectedCartModel!.merchant
                                            .determineOrderTime(
                                              ffStoreSchedule:
                                                  asyncSnapshot.data,
                                            ) >
                                        0
                                    ? DateTime.now().add(
                                        getNextOperatingDay(
                                          selectedCartModel!.merchant,
                                        ).days,
                                      )
                                    : DateTime.now();
                                deliveryTime =
                                    selectedCartModel!.merchant
                                            .determineOrderTime(
                                              ffStoreSchedule:
                                                  asyncSnapshot.data,
                                            ) >
                                        0
                                    ? selectedCartModel!.merchant.operatingDays
                                          .where(
                                            (e) =>
                                                e.day ==
                                                DateTime.now()
                                                    .add(
                                                      getNextOperatingDay(
                                                        selectedCartModel!
                                                            .merchant,
                                                      ).days,
                                                    )
                                                    .weekday,
                                          )
                                          .first
                                          .startTime
                                    : TimeOfDay.now();
                                next = getNextOperatingDay(
                                  selectedCartModel!.merchant,
                                );
                                orderTime = determineOrderTime(
                                  selectedCartModel!.merchant,
                                );
                                isPreorder = orderTime! > 0;
                                selectedCartModel = model;
                                final double subtotal = calculateTotalSubtotal(
                                  model,
                                );
                                // final double total = cal
                                final double deliveryFee = calculateDeliveryFee(
                                  store: model.merchant.coordinates,
                                );
                                final f = DeliveryPricing(
                                  totalItemMarkup: _calculateTotalMarkups(
                                    selectedCartModel!,
                                    markUpRate,
                                  ),
                                  promoCode: "",
                                  deliveryFee: selectedDeliveryType.id == 1
                                      ? deliveryFee
                                      : 0,
                                  promoDeduction: 0,
                                  subtotal: subtotal,
                                  total: subtotal + deliveryFee,
                                );
                                selectedPricing = f;

                                setState(() {});
                              },
                              label: model.merchant.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: 18,
                              ),
                            ),
                            // Text(
                            //   model.merchant.name,

                            // ),
                            const Gap(10),
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemBuilder: (_, index) {
                                final CartItem item = model.items[index];
                                return Slidable(
                                  closeOnScroll: true,
                                  endActionPane: ActionPane(
                                    motion: ScrollMotion(),
                                    children: [
                                      SlidableAction(
                                        onPressed: (context) async {
                                          await _api.delete(item.cartID);
                                          // ref.invalidate(futureCartProvider);
                                        },
                                        backgroundColor: red,
                                        foregroundColor: Colors.white,
                                        label: "Remove item",
                                        icon: Icons.delete_outline,
                                      ),
                                    ],
                                  ),
                                  startActionPane: ActionPane(
                                    motion: ScrollMotion(),
                                    children: [
                                      SlidableAction(
                                        onPressed: (context) async {
                                          await _api.delete(item.cartID);
                                          // ref.invalidate(futureCartProvider);
                                        },
                                        backgroundColor: red,
                                        foregroundColor: Colors.white,
                                        label: "Remove item",
                                        icon: Icons.delete_outline,
                                      ),
                                    ],
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border:
                                          !isPreorder && item.orderType.id == 2
                                          ? Border.all(color: red)
                                          : null,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (!isPreorder &&
                                            item.orderType.id == 2) ...{
                                          Text(
                                            "This item is for pre-order only",
                                            style: TextStyle(
                                              color: red,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const Gap(5),
                                        },
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Text(
                                            //   "${item.quantity}x",
                                            //   style: TextStyle(
                                            //     fontSize: 18,
                                            //     height: 1,
                                            //     fontWeight: FontWeight.w500,
                                            //   ),
                                            // ),
                                            // const Gap(10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.menuName,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  if (item.selectedVariant !=
                                                      null) ...{
                                                    Text(
                                                      "(${item.selectedVariant?.name.capitalizeWords()})",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: ColorPalette
                                                            .sgrey
                                                            .darken(.2),
                                                      ),
                                                    ),
                                                  },
                                                  if (item
                                                      .options
                                                      .isNotEmpty) ...{
                                                    Text(
                                                      item.options
                                                          .map((e) {
                                                            if (e
                                                                .options
                                                                .isNotEmpty) {
                                                              return "${e.name}: ${e.options.map((x) => "${x.name}${x.suboption != null ? "-${x.suboption!.name}" : ""}")}";
                                                            }
                                                            return '';
                                                          })
                                                          .toList()
                                                          .where(
                                                            (e) => e.isNotEmpty,
                                                          )
                                                          .join(', '),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: grey.darken(.2),
                                                      ),
                                                    ),
                                                    const Gap(5),
                                                  },
                                                  // if (item.description
                                                  //     .isNotEmpty) ...{
                                                  //   Text(
                                                  //     item.description,
                                                  // maxLines: 1,
                                                  // overflow: TextOverflow
                                                  //     .ellipsis,
                                                  // style: TextStyle(
                                                  //   fontSize: 12,
                                                  //   color: grey,
                                                  // ),
                                                  //   ),
                                                  // },
                                                  if (item
                                                      .instruction
                                                      .isNotEmpty) ...{
                                                    Text(
                                                      "\"${item.instruction.capitalize()}\"",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color: ColorPalette
                                                            .sgrey
                                                            .darken(.2),
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    const Gap(5),
                                                  },
                                                ],
                                              ),
                                            ),
                                            if (!item.photoUrl.contains(
                                              "placeholder",
                                            )) ...{
                                              const Gap(10),
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: CachedNetworkImage(
                                                  imageUrl: item.photoUrl,
                                                  height: 70,
                                                  width: 70,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            },
                                          ],
                                        ),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Column(
                                              children: [
                                                QuantityButton(
                                                  onDelete: () async {
                                                    await _api.delete(
                                                      item.cartID,
                                                    );
                                                    // ref.invalidate(
                                                    //     futureCartProvider);
                                                  },
                                                  fontSize: 14,
                                                  callback: (s) async {
                                                    item.quantity = s;
                                                    // final ReceivePort subtotalPort =
                                                    //     ReceivePort();
                                                    // await Isolate.spawn(
                                                    //     entryPoint,
                                                    //     PortAndVal<CartModel>(
                                                    //         port:
                                                    //             subtotalPort.sendPort,
                                                    //         value: model));
                                                    final double subtotal =
                                                        calculateTotalSubtotal(
                                                          model,
                                                        );
                                                    // final double total = cal
                                                    final double deliveryFee =
                                                        calculateDeliveryFee(
                                                          store: model
                                                              .merchant
                                                              .coordinates,
                                                        );
                                                    final f = DeliveryPricing(
                                                      totalItemMarkup:
                                                          _calculateTotalMarkups(
                                                            model,
                                                            markUpRate,
                                                          ),
                                                      promoCode: "",
                                                      deliveryFee:
                                                          selectedDeliveryType
                                                                  .id ==
                                                              1
                                                          ? deliveryFee
                                                          : 0,
                                                      promoDeduction: 0,
                                                      subtotal: subtotal,
                                                      total:
                                                          subtotal +
                                                          deliveryFee,
                                                    );
                                                    selectedPricing = f;
                                                    await _api.updateQuantity(
                                                      item.cartID,
                                                      s,
                                                    );

                                                    setState(() {});
                                                  },
                                                  value: item.quantity,
                                                  limit: item.quantityLimit,
                                                ),
                                                if (item.quantityLimit ==
                                                    item.quantity) ...{
                                                  // const Gap(5),
                                                  Text(
                                                    "Maximum quantity limit reached.",
                                                    style: TextStyle(
                                                      color: ColorPalette.sred,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                },
                                              ],
                                            ),
                                            Text(
                                              (_calculateSubtotal(
                                                selectedDeliveryType.id == 1
                                                    ? markUpRate
                                                    : 0,
                                                item,
                                              )).toAmount(),
                                              // "₱ ${((item.rawPrice * (1 + markUpRate)).ceil() * item.quantity).toStringAsFixed(2)}",
                                              style: TextStyle(
                                                fontFamily: "",
                                                color: Colors.black,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            // TextButton.icon(
                                            //   style: ButtonStyle(
                                            //     iconColor:
                                            //         WidgetStatePropertyAll(
                                            //             orangePalette),
                                            //     foregroundColor:
                                            //         WidgetStatePropertyAll(
                                            //             orangePalette),
                                            //     shape: WidgetStatePropertyAll(
                                            //       RoundedRectangleBorder(
                                            //         side: BorderSide(
                                            //             color: orangePalette
                                            //                 .hasOpacity(.2)),
                                            //         borderRadius:
                                            //             BorderRadius.circular(
                                            //                 6),
                                            //       ),
                                            //     ),
                                            //   ),
                                            //   onPressed: () async {
                                            // await _api
                                            //     .delete(item.cartID);
                                            // ref.invalidate(
                                            //     futureCartProvider);
                                            //   },
                                            //   label: Text("REMOVE"),
                                            //   icon: Icon(
                                            //     Icons.delete_forever,
                                            //   ),
                                            // ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              separatorBuilder: (_, i) =>
                                  Divider(color: grey, thickness: .5),
                              itemCount: model.items.length,
                            ),
                          ],
                        );
                      },
                    );
                  },
                  separatorBuilder: (_, i) => Divider(color: Colors.black12),
                  itemCount: cartData.length,
                ),
                // const Gap(10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Divider(color: grey),
                      InkWell(
                        borderRadius: BorderRadius.circular(6),
                        onTap: () {
                          // Navigator.of(context)
                          final bool moreItemsFromStore = cartData.length == 1;
                          if (moreItemsFromStore) {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => StoreDetailsPage(
                                  model: cartData.first.merchant,
                                ),
                              ),
                            );
                          } else {
                            Navigator.of(context).pop();
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Text(
                            "Add more items",
                            style: TextStyle(
                              color: orangePalette,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const Gap(10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "If item is not available",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const Gap(5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: textField),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton(
                                borderRadius: BorderRadius.circular(6),
                                isExpanded: true,
                                icon: Icon(Icons.keyboard_arrow_down_outlined),
                                value: selectedItemUnavailability,
                                items: unavialbleList
                                    .map(
                                      (e) => DropdownMenuItem(
                                        value: e,
                                        child: Text(e),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (s) {
                                  setState(() {
                                    selectedItemUnavailability =
                                        s ?? unavialbleList.first;
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      RequestCutlery(
                        onChanged: (bool u) {
                          setState(() {
                            hasUtensils = u;
                          });
                        },
                      ),
                      if (selectedCartModel != null ||
                          selectedPricing != null) ...{
                        const Gap(20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Subtotal",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              selectedPricing!.subtotal.toAmount(),
                              style: TextStyle(
                                fontFamily: "",
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        // const Gap(5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Delivery fee",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: grey,
                              ),
                            ),
                            Text(
                              selectedPricing!.deliveryFee.toAmount(),
                              style: TextStyle(
                                fontSize: 14,
                                fontFamily: "",
                                fontWeight: FontWeight.w500,
                                color: Colors.black,
                              ),
                            ),
                          ],
                        ),
                      },
                      const Gap(10),
                      if (selectedCartModel != null &&
                          selectedPricing != null) ...{
                        MaterialButton(
                          height: 50,
                          shape: RoundedRectangleBorder(
                            side: BorderSide(color: orangePalette, width: 1.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          onPressed: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => MerchantPromoCodes(
                                  merchantID: selectedCartModel!.merchant.id,
                                  onPromoSelected: (PromoModel promo) async {
                                    ref
                                        .read(cartLoadingProvider.notifier)
                                        .update((r) => true);
                                    final StoreApi _promoApi = StoreApi();
                                    final bool isValidPromo = await _promoApi
                                        .checkPromo(
                                          cartIds: selectedCartModel!.items
                                              .map((e) => e.cartID)
                                              .toList(),
                                          promoCode: promo.promoCode,
                                        );
                                    if (!isValidPromo) {
                                      Fluttertoast.showToast(
                                        msg:
                                            "Promo is not valid for your items",
                                      );
                                      ref
                                          .read(cartLoadingProvider.notifier)
                                          .update((r) => false);
                                      return;
                                    }
                                    ref
                                        .read(cartLoadingProvider.notifier)
                                        .update((r) => false);
                                    print(promo.isAllItems);
                                    if (selectedPricing!.subtotal >=
                                        promo.minimumOrderAmount) {
                                      String code = "";
                                      double promoDeduction = 0.0;
                                      double total =
                                          selectedPricing!.subtotal +
                                          selectedPricing!.deliveryFee;
                                      selectedPricing!.promoDeduction =
                                          promoDeduction;
                                      selectedPricing!.total = total;
                                      if (promo.isAllItems == 0) {
                                        final List<int> itemIDs =
                                            selectedCartModel!.items
                                                .map((e) => e.menuId)
                                                .toList();

                                        if (selectedCartModel!.items
                                            .map((e) => e.menuId)
                                            .toList()
                                            .every(
                                              (e) => promo.items.contains(e),
                                            )) {
                                          if (promo.promoType == 1) {
                                            //deduct delivery fee
                                            total -=
                                                selectedPricing!.deliveryFee;
                                            double tempDF =
                                                selectedPricing!.deliveryFee;
                                            if (promo.valueType == 1) {
                                              tempDF -= promo.value;
                                              promoDeduction = promo.value;
                                            } else {
                                              promoDeduction =
                                                  (tempDF *
                                                  (promo.value / 100));
                                              tempDF = tempDF - promoDeduction;
                                            }
                                            total += tempDF;
                                          } else if (promo.promoType == 2) {
                                            // deduct subtotal
                                            total -= selectedPricing!.subtotal;
                                            double tempSubtotal =
                                                selectedPricing!.subtotal;
                                            if (promo.valueType == 1) {
                                              tempSubtotal -= promo.value;
                                              promoDeduction = promo.value;
                                            } else {
                                              promoDeduction =
                                                  (tempSubtotal *
                                                  (promo.value / 100));
                                              tempSubtotal =
                                                  tempSubtotal - promoDeduction;
                                            }
                                            total += tempSubtotal;
                                          } else {
                                            double tempTotal = total;
                                            // deduct total
                                            if (promo.valueType == 1) {
                                              tempTotal -= promo.value;
                                              promoDeduction = promo.value;
                                            } else {
                                              promoDeduction =
                                                  (tempTotal *
                                                  (promo.value / 100));
                                              tempTotal =
                                                  tempTotal - promoDeduction;
                                            }
                                            total = tempTotal;
                                          }
                                        } else {
                                          Fluttertoast.showToast(
                                            msg:
                                                "Selected items contains item that are not included in the promo",
                                          );
                                          return;
                                        }
                                      } else {
                                        if (promo.promoType == 1) {
                                          //deduct delivery fee
                                          total -= selectedPricing!.deliveryFee;
                                          double tempDF =
                                              selectedPricing!.deliveryFee;
                                          if (promo.valueType == 1) {
                                            tempDF -= promo.value;
                                            promoDeduction = promo.value;
                                          } else {
                                            promoDeduction =
                                                (tempDF * (promo.value / 100));
                                            tempDF = tempDF - promoDeduction;
                                          }
                                          total += tempDF;
                                        } else if (promo.promoType == 2) {
                                          // deduct subtotal
                                          total -= selectedPricing!.subtotal;
                                          double tempSubtotal =
                                              selectedPricing!.subtotal;
                                          if (promo.valueType == 1) {
                                            tempSubtotal -= promo.value;
                                            promoDeduction = promo.value;
                                          } else {
                                            promoDeduction =
                                                (tempSubtotal *
                                                (promo.value / 100));
                                            tempSubtotal =
                                                tempSubtotal - promoDeduction;
                                          }
                                          total += tempSubtotal;
                                        } else {
                                          double tempTotal = total;
                                          // deduct total
                                          if (promo.valueType == 1) {
                                            tempTotal -= promo.value;
                                            promoDeduction = promo.value;
                                          } else {
                                            promoDeduction =
                                                (tempTotal *
                                                (promo.value / 100));
                                            tempTotal =
                                                tempTotal - promoDeduction;
                                          }
                                          total = tempTotal;
                                        }
                                      }

                                      setState(() {
                                        selectedPricing!.promoCode =
                                            promo.promoCode;
                                        selectedPricing!.total = total;
                                        selectedPricing!.promoDeduction =
                                            promoDeduction;
                                      });
                                    } else if (selectedPricing!.subtotal <
                                        promo.minimumOrderAmount) {
                                      Fluttertoast.showToast(
                                        msg: "Minimum order not reached",
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ImageIcon(
                                AssetImage("assets/icons/promo.png"),
                                color: orangePalette,
                              ),
                              const Gap(10),
                              Text(
                                "Promo code",
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: orangePalette,
                                ),
                              ),
                            ],
                          ),
                        ),
                      },
                    ],
                  ),
                ),

                const SafeArea(child: SizedBox()),
              ],
            ),
          ),
        ),
        if (selectedPricing != null && selectedCartModel != null) ...{
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: EdgeInsets.all(20),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (selectedPricing!.promoDeduction > 0) ...{
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Discount",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                        ),
                        Text(
                          "-${selectedPricing!.promoDeduction.toInt().toAmount()}",
                          style: TextStyle(
                            color: grey,
                            fontSize: 12,
                            fontFamily: "",
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const Gap(5),
                  },
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: "Total",
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: Colors.black,
                          ),
                          children: [
                            // TextSpan(
                            //   text: " ( incl. VAT )",
                            //   style: TextStyle(
                            //     color: grey,
                            //     fontSize: 12,
                            //   ),
                            // )
                          ],
                        ),
                      ),
                      Text(
                        selectedPricing!.total.ceil().toAmount(),
                        style: TextStyle(
                          fontSize: 22,
                          fontFamily: "",
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  // if (orderTime > 0) ...{
                  //   Positioned.fill(
                  //     child: Container(
                  //       padding: const EdgeInsets.all(30),
                  //       color: Colors.black.withOpacity(.2),
                  //       child: Column(
                  //         mainAxisAlignment: MainAxisAlignment.center,
                  //         children: [
                  //           Text(
                  //             orderTime == 2
                  //                 ? next > 1
                  //                     ? format.format(DateTime.now().add(
                  //                         getNextOperatingDay().days))
                  //                     : "Store is closed, order tomorrow"
                  //                 : "Store is still closed, order later at ${store.currentSchedule.startTime.toTimeOfDay.format(context)}",
                  //             textAlign: TextAlign.center,
                  //             style: TextStyle(
                  //               color: Colors.white,
                  //               fontWeight: FontWeight.w600,
                  //               fontSize: 16,
                  //             ),
                  //           ),
                  //           // const Gap(5),
                  //           // MaterialButton(
                  //           //   onPressed: () {},
                  //           //   elevation: 0,
                  //           //   color: orangePalette,
                  //           //   child: Text(
                  //           //     "Preorder",
                  //           //     style: TextStyle(
                  //           //         color: Colors.white,
                  //           //         fontWeight: FontWeight.w600),
                  //           //   ),
                  //           // )
                  //           // Text(determineOrderTime(
                  //           //     startTime: store
                  //           //         .currentSchedule.startTime.toTimeOfDay
                  //           //         .toDateTime(),
                  //           //     endTime: store.currentSchedule.endTime.toTimeOfDay
                  //           //         .toDateTime()))
                  //           // Text(
                  //           //     "${store.currentSchedule.startTime.toTimeOfDay.format(context)} -  ${store.currentSchedule.endTime.toTimeOfDay.format(context)}")
                  //         ],
                  //       ),
                  //     ),
                  //   )
                  // },
                  riders.when(
                    data: (riderData) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (riderData.isEmpty) ...{
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    "Sorry, there are currently no active rider(s) in your area.",
                                    textAlign: TextAlign.justify,
                                    style: TextStyle(
                                      color: red.darken(),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const Gap(10),
                                IconButton(
                                  // visualDensity: VisualDensity(),
                                  color: ColorPalette.orange,
                                  onPressed: () async {
                                    ref.invalidate(currentActiveRiders);
                                  },
                                  icon: Icon(
                                    Icons.refresh,
                                    color: ColorPalette.orange,
                                  ),
                                ),
                                // MaterialButton(
                                //   shape: RoundedRectangleBorder(
                                //     borderRadius: BorderRadius.circular(100),
                                //   ),
                                //   onPressed: () {
                                //     ref.invalidate(currentActiveRiders);
                                //   },
                                //   child: Text(
                                //     "Refresh",
                                //     style: TextStyle(fontSize: 10),
                                //   ),
                                // ),
                              ],
                            ),
                          },
                          const Gap(10),
                          if (next != null && orderTime != null) ...{
                            if (orderTime! > 0) ...{
                              checkoutButton(
                                isenabled: riderData.isNotEmpty,
                                delDate: orderTime == 2
                                    ? next! > 1
                                          ? DateTime.now().add(
                                              getNextOperatingDay(
                                                selectedCartModel!.merchant,
                                              ).days,
                                            )
                                          : DateTime.now().add(1.days)
                                    : selectedCartModel!
                                          .merchant
                                          .currentSchedule
                                          .startTime
                                          .toTimeOfDay
                                          .toDateTime(),
                                delTime: orderTime == 2
                                    ? next! > 1
                                          ? DateTime.now()
                                                .add(
                                                  getNextOperatingDay(
                                                    selectedCartModel!.merchant,
                                                  ).days,
                                                )
                                                .toTimeOfDay()
                                          : DateTime.now()
                                                .add(1.days)
                                                .toTimeOfDay()
                                    : selectedCartModel!
                                          .merchant
                                          .currentSchedule
                                          .startTime
                                          .toTimeOfDay,
                                forPreOrder: false,
                                containsPreOrderItem:
                                    !isPreorder &&
                                    selectedCartModel!.items
                                        .map((e) => e.orderType.id)
                                        .contains(2),
                              ),
                            } else ...{
                              checkoutButton(
                                isenabled: riderData.isNotEmpty,
                                delDate: deliveryDate,
                                delTime: deliveryTime,
                                forPreOrder: isPreorder,
                                containsPreOrderItem:
                                    !isPreorder &&
                                    selectedCartModel!.items
                                        .map((e) => e.orderType.id)
                                        .contains(2),
                              ),
                            },
                          },

                          // if (riderData.isEmpty) ...{
                          // Text(
                          //   "Sorry, there are currently no active rider(s) in your area.",
                          //   textAlign: TextAlign.justify,
                          //   style: TextStyle(
                          //     color: red.darken(),
                          //     fontSize: 13,
                          //     fontWeight: FontWeight.w600,
                          //   ),
                          // ),
                        ],
                      );
                    },
                    error: (error, s) {
                      print("$error $s");
                      return Container();
                    },
                    loading: () => Container(),
                  ),
                ],
              ),
            ),
          ),
        },
      ],
    );
    // final
    // return SingleChildScrollView(
    //   child: Column(
    //     children: [],
    //   ),
    // );
  }

  checkoutButton({
    required DateTime delDate,
    required bool isenabled,
    required TimeOfDay delTime,
    required bool forPreOrder,
    required bool containsPreOrderItem,
  }) => Column(
    children: [
      MaterialButton(
        height: 55,
        disabledColor: grey,
        color: orangePalette,
        onPressed: isenabled
            ? () async {
                if (selectedCartModel != null && selectedPricing != null) {
                  if (containsPreOrderItem) {
                    Fluttertoast.showToast(
                      msg:
                          "Cart contains item/s that can only be purchased as pre-order",
                    );
                    return;
                  }
                  // final recalculatedSubtotal = _calculateSubtotal(selectedDeliveryType.id == 1 ? : 0, selectedCartModel!.items);

                  // final CheckoutData data = await Isolate.run(() async {
                  //   return ;
                  // });
                  // final double fff = await Isolate.spawn((double ff) {}, 0.0);
                  widget.onCheckout(
                    CheckoutData(
                      hasUtensils: hasUtensils,
                      cart: selectedCartModel!,
                      deliveryDate: delDate,
                      deliveryTime: delTime,
                      deliveryType: selectedDeliveryType,
                      isForFriend: false,
                      isPreorder: forPreOrder,
                      pricing: selectedPricing!,
                      note: selectedItemUnavailability,
                      etaMinute: selectedDeliveryType.id == 1
                          ? calculateAverageETA(
                              store: selectedCartModel!.merchant.coordinates,
                            )
                          : 0,
                    ),
                  );
                }
              }
            : null,
        elevation: 0,
        child: Center(
          child: Column(
            children: [
              Text(
                "Proceed to check-out",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (forPreOrder) ...{
                Text(
                  "Preorder",
                  style: TextStyle(
                    color: Colors.white.withOpacity(.5),
                    fontSize: 12,
                  ),
                ),
              },
            ],
          ),
        ),
      ),
      if (selectedDeliveryType.id == 1) ...{
        const Gap(10),
        MaterialButton(
          height: 55,
          color: Colors.transparent,
          onPressed: isenabled
              ? () async {
                  if (selectedCartModel != null && selectedPricing != null) {
                    if (containsPreOrderItem) {
                      Fluttertoast.showToast(
                        msg:
                            "Cart contains item/s that can only be purchased as pre-order",
                      );
                      return;
                    }
                    // final CheckoutData data =
                    //     await Isolate.run(() => );
                    widget.onCheckout(
                      CheckoutData(
                        hasUtensils: hasUtensils,
                        cart: selectedCartModel!,
                        deliveryDate: delDate,
                        deliveryTime: delTime,
                        isPreorder: forPreOrder,
                        deliveryType: selectedDeliveryType,
                        isForFriend: true,
                        pricing: selectedPricing!,
                        note: selectedItemUnavailability,
                        etaMinute: selectedDeliveryType.id == 1
                            ? calculateAverageETA(
                                store: selectedCartModel!.merchant.coordinates,
                              )
                            : 0,
                      ),
                    );
                  }
                }
              : null,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: BorderSide(
              color: isenabled ? orangePalette : grey,
              width: 1.5,
            ),
          ),
          elevation: 0,
          child: Center(
            child: Column(
              children: [
                Text(
                  "Order for a friend",
                  style: TextStyle(
                    color: isenabled ? orangePalette : grey,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (forPreOrder) ...{
                  Text(
                    "Preorder",
                    style: TextStyle(
                      color: orangePalette.withOpacity(.5),
                      fontSize: 12,
                    ),
                  ),
                },
              ],
            ),
          ),
        ),
      },
    ],
  );
}
