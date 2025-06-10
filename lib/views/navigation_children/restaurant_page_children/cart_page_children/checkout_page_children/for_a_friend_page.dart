import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/geo_point_ext.dart';
import 'package:nomnom/app/extensions/list_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/dashed_divider.dart';
import 'package:nomnom/app/widgets/payment_options_change.dart';
import 'package:nomnom/app/widgets/platform_online_payment_button.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/checkout_data.dart';
import 'package:nomnom/models/cart/delivery_type.dart';
import 'package:nomnom/models/cart/quotation_model.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/user/rider_firestore.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/location_selector.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/checkout_summary.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/place_order_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/use_nomnom_coins.dart';

class PlaceOrderForFriendPage extends ConsumerStatefulWidget {
  const PlaceOrderForFriendPage({super.key, required this.data});
  final CheckoutData data;
  @override
  ConsumerState<PlaceOrderForFriendPage> createState() =>
      _PlaceOrderForFriendPageState();
}

class _PlaceOrderForFriendPageState
    extends ConsumerState<PlaceOrderForFriendPage>
    with ColorPalette {
  int nomnomPointsUsed = 0;
  late CheckoutData cData = widget.data;
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
  final TextEditingController _landmark = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _address = TextEditingController();
  final TextEditingController _lastname = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _brgy = TextEditingController();
  final TextEditingController _street = TextEditingController();
  final TextEditingController _country = TextEditingController();
  final TextEditingController _state = TextEditingController();
  final TextEditingController _region = TextEditingController();
  final CartApi _api = CartApi();
  late DeliveryType delType = cData.deliveryType;
  late DateTime deliveryDate = cData.deliveryDate;
  late TimeOfDay deliveryTime = cData.deliveryTime;
  late bool isPreorder = cData.isPreorder;
  late final bool hasUtensils = widget.data.hasUtensils;
  bool isFriendPay = false;
  Widget summaryBuilder({required String title, required String value}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: TextStyle(fontSize: 12, color: grey)),
      Text(
        value,
        style: TextStyle(fontWeight: FontWeight.w500, fontFamily: ""),
      ),
    ],
  );
  double calculateTotalDistance({
    required GeoPoint store,
    required GeoPoint loc,
  }) {
    // final deliveryAddress = ref.watch(currentLocationProvider);
    if (deliveryAddress == null) {
      Fluttertoast.showToast(msg: "Enable Location");
      return 0.0;
    }
    double totalDistance = 0.0;
    double distance = store.calculateDistance(loc);
    totalDistance += distance;
    double averageDistance = totalDistance;
    return averageDistance;
  }

  QuotationModel? forReshow;
  double calculateDeliveryFee({
    required GeoPoint store,
    required GeoPoint location,
  }) {
    final double totalDistance = calculateTotalDistance(
      store: store,
      loc: location,
    );

    final settings = ref.read(areaSettingsProvider);
    if (settings != null) {
      final double dst = calculateTotalDistance(store: store, loc: location);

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

  int calculateAverageETA({
    required GeoPoint point,
    required GeoPoint store,
    double speed = 30,
  }) {
    // if (stores.isEmpty) {
    //   throw ArgumentError("At least one store is required.");
    // }
    double totalDistance = 0.0;
    double distance = store.calculateETAMinutes(point, speed: speed);
    totalDistance += distance;
    // for (var store in stores) {

    // }
    double averageDistance = totalDistance;
    return calculateETA(averageDistance, speed);
  }

  int calculateETA(double distance, double speed) {
    // ETA = Distance / Speed
    // Speed is assumed in km/h, so ETA will be in hours
    return ((distance / speed) * 1000).ceil();
  }

  // Future<void> checkLocation(GeoPoint point) async {
  //   final List<GeoAddress> addresses =
  //       await Geocoder.google().findAddressesFromGeoPoint(point);
  //
  //   final GeoAddress first = addresses.first;
  //   final c = CurrentAddress(
  //     addressLine: first.addressLine ?? "",
  //     city: first.locality ?? "",
  //     coordinates: point,
  //     locality: first.subLocality ?? "",
  //     countryCode: first.countryCode ?? "",
  //     country: first.countryName ?? "",
  //     barangay: first.subLocality ?? "",
  //     region: first.adminArea ?? "",
  //     state: first.subAdminArea ?? "",
  //     street: first.thoroughfare ?? "",
  //   ).toUserAddress();
  //   setState(() {
  //     deliveryAddress = c;
  //     _address.text = first.addressLine ?? "";
  //     _brgy.text = first.subLocality ?? "";
  //     _city.text = first.locality ?? "";
  //     _country.text = first.countryName ?? "";
  //     _state.text = first.subAdminArea ?? "";
  //     _region.text = first.adminArea ?? '';
  //     _street.text = first.thoroughfare ?? "";
  //     editableField = true;
  //   });
  // }
  checkout(
    UserAddress selectedLocation,
    UserModel currentUser,
    List<RiderFirestore> f, {
    OnlinePaymentData? onlineData,
  }) async {
    final List<RiderOpinion> top3 = await f.getTop3(
      storePoint: cData.cart.merchant.coordinates,
    );
    cData.pricing.copyWith(
      total:
          ((cData.pricing.total - nomnomPointsUsed) *
                  (paymentMethod == 1 ? 1.032 : 1))
              .ceilToDouble(),
    );
    final order = await _api.checkout(
      merchantId: cData.cart.merchant.id,
      cartIds: cData.cart.items.map((e) => e.cartID).toList(),
      isPickup: delType.id == 2,
      isPreorder: isPreorder,
      deliveryDate: deliveryDate,
      deliveryTime: deliveryTime,
      hasUtensils: hasUtensils,
      pricing: cData.pricing,
      points: nomnomPointsUsed.toDouble(),
      riderPredictions: top3,
      isForFriend: cData.isForFriend,
      storeLocation: cData.cart.merchant.coordinates,
      deliveryPoint: selectedLocation.coordinates,
      address: selectedLocation,
      landmark: _landmark.text,
      note: cData.note,
      name: _name.text,
      lastname: _lastname.text,
      isFriendPay: isFriendPay,
      middlename: "",
      mobileNumber: _phone.text,
    );
    if (order != null) {
      //
      final AreaSetting? settings = ref.watch(areaSettingsProvider);
      if (settings == null) return;
      setState(() {
        forReshow = order;
      });
      // Fluttertoast.showToast(msg: "${order.reference} has been placed");
      await _api.codPayment(order.id);
      await _firestore.addNewOrder(
        cartItems: cData.cart.items,
        online: onlineData,
        settings: settings,
        order.order,
        cData.etaMinute,
        isFriendPay,
        currentUser.id,
        merchant: cData.cart.merchant,
        items: cData.cart.items
            .map((e) => "${e.quantity}x ${e.menuName}")
            .toList()
            .join(','),
        riderIds: top3.map((e) => e.riderId).toList(),
        nomnomCoins: nomnomPointsUsed,
      );
      await showPopup(order);
    }

    // ref.invalidate(futureCartProvider);
    // ref.invalidate(futureClientPointsProvider);
  }

  Future<void> showPopup(QuotationModel order) async {
    await showGeneralDialog(
      // ignore: use_build_context_synchronously
      context: context,
      pageBuilder: (context, a1, a2) => CheckoutSummary(
        orderId: order.id,
        items: cData.cart.items,
        data: cData,
        orderRef: order.reference,
      ),
      barrierColor: Colors.black.withOpacity(.5),
      barrierLabel: "",
      barrierDismissible: false,
      transitionBuilder: (context, a1, a2, c) => Opacity(
        opacity: a1.value,
        child: ScaleTransition(
          scale: a1,
          child: Center(child: c),
        ),
      ),
      transitionDuration: 300.ms,
    );
  }
  // checkout(UserAddress selectedLocation, UserModel currentUser,
  //     List<RiderFirestore> f,
  //     {bool isOnline = false}) async {
  //   final List<RiderOpinion> top3 =
  //       await f.getTop3(storePoint: cData.cart.merchant.coordinates);
  //   // return;
  //   if (isOnline) {
  //     //
  //     final payment = await _api.onlinePayment(
  //       merchantId: cData.cart.merchant.id,
  //       cartIds: cData.cart.items.map((e) => e.cartID).toList(),
  //       isPickup: delType.id == 2,
  //       isPreorder: isPreorder,
  //       deliveryDate: deliveryDate,
  //       deliveryTime: deliveryTime,
  //       hasUtensils: hasUtensils,
  //       pricing: cData.pricing,
  //       points: nomnomPointsUsed.toDouble(),
  //       riderPredictions: top3,
  //       isForFriend: cData.isForFriend,
  //       storeLocation: cData.cart.merchant.coordinates,
  //       deliveryPoint: selectedLocation.coordinates,
  //       address: selectedLocation,
  //       landmark: _landmark.text,
  //       note: cData.note,
  //       name: _name.text,
  //       lastname: _lastname.text,
  //       middlename: "",
  //       mobileNumber: _phone.text,
  //       isFriendPay: isFriendPay,
  //       amount: cData.pricing.total.ceilToDouble(),
  //     );
  //     if (payment != null) {
  //       // ignore: use_build_context_synchronously
  //       await Navigator.of(context).push(
  //         MaterialPageRoute(
  //           builder: (context) => DragonpayPage(
  //             onTransactionSuccess: (txID) async {
  //
  //             },
  //             data: payment,
  //           ),
  //         ),
  //       );
  //     } else {
  //       Fluttertoast.showToast(msg: "UNABLE TO PROCESS PAYMENT");
  //     }
  //   } else {
  //     //
  //     final order = await _api.checkout(
  //       merchantId: cData.cart.merchant.id,
  //       cartIds: cData.cart.items.map((e) => e.cartID).toList(),
  //       isPickup: delType.id == 2,
  //       isPreorder: isPreorder,
  //       deliveryDate: deliveryDate,
  //       deliveryTime: deliveryTime.addMinutes(cData.etaMinute + 10),
  //       hasUtensils: hasUtensils,
  //       pricing: cData.pricing,
  //       points: nomnomPointsUsed.toDouble(),
  //       riderPredictions: top3,
  //       isForFriend: cData.isForFriend,
  //       storeLocation: cData.cart.merchant.coordinates,
  //       deliveryPoint: selectedLocation.coordinates,
  //       address: selectedLocation,
  //       landmark: _landmark.text,
  //       note: cData.note,
  //       name: _name.text,
  //       lastname: _lastname.text,
  //       isFriendPay: false,
  //       middlename: "",
  //       mobileNumber: _phone.text,
  //     );
  //     if (order != null) {
  //       final AreaSetting? settings = ref.watch(areaSettingsProvider);
  //       if (settings == null) return;
  //       // Fluttertoast.showToast(msg: "${order.reference} has been placed");
  //       await _api.codPayment(order.id);
  //       await _firestore.addNewOrder(
  //         cartItems: cData.cart.items,
  //         // isPaid: isOnline,
  //         // paymentMethod: isOnline ? "Online Payment" : "Cash On Delivery",
  //         settings: settings,
  //         order.order,
  //         cData.etaMinute,
  //         false,
  //         currentUser.id,
  //         merchant: cData.cart.merchant,
  //         items: cData.cart.items
  //             .map((e) => "${e.quantity}x ${e.menuName}")
  //             .toList()
  //             .join(','),
  //         riderIds: top3.map((e) => e.riderId).toList(),
  //         nomnomCoins: nomnomPointsUsed,
  //       );
  //       await showGeneralDialog(
  //         // ignore: use_build_context_synchronously
  //         context: context,
  //         pageBuilder: (context, a1, a2) => CheckoutSummary(
  //           orderId: order.id,
  //           items: cData.cart.items,
  //           data: cData,
  //           orderRef: order.reference,
  //         ),
  //         barrierColor: Colors.black.withOpacity(.5),
  //         barrierLabel: "",
  //         barrierDismissible: false,
  //         transitionBuilder: (context, a1, a2, c) => Opacity(
  //           opacity: a1.value,
  //           child: ScaleTransition(
  //             scale: a1,
  //             child: Center(child: c),
  //           ),
  //         ),
  //         transitionDuration: 300.ms,
  //       );
  //     }
  //   }

  //   ref.invalidate(futureCartProvider);
  //   // ref.invalidate(futureClientPointsProvider);
  // }

  GeoPoint? selectedPoint;
  int paymentMethod = 1;
  final List<String> paymentOptionPayor = ["I will pay", "My friend will pay"];

  bool editableField = false;
  final GlobalKey<FormState> _kForm = GlobalKey<FormState>();
  Widget titler({required String label, required Widget icon}) => Row(
    children: [
      icon,
      const Gap(10),
      Text(
        label,
        style: TextStyle(fontWeight: FontWeight.w500, color: Colors.black),
      ),
    ],
  );
  UserAddress? deliveryAddress;
  @override
  Widget build(BuildContext context) {
    final myLocation = ref.watch(currentLocationProvider);
    final currentUser = ref.watch(currentUserProvider);
    // final initLocation = selectedLocation;
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      "Friend's information",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Gap(15),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.white,
                    ),
                    child: Form(
                      key: _kForm,
                      child: Column(
                        children: [
                          titler(
                            label: "Friend's address",
                            icon: ImageIcon(
                              AssetImage("assets/icons/location.png"),
                              color: orangePalette,
                            ),
                          ),
                          const Gap(15),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _name,
                                  style: TextStyle(fontSize: 13),
                                  validator: (text) {
                                    if (text == null || text.isEmpty) {
                                      return "This field is required";
                                    }
                                    return null;
                                  },
                                  decoration: const InputDecoration(
                                    labelText: "First name",
                                    // hintText: "First name",
                                  ),
                                ),
                              ),
                              const Gap(10),
                              Expanded(
                                child: TextFormField(
                                  style: TextStyle(fontSize: 13),
                                  controller: _lastname,
                                  validator: (text) {
                                    if (text == null || text.isEmpty) {
                                      return "This field is required";
                                    }
                                    return null;
                                  },
                                  decoration: const InputDecoration(
                                    labelText: "Last name",
                                    // hintText: "Last name",
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Gap(10),
                          TextFormField(
                            style: TextStyle(fontSize: 13),
                            controller: _phone,
                            validator: (text) {
                              if (text == null || text.isEmpty) {
                                return "This field is required";
                              } else if (!text.isValidPhoneNumber()) {
                                return "Must be a valid phone number";
                              }
                              return null;
                            },
                            keyboardType: TextInputType.phone,
                            maxLength: 10,
                            decoration: InputDecoration(
                              labelText: "Mobile number",
                              hintText: "9XXXXXXX",
                              prefix: Text(
                                "+63",
                                style: TextStyle(fontSize: 13, color: grey),
                              ),
                            ),
                          ),
                          LocationSelector(
                            cityIDValidator: widget.data.cart.merchant.city.id,
                            onAddressCreated: (UserAddress userAddress) {
                              if (userAddress.cityID !=
                                  widget.data.cart.merchant.city.id) {
                                Fluttertoast.showToast(
                                  msg:
                                      "Merchant and selected address are in different city",
                                );
                                return;
                              }
                              setState(() {
                                deliveryAddress = userAddress;
                                selectedPoint = userAddress.coordinates;
                              });
                              final double delFee = calculateDeliveryFee(
                                store: cData.cart.merchant.coordinates,
                                location: userAddress.coordinates,
                              );
                              cData = cData.copyWith(
                                etaMinute: calculateAverageETA(
                                  point: userAddress.coordinates,
                                  store: cData.cart.merchant.coordinates,
                                ),
                                pricing: cData.pricing.copyWith(
                                  deliveryFee: delFee,
                                  total: delFee + cData.pricing.subtotal,
                                ),
                              );

                              setState(() {});
                            },
                            toUpdate: null,
                            title: "",
                          ),
                          // if (myLocation != null) ...{
                          //   const Gap(10),
                          //   MaterialButton(
                          //     height: 50,
                          //     shape: RoundedRectangleBorder(
                          //       borderRadius: BorderRadius.circular(6),
                          //       side: BorderSide(
                          //         color: orangePalette,
                          //         width: 1.5,
                          //       ),
                          //     ),
                          //     onPressed: () async {
                          //       await Navigator.push(
                          //         context,
                          //         PageRouteBuilder(
                          //             pageBuilder: (context, a1, a2) =>
                          //                 NomNomMapPicker(
                          //                     initLocation:
                          //                         deliveryAddress?.coordinates ??
                          //                             myLocation.coordinates,
                          //                     geoPointCallback: (geo) async {
                          //                       // setState(() {
                          //                       //   coordinates = geo;
                          //                       // });

                          //                       // setState(() {
                          //                       //   myPosition = geo;
                          //                       // });
                          //                       selectedPoint = geo;
                          //                       await checkLocation(geo);

                          //                     })),
                          //       );
                          //     },
                          //     child: Center(
                          //       child: Row(
                          //         mainAxisAlignment: MainAxisAlignment.center,
                          //         children: [
                          //           ImageIcon(
                          //             AssetImage("assets/icons/location.png"),
                          //             color: orangePalette,
                          //           ),
                          //           const Gap(10),
                          //           Text(
                          //             deliveryAddress == null
                          //                 ? "Select location"
                          //                 : "Re-select location",
                          //             style: TextStyle(
                          //               fontSize: 13,
                          //               fontWeight: FontWeight.w500,
                          //               color: orangePalette,
                          //             ),
                          //           )
                          //         ],
                          //       ),
                          //     ),
                          //   ),
                          // },
                          // if (selectedPoint != null) ...{
                          //   const Gap(10),
                          //   Column(
                          //     spacing: 10,
                          //     children: [
                          //       TextFormField(
                          //         enabled: true,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         controller: _landmark,
                          //         decoration: const InputDecoration(
                          //           labelText: "Landmark (Optional)",
                          //           hintText: "Place near you",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: editableField,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _address,
                          //         decoration: const InputDecoration(
                          //           labelText: "Address Line",
                          //           hintStyle: TextStyle(
                          //             fontSize: 13,
                          //             color: Colors.grey,
                          //             fontWeight: FontWeight.w500,
                          //           ),
                          //           hintText:
                          //               "Floor, Unit no., Building, House no.",
                          //         ),
                          //         // decoration: const InputDecoration(
                          //         //   labelText: "Address",
                          //         //   hintText: "Street name, Building, House no.",
                          //         // ),
                          //       ),
                          //       TextFormField(
                          //         enabled: editableField,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _street,
                          //         decoration: const InputDecoration(
                          //           labelText: "Street",
                          //           hintText: "Street name etc.",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: editableField,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _brgy,
                          //         decoration: const InputDecoration(
                          //           labelText: "Barangay",
                          //           hintText: "Barangay",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: false,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _city,
                          //         decoration: const InputDecoration(
                          //           labelText: "City",
                          //           hintText: "City",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: false,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _state,
                          //         decoration: const InputDecoration(
                          //           labelText: "Province",
                          //           hintText: "Province",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: false,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _region,
                          //         decoration: const InputDecoration(
                          //           labelText: "Region",
                          //           hintText: "Region",
                          //         ),
                          //       ),
                          //       TextFormField(
                          //         enabled: false,
                          //         style: TextStyle(
                          //           fontSize: 13,
                          //           fontWeight: FontWeight.w500,
                          //         ),
                          //         validator: (text) {
                          //           if (text == null || text.isEmpty) {
                          //             return "This field is required";
                          //           }
                          //           return null;
                          //         },
                          //         controller: _country,
                          //         decoration: const InputDecoration(
                          //           labelText: "Country",
                          //           hintText: "Country",
                          //         ),
                          //       ),
                          //     ],
                          //   ),

                          //   // const Gap(15),
                          // }
                        ],
                      ),
                    ),
                  ),
                  // const Gap(15),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      ImageIcon(
                                        AssetImage("assets/icons/card.png"),
                                        color: orangePalette,
                                        size: 15,
                                      ),
                                      const Gap(10),
                                      Text(
                                        "Payment Options",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Text(isFriendPay.toString()),
                                  if (isFriendPay) ...{
                                    InkWell(
                                      onTap: () async {
                                        await showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          builder: (context) =>
                                              PaymentOptionsChange(
                                                initialOption: paymentMethod,
                                                newOptionCallback: (int m) {
                                                  setState(() {
                                                    paymentMethod = m;
                                                  });
                                                },
                                              ),
                                        );
                                      },
                                      child: Text(
                                        "Change",
                                        style: TextStyle(
                                          color: orangePalette,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  },
                                ],
                              ),
                              const Gap(15),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    paymentMethod == 0
                                        ? "Cash"
                                        : Platform.isIOS
                                        ? "Apple Pay"
                                        : "Google Pay",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    cData.pricing.total.ceil().toAmount(),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontFamily: "",
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Row(
                        //   children: [
                        //     ImageIcon(
                        //       AssetImage("assets/icons/card.png"),
                        //       color: orangePalette,
                        //       size: 15,
                        //     ),
                        //     const Gap(10),
                        //     Text(
                        //       "Payment Options",
                        //       style: TextStyle(
                        //         fontWeight: FontWeight.w500,
                        //         color: Colors.black,
                        //       ),
                        //     ),
                        //   ],
                        // ),
                        // const Gap(15),
                        // Row(
                        //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        //   children: [
                        //     Text(
                        //       "Cash",
                        //       style: TextStyle(
                        //         fontWeight: FontWeight.w600,
                        //       ),
                        //     ),
                        //     Text(
                        //       "₱ ${cData.pricing.total.ceil().toStringAsFixed(2)}",
                        //       style: TextStyle(
                        //         fontSize: 18,
                        //         fontFamily: "",
                        //       ),
                        //     )
                        //   ],
                        // ),
                        DashedDivider(color: textField),
                        Row(
                          children: paymentOptionPayor
                              .map(
                                (e) => Expanded(
                                  child: MaterialButton(
                                    height: 45,
                                    onPressed: () {
                                      int index = paymentOptionPayor.indexOf(e);
                                      if (index == 0) {
                                        isFriendPay = false;
                                        paymentMethod = 1;
                                      } else {
                                        isFriendPay = true;
                                        paymentMethod = 0;
                                      }
                                      setState(() {});
                                    },
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      side: BorderSide(
                                        color:
                                            isFriendPay &&
                                                    paymentOptionPayor.indexOf(
                                                          e,
                                                        ) ==
                                                        1 ||
                                                !isFriendPay &&
                                                    paymentOptionPayor.indexOf(
                                                          e,
                                                        ) ==
                                                        0
                                            ? orangePalette.withOpacity(1)
                                            : Colors.transparent,
                                        width: 1.5,
                                      ),
                                    ),
                                    color:
                                        isFriendPay &&
                                                paymentOptionPayor.indexOf(e) ==
                                                    1 ||
                                            !isFriendPay &&
                                                paymentOptionPayor.indexOf(e) ==
                                                    0
                                        ? orangePalette.withOpacity(.5)
                                        : Colors.transparent,
                                    child: Center(
                                      child: Text(
                                        e,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const Gap(15),
                  UseNomnomCoins(
                    pointsCallback: (p) {
                      setState(() {
                        nomnomPointsUsed = p;
                      });
                    },
                    total:
                        (cData.pricing.subtotal.ceilToDouble() +
                            cData.pricing.deliveryFee.ceilToDouble()) -
                        cData.pricing.promoDeduction,
                  ),
                  const Gap(15),
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Column(
                      children: [
                        titler(
                          label: "Order summary",
                          icon: ImageIcon(
                            AssetImage("assets/icons/receipt.png"),
                            size: 15,
                            color: orangePalette,
                          ),
                        ),
                        const Gap(15),
                        ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(0),
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (_, i) {
                            final CartItem itm = cData.cart.items[i];
                            return Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    "${itm.quantity}x ${itm.menuName}",
                                  ),
                                ),
                                const Gap(10),
                                Text(
                                  itm.subtotal.toAmount(),
                                  style: TextStyle(
                                    fontFamily: "",
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            );
                          },
                          separatorBuilder: (_, i) =>
                              DashedDivider(color: textField, dashHeight: 1.5),
                          itemCount: cData.cart.items.length,
                        ),
                        const Gap(10),
                        Divider(color: textField),

                        /// SUMMARY
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            summaryBuilder(
                              title: "Subtotal",
                              value: cData.pricing.subtotal.ceil().toAmount(),
                            ),
                            const Gap(10),
                            summaryBuilder(
                              title: "Delivery Fee",
                              value: cData.pricing.deliveryFee
                                  .ceil()
                                  .toAmount(),
                            ),
                            if (cData.pricing.promoDeduction > 0) ...{
                              const Gap(10),
                              summaryBuilder(
                                title: "Discount",
                                value:
                                    "- ${cData.pricing.promoDeduction.toAmount()}",
                              ),
                            },
                            if (nomnomPointsUsed > 0) ...{
                              const Gap(10),
                              summaryBuilder(
                                title: "Nom Nom Coins",
                                value: "- ${nomnomPointsUsed.toAmount()}",
                              ),
                            },
                          ],
                        ),
                        // ...cData.cart.items.map(
                        //   (itm) => Row(
                        //     children: [Text("${itm.quantity}x ${itm.menuName}")],
                        //   ),
                        // )
                      ],
                    ),
                  ),
                  const Gap(15),
                  // RequestCutlery(onChanged: (bool u) {
                  //   setState(() {
                  //     hasUtensils = u;
                  //   });
                  // }),
                ],
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: SafeArea(
              child: Column(
                children: [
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
                        (cData.pricing.total - nomnomPointsUsed)
                            .ceil()
                            .toAmount(),
                        style: TextStyle(
                          fontSize: 22,
                          fontFamily: "",
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const Gap(10),
                  if (paymentMethod == 0 || isFriendPay) ...{
                    MaterialButton(
                      height: 50,
                      color: orangePalette,
                      elevation: 0,
                      onPressed: () async {
                        if (_kForm.currentState!.validate()) {
                          if (widget.data.cart.merchant.city.id !=
                              deliveryAddress?.cityID) {
                            Fluttertoast.showToast(
                              msg: "Please select a different address",
                            );
                            return;
                          }
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => true);

                          final List<RiderFirestore> f = await _firestore
                              .getRidersFromFirestore();

                          if (f.isNotEmpty) {
                            if (deliveryAddress == null) {
                              Fluttertoast.showToast(
                                msg: "Please select an address",
                              );
                              return;
                            }
                            final UserAddress newAddress = deliveryAddress =
                                deliveryAddress!.copyWith(
                                  barangay: _brgy.text,
                                  pinned: _street.text,
                                );
                            await checkout(newAddress, currentUser!, f);
                          }
                          // ref
                          //     .read(currentLocationProvider.notifier)
                          //     .update((r) => initLocation);
                          // final List<RiderOpinion> riders = f;

                          // await Future.delayed(1000.ms);
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => false);
                          if (f.isNotEmpty) {
                            // ignore: use_build_context_synchronously
                            Navigator.of(context).pop();
                          }
                        } else {
                          Fluttertoast.showToast(
                            msg: "Some fields are missing",
                          );
                        }
                      },
                      child: Center(
                        child: Text(
                          "Place Order",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  } else ...{
                    PlatformOnlinePaymentButton(
                      reshow: () async {
                        if (forReshow != null) {
                          await showPopup(forReshow!);
                        }
                      },
                      userID: currentUser!.id,
                      total:
                          ((cData.pricing.total - nomnomPointsUsed) *
                                  (paymentMethod == 1 ? 1.032 : 1))
                              .ceilToDouble(),
                      // // ref: widget.data.,
                      // total: (((((widget.data.cart.items.fold(
                      //                     0,
                      //                     (prev, n) => (prev +
                      //                             n.calculateSubtotal(
                      //                                 markUpRate))
                      //                         .toInt()) +
                      //                 widget.data.pricing.deliveryFee)) -
                      //             nomnomPointsUsed)) *
                      //         1.032)
                      //     .ceilToDouble(),
                      isValid: () => _kForm.currentState!.validate(),
                      onSuccess: (txID, externalID) async {
                        // Navigator.of(context).pop();
                        final List<RiderFirestore> f = await _firestore
                            .getRidersFromFirestore();

                        if (f.isNotEmpty) {
                          await checkout(
                            deliveryAddress!,
                            currentUser,
                            f,
                            onlineData: OnlinePaymentData(
                              additionalCharge:
                                  ((cData.pricing.total - nomnomPointsUsed) *
                                          .032)
                                      .ceilToDouble(),
                              txID: txID,
                              externalID: externalID,
                            ),
                          );
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => true);

                          ref
                              .read(currentLocationProvider.notifier)
                              .update((r) => myLocation);
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => false);
                        }
                      },
                      // items: [],
                      // items: [
                      //   PaymentItem(
                      //     status: PaymentItemStatus.final_price,
                      //     type: PaymentItemType.item,
                      //     amount: widget.data.pricing.deliveryFee
                      //         .toStringAsFixed(2),
                      //     label: "Nom Nom Delivery Fee",
                      //   ),
                      //   PaymentItem(
                      //     status: PaymentItemStatus.final_price,
                      //     type: PaymentItemType.item,
                      //     amount: widget.data.cart.items
                      //         .fold(
                      //             0,
                      //             (prev, n) =>
                      //                 (prev + n.calculateSubtotal(markUpRate))
                      //                     .toInt())
                      //         .toStringAsFixed(2),
                      //     label: "Item Subtotal",
                      //   ),
                      //   if (nomnomPointsUsed > 0) ...{
                      //     PaymentItem(
                      //       status: PaymentItemStatus.final_price,
                      //       type: PaymentItemType.item,
                      //       amount: "-$nomnomPointsUsed",
                      //       label: "Nom Nom coin discount",
                      //     ),
                      //   },
                      //   PaymentItem(
                      //     status: PaymentItemStatus.final_price,
                      //     type: PaymentItemType.total,
                      //     amount:
                      //         .toStringAsFixed(2),
                      //     label: "Total Payment",
                      //   ),
                      // ],
                    ),
                    // if (Platform.isIOS) ...{
                    //   CustomApplePayButton(
                    //       isValid: () {
                    //         if (selectedPoint == null) {
                    //           Fluttertoast.showToast(
                    //               msg: "Please select your friend's location.",
                    //               toastLength: Toast.LENGTH_LONG,
                    //               gravity: ToastGravity.CENTER);
                    //         }
                    //         return _kForm.currentState!.validate() &&
                    //             selectedPoint != null;
                    //       },
                    //       items: [
                    //         ...cData.cart.items.map(
                    //           (e) => PaymentItem(
                    //             status: PaymentItemStatus.final_price,
                    //             type: PaymentItemType.item,
                    //             label: e.menuName,
                    //             amount: e.subtotal.toStringAsFixed(2),
                    //           ),
                    //         ),
                    //         PaymentItem(
                    //           label: "Delivery Fee",
                    //           type: PaymentItemType.item,
                    //           status: PaymentItemStatus.final_price,
                    //           amount:
                    //               cData.pricing.deliveryFee.toStringAsFixed(2),
                    //         ),
                    //         PaymentItem(
                    //           label: "Nom Nom Delivery App",
                    //           type: PaymentItemType.total,
                    //           status: PaymentItemStatus.final_price,
                    //           amount: (cData.pricing.total - nomnomPointsUsed)
                    //               .ceil()
                    //               .toStringAsFixed(2),
                    //         ),
                    //       ],
                    //       onResult: (paymentResult) async {
                    //
                    //         final List<RiderFirestore> f =
                    //             await _firestore.getRidersFromFirestore();
                    //         if (deliveryAddress == null) {
                    //           Fluttertoast.showToast(
                    //               msg: "Please select an address");
                    //           return;
                    //         }
                    //         final UserAddress newAddress =
                    //             deliveryAddress!.copyWith(
                    //           barangay: _brgy.text,
                    //           street: _street.text,
                    //         );
                    //         await checkout(
                    //           newAddress,
                    //           currentUser!,
                    //           f,
                    //           onlinePaymentGateway: "Google Pay",
                    //           onlinePaymentTXId:
                    //               paymentResult['transactionIdentifier'],
                    //           gatewayFee: 0,
                    //         );
                    //         // await _api.onlinePayment(gateway: "ApplePay", orderId: orderId, amount: amount, referenceNumber: referenceNumber, transactionId: transactionId, gatewayFee: gatewayFee)
                    //       },
                    //       merchantName: "",
                    //       total: (cData.pricing.total - nomnomPointsUsed)
                    //           .ceilToDouble())
                    // } else ...{
                    //   CustomGooglePayButton(
                    //     items: [
                    //       ...cData.cart.items.map(
                    //         (e) => PaymentItem(
                    //           status: PaymentItemStatus.final_price,
                    //           type: PaymentItemType.item,
                    //           label: e.menuName,
                    //           amount: e.subtotal.toStringAsFixed(2),
                    //         ),
                    //       ),
                    //       PaymentItem(
                    //         label: "Delivery Fee",
                    //         type: PaymentItemType.item,
                    //         status: PaymentItemStatus.final_price,
                    //         amount:
                    //             cData.pricing.deliveryFee.toStringAsFixed(2),
                    //       ),
                    //       PaymentItem(
                    //         label: "Nom Nom Delivery App",
                    //         type: PaymentItemType.total,
                    //         status: PaymentItemStatus.final_price,
                    //         amount: (cData.pricing.total - nomnomPointsUsed)
                    //             .ceil()
                    //             .toStringAsFixed(2),
                    //       ),
                    //     ],
                    //     onPressed: () {
                    //       if (selectedPoint == null) {
                    //         Fluttertoast.showToast(
                    //             msg: "Please select your friend's location.",
                    //             toastLength: Toast.LENGTH_LONG,
                    //             gravity: ToastGravity.CENTER);
                    //       }
                    //       return _kForm.currentState!.validate() &&
                    //           selectedPoint != null;
                    //     },
                    //     onResult: (paymentResult) async {
                    //
                    //       final List<RiderFirestore> f =
                    //           await _firestore.getRidersFromFirestore();
                    //       if (deliveryAddress == null) {
                    //         Fluttertoast.showToast(
                    //             msg: "Please select an address");
                    //         return;
                    //       }
                    //       final UserAddress newAddress =
                    //           deliveryAddress!.copyWith(
                    //         barangay: _brgy.text,
                    //         street: _street.text,
                    //       );
                    //       await checkout(
                    //         newAddress,
                    //         currentUser!,
                    //         f,
                    //         onlinePaymentGateway: "Google Pay",
                    //         onlinePaymentTXId:
                    //             paymentResult['transactionIdentifier'],
                    //         gatewayFee: 0,
                    //       );
                    //     },
                    //     merchantName: '',
                    //     total: (cData.pricing.total - nomnomPointsUsed)
                    //         .ceilToDouble(),
                    //   )
                    // }
                  },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
