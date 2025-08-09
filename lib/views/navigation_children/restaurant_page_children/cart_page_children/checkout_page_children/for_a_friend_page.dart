import 'dart:io';
import 'dart:math';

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
import 'package:nomnom/models/firebase_rider_schedule.dart';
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
    final List<RiderOpinion> top3 = f.getFromNearestToFarthest(
      storePoint: cData.cart.merchant.coordinates,
    );
    cData.pricing.copyWith(
      total:
          ((cData.pricing.total - nomnomPointsUsed) *
                  (paymentMethod == 1 ? 1.032 : 1))
              .ceilToDouble(),
    );
    final order = await _api.checkout(
      paymentMethod: paymentMethod == 0 ? "cash" : "noncash",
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
      if (onlineData == null) {
        await _api.codPayment(order.id);
      }
      await _firestore.addNewOrder(
        cartItems: cData.cart.items,
        online: onlineData,
        settings: settings,
        order.order,
        cData.etaMinute,
        isFriendPay,
        currentUser.id,
        merchant: cData.cart.merchant,
        refCode: order.order.reference,
        items: cData.cart.items
            .map((e) => "${e.quantity}x ${e.menuName}")
            .toList()
            .join(','),
        riderIds: top3.map((e) => e.riderId).toList(),
        nomnomCoins: nomnomPointsUsed,
        paymentData: PaymentData(
          isPaid: onlineData != null,
          paymentMethod: paymentMethod == 0
              ? "Cash On Delivery"
              : "Online Payment",
        ),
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
        orderRef: order.order.reference,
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

  // QuotationModel? pendingPayment;
  // Future<bool> preCheckoutSuccessful(
  //   UserAddress selectedLocation,
  //   UserModel currentUser,
  //   List<RiderFirestore> f,
  // ) async {
  //   final List<RiderOpinion> top3 = f.getFromNearestToFarthest(
  //     storePoint: cData.cart.merchant.coordinates,
  //   );
  //   cData.pricing.copyWith(
  //     total:
  //         ((cData.pricing.total - nomnomPointsUsed) *
  //                 (paymentMethod == 1 ? 1.032 : 1))
  //             .ceilToDouble(),
  //   );
  //   final order = await _api.checkout(
  //     merchantId: cData.cart.merchant.id,
  //     cartIds: cData.cart.items.map((e) => e.cartID).toList(),
  //     isPickup: delType.id == 2,
  //     isPreorder: isPreorder,
  //     deliveryDate: deliveryDate,
  //     deliveryTime: deliveryTime,
  //     hasUtensils: hasUtensils,
  //     pricing: cData.pricing,
  //     points: nomnomPointsUsed.toDouble(),
  //     riderPredictions: top3,
  //     isForFriend: cData.isForFriend,
  //     storeLocation: cData.cart.merchant.coordinates,
  //     deliveryPoint: selectedLocation.coordinates,
  //     address: selectedLocation,
  //     landmark: _landmark.text,
  //     note: cData.note,
  //     name: _name.text,
  //     lastname: _lastname.text,
  //     isFriendPay: isFriendPay,
  //     middlename: "",
  //     mobileNumber: _phone.text,
  //   );
  //   if (order != null) {
  //     final AreaSetting? settings = ref.watch(areaSettingsProvider);
  //     // if (settings == null) return false;
  //     if (settings != null) {
  //       await _firestore.addNewOrder(
  //         customStatus: -1,
  //         cartItems: cData.cart.items,
  //         online: null,
  //         paymentData: PaymentData(
  //           isPaid: false,
  //           paymentMethod: paymentMethod == 0
  //               ? "Cash On Delivery"
  //               : "Online Payment",
  //         ),
  //         // isPaid: onlineData != null,
  //         // paymentMethod:
  //         //     onlineData != null ? "Online Payment" : "Cash On Delivery",
  //         settings: settings,
  //         order.order,
  //         cData.etaMinute,
  //         false,
  //         currentUser.id,
  //         merchant: cData.cart.merchant,
  //         refCode: order.order.reference,
  //         items: cData.cart.items
  //             .map((e) => "${e.quantity}x ${e.menuName}")
  //             .toList()
  //             .join(','),
  //         riderIds: top3.map((e) => e.riderId).toList(),
  //         nomnomCoins: nomnomPointsUsed,
  //       );
  //     }
  //     setState(() {
  //       pendingPayment = order;
  //     });
  //   }
  //   return order != null;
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
  bool _computeStoreOpenStatus({
    required String? overrideStatus,
    required Map schedule,
    required DateTime now,
  }) {
    // Handle override first
    if (overrideStatus == "open") return true;
    if (overrideStatus == "closed") return false;

    final String openTimeStr = schedule['open'] ?? "00:00:00";
    final String closeTimeStr = schedule['close'] ?? "00:00:00";
    final String? dateStr = schedule['date'];

    if (dateStr == null) return false; // no valid date

    try {
      final DateTime date = DateTime.parse(dateStr);

      // Parse open and close time based on the given date
      final openParts = openTimeStr
          .split(':')
          .map(int.parse)
          .toList(); // [08,00,00]
      final closeParts = closeTimeStr.split(':').map(int.parse).toList();

      final open = DateTime(
        date.year,
        date.month,
        date.day,
        openParts[0],
        openParts[1],
      );
      final close = DateTime(
        date.year,
        date.month,
        date.day,
        closeParts[0],
        closeParts[1],
      );

      return now.isAfter(open) && now.isBefore(close);
    } catch (e) {
      print("Invalid schedule format: $e");
      return false;
    }
  }

  Future<bool> checkIfStoreIsOpen() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('store-schedule')
          .doc(widget.data.cart.merchant.id.toString())
          .get();

      if (!doc.exists) return false;

      final data = doc.data();

      if (data == null) return false;
      final maxPrepTime = widget.data.cart.items
          .map((e) => e.prepTime)
          .reduce(max);
      final schedule = data['current_schedule'] as Map<String, dynamic>? ?? {};
      final override = data['override_status'] as String?;
      if (override == "open") return true;
      if (override == "closed") {
        Fluttertoast.showToast(
          msg: "${widget.data.cart.merchant.name.capitalizeWords()} is closed",
          gravity: ToastGravity.CENTER,
          toastLength: Toast.LENGTH_LONG,
        );
        return false;
      }
      final DateTime prepReadyTime = DateTime.now().add(
        Duration(minutes: maxPrepTime),
      );
      final String closeTimeStr = schedule['close'] ?? "00:00:00";
      final String? dateStr = schedule['date'];
      if (dateStr == null) return false;
      final now = DateTime.now();

      final bool state = _computeStoreOpenStatus(
        overrideStatus: override,
        schedule: schedule,
        now: now,
      );
      if (!state) {
        Fluttertoast.showToast(
          msg: "${widget.data.cart.merchant.name.capitalizeWords()} is closed",
          gravity: ToastGravity.CENTER,
          toastLength: Toast.LENGTH_LONG,
        );
        return false;
      }
      final closeParts = closeTimeStr.split(':').map(int.parse).toList();
      final DateTime date = DateTime.parse(dateStr);
      final closeTime = DateTime(
        date.year,
        date.month,
        date.day,
        closeParts[0],
        closeParts[1],
      );
      if (prepReadyTime.isAfter(closeTime)) {
        Fluttertoast.showToast(
          msg: "Max preparation time is beyond store closing hours.",
          gravity: ToastGravity.CENTER,
          toastLength: Toast.LENGTH_LONG,
        );
        return false;
      }

      return state;
    } catch (e, s) {
      Fluttertoast.showToast(
        msg:
            "Something went wrong while checking the schedule of ${widget.data.cart.merchant.name.capitalizeWords()}",
        gravity: ToastGravity.CENTER,
        toastLength: Toast.LENGTH_LONG,
      );
      return false;
    }
  }

  UserAddress? deliveryAddress;
  @override
  Widget build(BuildContext context) {
    final myLocation = ref.watch(currentLocationProvider);
    final currentUser = ref.watch(currentUserProvider);
    final activeRiders = ref.watch(currentActiveRiders);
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
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          paymentMethod == 0
                                              ? "Cash"
                                              : "Online Payment",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        if (paymentMethod == 1) ...{
                                          Text(
                                            "Please wait until the payment gateway redirect you back on this page or you will lose your data.",
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: ColorPalette.sred,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        },
                                      ],
                                    ),
                                  ),
                                  // Text(
                                  //   paymentMethod == 0
                                  //       ? "Cash On Delivery"
                                  //       : "Online Payment",
                                  //   style: TextStyle(
                                  //     fontWeight: FontWeight.w600,
                                  //   ),
                                  // ),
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
                  if (paymentMethod == 0) ...{
                    MaterialButton(
                      height: 50,
                      color: orangePalette,
                      elevation: 0,
                      onPressed: () async {
                        final bool isOpen = await checkIfStoreIsOpen();
                        if (!isOpen) {
                          return;
                        }
                        final List<int> activeRiderIds =
                            (activeRiders.value ?? [])
                                .map((e) => e.riderID)
                                .toList();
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

                          if ((activeRiders.value ?? []).isEmpty) {
                            Fluttertoast.showToast(
                              msg: "No active riders in your area",
                            );
                            return;
                          }
                          if (deliveryAddress == null) {
                            Fluttertoast.showToast(
                              msg: "Please select an address",
                            );
                            return;
                          }
                          final List<RiderFirestore> f = await _firestore
                              .getRidersFromFirestore();
                          final List<RiderFirestore> activeRiderresult = f
                              .where(
                                (rider) =>
                                    activeRiderIds.contains(rider.riderId),
                              )
                              .toList();
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => true);

                          final UserAddress newAddress = deliveryAddress =
                              deliveryAddress!.copyWith(
                                barangay: _brgy.text,
                                pinned: _street.text,
                              );
                          await checkout(
                            newAddress,
                            currentUser!,
                            activeRiderresult,
                          );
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
                      isPayable: () async {
                        if (!_kForm.currentState!.validate()) {
                          Fluttertoast.showToast(
                            msg: "Some fields are missing",
                          );
                          return false;
                        }
                        if (!_kForm.currentState!.validate()) {
                          Fluttertoast.showToast(
                            msg: "Some fields are missing",
                          );
                          return false;
                        }
                        final bool isOpen = await checkIfStoreIsOpen();
                        if (!isOpen) {
                          print("ASDASD");
                          return false;
                        }

                        final List<RiderFirestore> f = await _firestore
                            .getRidersFromFirestore();
                        final List<FireActiveSchedule> activeRiders =
                            await _firestore.getActiveRiders(
                              cityID: widget.data.cart.merchant.city.id,
                            );
                        if (activeRiders.isEmpty) {
                          Fluttertoast.showToast(
                            msg: "No active riders in your area",
                          );
                          return false;
                        }
                        final List<RiderFirestore> activeRiderresult = f
                            .where(
                              (rider) => activeRiders
                                  .map((e) => e.riderID)
                                  .toList()
                                  .contains(rider.riderId),
                            )
                            .toList();
                        bool ridersAvailable = await _api.checkRider(
                          merchantID: widget.data.cart.merchant.id,
                          riderIds: activeRiderresult
                              .map((e) => e.riderId)
                              .toList(),
                        );
                        if (!ridersAvailable) {
                          Fluttertoast.showToast(
                            msg: "Riders are loaded, Please try again later",
                          );
                        }
                        print("RIDERS AVAILABLE : $ridersAvailable");
                        return true;
                      },
                      // hasCheckout: () async {

                      // },
                      onFail: () async {
                        await Fluttertoast.showToast(msg: "Payment failed");
                      },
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
                      isValid: () => _kForm.currentState!.validate(),
                      onSuccess: (txID, externalID) async {
                        // print("DD");

                        ref
                            .read(cartLoadingProvider.notifier)
                            .update((r) => true);
                        final List<RiderFirestore> f = await _firestore
                            .getRidersFromFirestore();
                        final List<FireActiveSchedule> activeRiders =
                            await _firestore.getActiveRiders(
                              cityID: widget.data.cart.merchant.city.id,
                            );
                        if (activeRiders.isEmpty) {
                          Fluttertoast.showToast(
                            msg: "No active riders in your area",
                          );
                          return false;
                        }
                        final List<RiderFirestore> activeRiderresult = f
                            .where(
                              (rider) => activeRiders
                                  .map((e) => e.riderID)
                                  .toList()
                                  .contains(rider.riderId),
                            )
                            .toList();

                        await checkout(
                          deliveryAddress!,
                          currentUser,
                          activeRiderresult,
                        );
                        // if (!result) {
                        //   ref
                        //       .read(cartLoadingProvider.notifier)
                        //       .update((r) => false);
                        // }
                        // return result;
                        // await _firestore.updateOnlinePayment(
                        //   refcode: pendingPayment!.order.reference,
                        //   txID: txID,
                        //   eID: externalID,
                        //   additionalcharge:
                        //       ((cData.pricing.total - nomnomPointsUsed) * .032)
                        //           .ceilToDouble(),
                        // );
                        ref
                            .read(cartLoadingProvider.notifier)
                            .update((r) => false);

                        // await showPopup(pendingPayment!);
                      },
                    ),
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
