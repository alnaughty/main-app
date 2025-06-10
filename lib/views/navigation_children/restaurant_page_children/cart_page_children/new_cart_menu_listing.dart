import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/duration.dart';
import 'package:nomnom/app/extensions/geo_point_ext.dart';
import 'package:nomnom/app/extensions/int_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/cart/checkout_data.dart';
import 'package:nomnom/models/cart/delivery_type.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/drawer_display.dart';
// import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/cart_menu_listing.dart';

class NewCartMenuListing extends ConsumerStatefulWidget {
  const NewCartMenuListing({super.key, required this.onCheckout});
  final ValueChanged<CheckoutData> onCheckout;

  @override
  ConsumerState<NewCartMenuListing> createState() => _NewCartMenuListingState();
}

class _NewCartMenuListingState extends ConsumerState<NewCartMenuListing> {
  static final DateFormat format = DateFormat('MMM. dd');
  static final List<DeliveryType> deliveryType = [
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
  static final StateProvider<DateTime> deliveryDateProvider =
      StateProvider<DateTime>((ref) => DateTime.now().toLocal());
  static final StateProvider<TimeOfDay> deliveryTimeProvider = StateProvider(
    (ref) => TimeOfDay.now(),
  );
  static final StateProvider<DeliveryType> selectedDeliveryTypeProvider =
      StateProvider((ref) => deliveryType.first);
  static final StateProvider<CartModel?> selectedCartModelProvider =
      StateProvider((ref) {
        return null;
      });
  selectCart(UserAddress loc, CartModel model) async {
    if (loc.cityID == model.merchant.city.id) {
      ref.read(selectedCartModelProvider.notifier).update((r) => model);
      final int maxPrepday = model.items.map((e) => e.prepDay).reduce(max);

      if (maxPrepday > 0) {
        await showGeneralDialog(
          context: context,
          pageBuilder: (context, a1, a2) => AlertDialog.adaptive(
            actions: [
              AdaptiveDialogButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: Text("I understand"),
              ),
            ],
          ),
        );
      }
    }
    // if (loc.cityID == cartModel.merchant.city.id) {
    //   selectedCartModel = cartModel;
    //   final double subtotal = calculateTotalSubtotal(cartModel);

    //   // final double total = cal
    //   final double deliveryFee =
    //       calculateDeliveryFee(store: cartModel.merchant.coordinates);
    //   final f = DeliveryPricing(
    //     totalItemMarkup: 0,
    //     promoCode: "",
    //     deliveryFee: deliveryFee,
    //     promoDeduction: 0,
    //     subtotal: subtotal,
    //     total: subtotal + deliveryFee,
    //   );
    //   selectedPricing = f;
    //   next = getNextOperatingDay(selectedCartModel!.merchant);
    //   orderTime = determineOrderTime(selectedCartModel!.merchant);
    // }
  }

  bool get isPreorder {
    final CartModel? selectedCartModel = ref.watch(selectedCartModelProvider);
    if (selectedCartModel == null) return false;

    return true;
  }

  int calculateAverageETA({required GeoPoint store, double speed = 30}) {
    // if (stores.isEmpty) {
    //   throw ArgumentError("At least one store is required.");
    // }
    final UserAddress? loc = ref.watch(currentLocationProvider);
    if (loc == null) {
      Fluttertoast.showToast(msg: "Please select a delivery address");
      return 0;
    }
    final selectedCartModel = ref.read(selectedCartModelProvider);
    if (selectedCartModel == null) {
      return 0;
    }

    // double totalDistance = calculateTotalDistance(store: store);
    double eta = selectedCartModel.merchant.coordinates.calculateETAMinutes(
      loc.coordinates,
    );
    // int maxPrice = 0;
    // if (selectedCartModel != null) {
    final int maxPrepTime = selectedCartModel.items
        .map((e) => e.prepTime)
        .toList()
        .reduce((curr, next) => curr > next ? curr : next);
    // }
    // // [].reduce(max);
    //
    // // totalDistance += distance;
    // // for (var store in stores) {

    // // }
    // // double averageDistance = totalDistance;
    return (eta + maxPrepTime).ceil();
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final UserAddress? loc = ref.read(currentLocationProvider);
      final List<CartModel> cartData = ref
          .read(currentUserCartProvider)
          .toList();
      final CartModel? selectedCartModel = ref.read(selectedCartModelProvider);
      if (selectedCartModel == null && cartData.length == 1 && loc != null) {
        selectCart(loc, cartData.first);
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
    final UserAddress? loc = ref.watch(currentLocationProvider);
    final DeliveryType selectedDeliveryType = ref.watch(
      selectedDeliveryTypeProvider,
    );
    final List<CartModel> cartData = ref
        .watch(currentUserCartProvider)
        .toList();
    final CartModel? selectedCartModel = ref.watch(selectedCartModelProvider);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.all(0),
            children: [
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
                          Divider(color: ColorPalette.sgrey),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.access_time,
                                          color: ColorPalette.orange,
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
                                                  // "average",
                                                  // isPreorder ||
                                                  //         selectedDeliveryType
                                                  //                 .id ==
                                                  //             2
                                                  //     ? selectedDeliveryType.id ==
                                                  //             2
                                                  //         ? "Pick-up"
                                                  //         : "Pre-order"
                                                  //     : calculateAverageETA(
                                                  //             store:
                                                  // selectedCartModel!
                                                  //     .merchant
                                                  //     .coordinates)
                                                  // .toDuration()
                                                  // .etaFormatDuration(),
                                                  // ",",
                                                  isPreorder
                                                      ? "Pre-order"
                                                      : calculateAverageETA(
                                                              store: selectedCartModel
                                                                  .merchant
                                                                  .coordinates,
                                                            )
                                                            .toDuration()
                                                            .etaFormatDuration(),
                                                  style: TextStyle(
                                                    color: ColorPalette.orange,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              } else ...{
                                                Text(
                                                  "-- min(s)",
                                                  // ",",
                                                  style: TextStyle(
                                                    color: ColorPalette.orange,
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              },
                                              // if (isPreorder ||
                                              //     selectedDeliveryType.id ==
                                              //         2) ...{
                                              //   Text.rich(
                                              //     TextSpan(
                                              //         text: format
                                              //             .format(deliveryDate)
                                              //             .toUpperCase(),
                                              //         style: TextStyle(
                                              //           fontSize: 12,
                                              //           fontWeight:
                                              //               FontWeight.w600,
                                              //         ),
                                              //         children: [
                                              //           TextSpan(
                                              //               text:
                                              //                   " (${deliveryTime.format(context)})",
                                              //               style: TextStyle(
                                              //                 fontWeight:
                                              //                     FontWeight
                                              //                         .w500,
                                              //                 color: Colors
                                              //                     .black
                                              //                     .withOpacity(
                                              //                         .5),
                                              //               ))
                                              //         ]),
                                              //   )
                                              //   // Text(
                                              //   // format
                                              //   //     .format(deliveryDate)
                                              //   //     .toUpperCase(),
                                              //   // style: TextStyle(
                                              //   //   fontSize: 12,
                                              //   //   fontWeight: FontWeight.w600,
                                              //   // ),
                                              //   // )
                                              // } else ...{
                                              //   Text(
                                              //     "Estimated delivery",
                                              //     style:
                                              //         TextStyle(fontSize: 12),
                                              //   )
                                              // },
                                              // Text("data")
                                            ],
                                          ),
                                        ),
                                        const Gap(10),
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
            ],
          ),
          // child: SingleChildScrollView(
          //   child: Column(
          //     children: [],
          //   ),
          // ),
        ),
      ],
    );
  }
}
