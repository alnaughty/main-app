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
import 'package:nomnom/services/env_service.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/add_new_address_page.dart'
    show AddNewAddressPage;
import 'package:nomnom/views/navigation_children/drawer_display.dart';
import 'package:nomnom/views/navigation_children/location_selector.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/checkout_summary.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/use_nomnom_coins.dart';
import 'package:nomnom/views/navigation_children/show_addresses.dart';
import 'package:url_launcher/url_launcher_string.dart';

class OnlinePaymentData {
  final String? txID, externalID;
  final double additionalCharge;
  const OnlinePaymentData({
    required this.txID,
    required this.externalID,
    required this.additionalCharge,
  });
}

// ignore: must_be_immutable
class PlaceOrderPage extends ConsumerStatefulWidget {
  const PlaceOrderPage({super.key, required this.data});
  final CheckoutData data;

  // final ValueChanged<UserAddress> onAddressChanged;
  @override
  ConsumerState<PlaceOrderPage> createState() => PlaceOrderPageState();
}

class PlaceOrderPageState extends ConsumerState<PlaceOrderPage>
    with ColorPalette {
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
  final TextEditingController _landmark = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _mddleName = TextEditingController();
  final TextEditingController _lastname = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final EnvService _env = EnvService.instance;
  final CartApi _api = CartApi();
  late DeliveryType delType = data.deliveryType;
  late DateTime deliveryDate = data.deliveryDate;
  late TimeOfDay deliveryTime = data.deliveryTime;
  late bool isPreorder = data.isPreorder;
  int paymentMethod = 0;
  final GlobalKey<FormState> _kForm = GlobalKey<FormState>();
  updateCheckoutData(CheckoutData n) {
    data = n;
    setState(() {});
  }

  late CheckoutData data = widget.data;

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

  int calculateAverageETA({
    required UserAddress deliveryAddress,
    required GeoPoint store,
    double speed = 30,
  }) {
    // if (stores.isEmpty) {
    //   throw ArgumentError("At least one store is required.");
    // }
    double totalDistance = 0.0;
    double distance = store.calculateETAMinutes(
      deliveryAddress.coordinates,
      speed: speed,
    );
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

  late final bool hasUtensils = widget.data.hasUtensils;
  final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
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
  bool editablePhone = true;
  bool editableName = true;
  bool editableLastname = true;
  bool editableMiddlename = true;
  int nomnomPointsUsed = 0;
  initContactInfo() {
    final currentUser = ref.watch(currentUserProvider);
    if (currentUser == null) return;
    _name.text = currentUser.firstname;
    _mddleName.text = currentUser.middlename ?? "";
    _lastname.text = currentUser.lastname;
    _phone.text = currentUser.phoneNumber ?? "";
    editablePhone = _phone.text.isEmpty;
    editableLastname = _lastname.text.isEmpty;
    editableName = _name.text.isEmpty;
    editableMiddlename = _mddleName.text.isEmpty;
    setState(() {});
  }

  // Future<void> payOnline() async {
  //   try {
  //     final PaymentItem item = PaymentItem(
  //       status: PaymentItemStatus.final_price,
  //       amount: "${(data.pricing.total - nomnomPointsUsed).ceilToDouble()}",
  //     );
  //     final PayProvider provider =
  //         Platform.isIOS ? PayProvider.apple_pay : PayProvider.google_pay;
  //     final jsonString = Platform.isIOS ? "apay.json" : "gpay.json";
  //     final jsonConfig = await rootBundle.loadString(jsonString);
  //     final Pay pay =
  //         Pay({provider: PaymentConfiguration.fromJsonString(jsonConfig)});
  //     final bool canPay = await pay.userCanPay(provider);
  //
  //     // return;
  //     if (canPay) {
  //       await pay.showPaymentSelector(
  //         provider,
  //         [item],
  //       ).then((v) {
  //
  //       });
  //     } else {
  //       Fluttertoast.showToast(msg: "Make sure your device is logged in");
  //     }
  //   } catch (e) {
  //
  //     return;
  //   }
  // }
  QuotationModel? forReshow;
  @override
  void initState() {
    // TODO: implement initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        selectedLocation = ref.read(currentLocationProvider);
      });
      initContactInfo();
      final loc = ref.read(currentLocationProvider);
      if (loc != null) {
        _landmark.text = loc.landmark ?? "";
      }
    });
    super.initState();
  }

  checkout(
    UserAddress selectedLocation,
    UserModel currentUser,
    List<RiderFirestore> f, {
    OnlinePaymentData? onlineData,
  }) async {
    final List<RiderOpinion> top3 = await f.getTop3(
      storePoint: data.cart.merchant.coordinates,
    );
    data.pricing.copyWith(
      total:
          ((data.pricing.total - nomnomPointsUsed) *
                  (paymentMethod == 1 ? 1.032 : 1))
              .ceilToDouble(),
    );
    final order = await _api.checkout(
      landmark: selectedLocation.landmark,
      merchantId: data.cart.merchant.id,
      cartIds: data.cart.items.map((e) => e.cartID).toList(),
      isPickup: delType.id == 2,
      isPreorder: isPreorder,
      deliveryDate: deliveryDate,
      deliveryTime: deliveryTime,
      hasUtensils: hasUtensils,
      pricing: data.pricing,
      points: nomnomPointsUsed.toDouble(),
      riderPredictions: top3,
      isForFriend: data.isForFriend,
      storeLocation: data.cart.merchant.coordinates,
      deliveryPoint: selectedLocation.coordinates,
      address: selectedLocation,
      note: data.note,
      name: _name.text,
      lastname: _lastname.text,
      isFriendPay: false,
      middlename: _mddleName.text,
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
        cartItems: data.cart.items,
        online: onlineData,
        // isPaid: onlineData != null,
        // paymentMethod:
        //     onlineData != null ? "Online Payment" : "Cash On Delivery",
        settings: settings,
        order.order,
        data.etaMinute,
        false,
        currentUser.id,
        merchant: data.cart.merchant,
        items: data.cart.items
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
        items: data.cart.items,
        data: data,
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

  UserAddress? selectedLocation;
  @override
  Widget build(BuildContext context) {
    // final selectedLocation = ref.watch(currentLocationProvider);
    final List<UserAddress> userAddresses =
        ref.watch(addressChoiceProvider) ?? [];
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final markUpRate = settings == null
        ? .03
        : settings.setting.markupRate / 100;
    // final initLocation = selectedLocation;
    // final FirebaseCoin points = ref.watch(clientPointProvider);
    final currentUser = ref.watch(currentUserProvider);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      color: Colors.white,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                ImageIcon(
                                  AssetImage(
                                    delType.id == 1
                                        ? "assets/icons/location.png"
                                        : "assets/icons/bag_filled.png",
                                  ),
                                  color: orangePalette,
                                ),
                                const Gap(10),
                                Text(
                                  delType.id == 1
                                      ? "Delivery address"
                                      : "Pick Up",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                            if (selectedLocation != null) ...{
                              InkWell(
                                onTap: () async {
                                  await showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    constraints: BoxConstraints(
                                      maxHeight:
                                          MediaQuery.sizeOf(context).height *
                                          .5,
                                    ),
                                    builder: (_) => ShowAddresses(
                                      isAutoUpdate: false,
                                      onSelect: (UserAddress address) async {
                                        print(
                                          "MISMATCH ADDRESS: ${address.cityID != widget.data.cart.merchant.city.id}",
                                        );
                                        if (address.cityID !=
                                            widget.data.cart.merchant.city.id) {
                                          Navigator.of(context).pop();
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
                                                  title: Text(
                                                    "Address Mismatch!",
                                                  ),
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
                                                        Navigator.of(
                                                          context,
                                                        ).pop();
                                                      },
                                                      child: Text("OK"),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          return;
                                        }

                                        selectedLocation = address;
                                        final double
                                        delFee = calculateDeliveryFee(
                                          store: data.cart.merchant.coordinates,
                                        );
                                        _landmark.clear();
                                        data = data.copyWith(
                                          etaMinute: calculateAverageETA(
                                            deliveryAddress: address,
                                            store:
                                                data.cart.merchant.coordinates,
                                          ),
                                          pricing: data.pricing.copyWith(
                                            deliveryFee: delFee,
                                            total:
                                                delFee + data.pricing.subtotal,
                                          ),
                                        );
                                        _landmark.text = address.landmark ?? "";
                                        ref
                                            .read(
                                              defaultAddressIdProvider.notifier,
                                            )
                                            .update((r) => address.id);
                                        _firebase
                                            .listenToActiveRiders(
                                              cityName: address.city,
                                            )
                                            .listen((ondata) {
                                              ref
                                                  .read(
                                                    currentLocationProvider
                                                        .notifier,
                                                  )
                                                  .update((state) => address);
                                              ref
                                                  .read(
                                                    currentActiveRidersStateProvider
                                                        .notifier,
                                                  )
                                                  .update((r) => ondata);
                                            });
                                        ref
                                            .read(currentUserProvider.notifier)
                                            .updateDefaultAddress(address.id);
                                        setState(() {});
                                        // data.etaMinute =
                                        //     calculateAverageETA(
                                        //   deliveryAddress: address,
                                        //   store: widget
                                        //       .data.cart.merchant.coordinates,
                                        // );
                                      },
                                    ),
                                  );
                                  // selectedLocation.id ==
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    children: [
                                      ImageIcon(
                                        AssetImage("assets/icons/pen.png"),
                                        color: grey,
                                        size: 15,
                                      ),
                                      const Gap(10),
                                      Text(
                                        "Update",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: grey,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            },
                          ],
                        ),
                        if (selectedLocation != null) ...{
                          const Gap(10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                selectedLocation!.title.capitalize(),
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              if (selectedLocation!.title.toLowerCase() ==
                                  "current location") ...{
                                Text(selectedLocation!.pinned),
                              } else ...{
                                Text(
                                  "${selectedLocation!.addressLine}, ${selectedLocation!.barangay}, ${selectedLocation!.city}, ${selectedLocation!.state}",
                                ),
                              },
                            ],
                          ),
                          if (selectedLocation!.title.toLowerCase() ==
                              "current location") ...{
                            const Gap(10),
                            LocationSelector(
                              showDetails: false,
                              toUpdate: selectedLocation,
                              onAddressCreated: (address) async {
                                // await saveAndUpdate(d);
                                selectedLocation = address;
                                final double delFee = calculateDeliveryFee(
                                  store: data.cart.merchant.coordinates,
                                );
                                _landmark.clear();
                                data = data.copyWith(
                                  etaMinute: calculateAverageETA(
                                    deliveryAddress: address,
                                    store: data.cart.merchant.coordinates,
                                  ),
                                  pricing: data.pricing.copyWith(
                                    deliveryFee: delFee,
                                    total: delFee + data.pricing.subtotal,
                                  ),
                                );
                                _landmark.text = address.landmark ?? "";
                                setState(() {});
                                Navigator.of(context).pop();
                              },
                              title: selectedLocation!.title,
                            ),
                          },
                        } else ...{
                          const Gap(10),
                          MaterialButton(
                            onPressed: () async {
                              if (userAddresses.isEmpty) {
                                await Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => AddNewAddressPage(
                                      onSubmit: () {
                                        setState(() {});
                                      },
                                      createdAddress: (address) {
                                        selectedLocation = address;
                                        final double
                                        delFee = calculateDeliveryFee(
                                          store: data.cart.merchant.coordinates,
                                        );
                                        _landmark.clear();
                                        data = data.copyWith(
                                          etaMinute: calculateAverageETA(
                                            deliveryAddress: address,
                                            store:
                                                data.cart.merchant.coordinates,
                                          ),
                                          pricing: data.pricing.copyWith(
                                            deliveryFee: delFee,
                                            total:
                                                delFee + data.pricing.subtotal,
                                          ),
                                        );
                                        _landmark.text = address.landmark ?? "";
                                        setState(() {});
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                  ),
                                );
                              } else {
                                await showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  constraints: BoxConstraints(
                                    maxHeight:
                                        MediaQuery.sizeOf(context).height * .5,
                                  ),
                                  builder: (_) => ShowAddresses(
                                    // newlyCreatedValue: (n) {
                                    //
                                    //   Navigator.of(context).pop();
                                    //   setState(() {
                                    //     selectedLocation = n;
                                    //   });
                                    // },
                                    onSelect: (UserAddress address) {
                                      selectedLocation = address;
                                      final double delFee =
                                          calculateDeliveryFee(
                                            store:
                                                data.cart.merchant.coordinates,
                                          );
                                      _landmark.clear();
                                      data = data.copyWith(
                                        etaMinute: calculateAverageETA(
                                          deliveryAddress: address,
                                          store: data.cart.merchant.coordinates,
                                        ),
                                        pricing: data.pricing.copyWith(
                                          deliveryFee: delFee,
                                          total: delFee + data.pricing.subtotal,
                                        ),
                                      );
                                      _landmark.text = address.landmark ?? "";

                                      setState(() {});

                                      // data.etaMinute =
                                      //     calculateAverageETA(
                                      //   deliveryAddress: address,
                                      //   store: widget
                                      //       .data.cart.merchant.coordinates,
                                      // );
                                    },
                                  ),
                                );
                              }
                            },
                            height: 50,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(
                                color: orangePalette,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Hero(
                                tag: "add-address",
                                child: Text(
                                  userAddresses.isNotEmpty
                                      ? "Select address"
                                      : "Add new address",
                                  style: TextStyle(
                                    fontFamily: "Poppins",
                                    color: orangePalette,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        },
                        // if (delType.id == 1) ...{
                        DashedDivider(dashHeight: 1.5, color: textField),
                        //   // TextField(
                        //   //   controller: _landmark,
                        //   //   style: TextStyle(
                        //   //     fontSize: 12,
                        //   //   ),
                        //   //   decoration: InputDecoration(
                        //   //     label: Text(
                        //   //       "Landmark (optional)",
                        //   //       style: TextStyle(
                        //   //         fontSize: 12,
                        //   //       ),
                        //   //     ),
                        //   //     hintText: "Places near you",
                        //   //   ),
                        //   // )
                        // },
                      ],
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
                        titler(
                          label: "Contact Info",
                          icon: Icon(Icons.person, color: orangePalette),
                        ),
                        const Gap(15),
                        Form(
                          key: _kForm,
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      style: TextStyle(fontSize: 12),
                                      enabled: editableName,
                                      validator: (text) {
                                        if (text == null || text.isEmpty) {
                                          return "This field is required";
                                        }
                                        return null;
                                      },
                                      controller: _name,
                                      decoration: const InputDecoration(
                                        labelText: "First name",
                                        hintText: "First name",
                                      ),
                                    ),
                                  ),
                                  const Gap(10),
                                  Expanded(
                                    child: TextFormField(
                                      style: TextStyle(fontSize: 12),
                                      // validator: (text) {
                                      //   if (text == null || text.isEmpty) {
                                      //     return "This field is required";
                                      //   }
                                      //   return null;
                                      // },
                                      controller: _mddleName,
                                      decoration: InputDecoration(
                                        labelText: "Middle name (optional)",
                                        hintText: "Middle name",
                                        hintStyle: TextStyle(
                                          fontSize: 12,
                                          color: grey,
                                        ),
                                        labelStyle: TextStyle(
                                          fontSize: 12,
                                          color: grey,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(10),
                              TextFormField(
                                style: TextStyle(fontSize: 12),
                                validator: (text) {
                                  if (text == null || text.isEmpty) {
                                    return "This field is required";
                                  }
                                  return null;
                                },
                                enabled: editableLastname,
                                controller: _lastname,
                                decoration: const InputDecoration(
                                  labelText: "Lastname",
                                  hintText: "Lastname",
                                ),
                              ),
                              const Gap(10),
                              TextFormField(
                                enabled: editablePhone,
                                style: TextStyle(fontSize: 12),
                                keyboardType: TextInputType.numberWithOptions(),
                                validator: (text) {
                                  if (text == null || text.isEmpty) {
                                    return "This field is required";
                                  } else if (!text.isValidPhoneNumber()) {
                                    return "Must be a valid phone number";
                                  }
                                  return null;
                                },
                                controller: _phone,
                                decoration: InputDecoration(
                                  labelText: "Contact Number",
                                  hintText: "9XXXXXXX",
                                  prefix: Text(
                                    "+63",
                                    style: TextStyle(fontSize: 12, color: grey),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            InkWell(
                              onTap: () async {
                                await showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  builder: (context) => PaymentOptionsChange(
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
                          ],
                        ),
                        const Gap(15),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              paymentMethod == 0 ? "Cash" : "Online Payment",
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              data.pricing.total.ceil().toAmount(),
                              style: TextStyle(fontSize: 18, fontFamily: ""),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Gap(15),
                  // Container(
                  //   padding: const EdgeInsets.all(15),
                  //   decoration: BoxDecoration(
                  //     color: Colors.white,
                  //     borderRadius: BorderRadius.circular(6),
                  //   ),
                  //   child: Row(
                  //     children: [
                  //       GestureDetector(
                  //         onTap: () {
                  //           setState(() {
                  //             if (nomnomPointsUsed == 0) {
                  //               if (points < 5) {
                  //                 Fluttertoast.showToast(
                  //                     msg: "Cannot use points yet");
                  //                 return;
                  //               }
                  //               nomnomPointsUsed = points;
                  //             } else {
                  //               nomnomPointsUsed = 0.0;
                  //             }
                  //           });
                  //         },
                  //         child: Container(
                  //           padding: EdgeInsets.all(12),
                  //           decoration: BoxDecoration(
                  //             borderRadius: BorderRadius.circular(3),
                  //             color: nomnomPointsUsed == 0
                  //                 ? textField
                  //                 : orangePalette,
                  //           ),
                  //           child: Text(
                  //             "${points.toStringAsFixed(2)}pts",
                  //             style: TextStyle(
                  //               fontSize: 16,
                  //               color: Colors.white,
                  //               fontWeight: FontWeight.w600,
                  //             ),
                  //           ),
                  //         ),
                  //       ),
                  //       const Gap(15),
                  //       Expanded(
                  //         child: Column(
                  //           crossAxisAlignment: CrossAxisAlignment.start,
                  //           children: [
                  //             Text(
                  //               "Use nomnom coins?",
                  //               style: TextStyle(
                  //                 fontWeight: FontWeight.w600,
                  //               ),
                  //             ),
                  //             Text(
                  //               "Should atleast have 5 points to use this feature",
                  //               style: TextStyle(
                  //                 fontSize: 12,
                  //                 color: grey,
                  //               ),
                  //             )
                  //           ],
                  //         ),
                  //       )
                  //     ],
                  //   ),
                  // ),
                  UseNomnomCoins(
                    pointsCallback: (p) {
                      setState(() {
                        nomnomPointsUsed = p;
                      });
                    },
                    total:
                        (data.pricing.subtotal.ceilToDouble() +
                            data.pricing.deliveryFee.ceilToDouble()) -
                        data.pricing.promoDeduction,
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
                            final CartItem itm = data.cart.items[i];
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${itm.quantity}x ${itm.menuName}",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      if (itm.options.isNotEmpty) ...{
                                        const Gap(5),
                                        Text(
                                          itm.options
                                              .where(
                                                (x) => x.options.isNotEmpty,
                                              )
                                              .map(
                                                (e) =>
                                                    "${e.name}: ${e.options.where((x) => x.name.isNotEmpty).map((ee) => ee.suboption == null ? ee.name : ee.suboption?.name).toList().join(', ')}",
                                              )
                                              .toList()
                                              .join(', '),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      },
                                      if (itm.instruction.isNotEmpty) ...{
                                        const Gap(10),
                                        Text(
                                          itm.instruction,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: grey,
                                          ),
                                        ),
                                      },
                                    ],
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
                          itemCount: data.cart.items.length,
                        ),
                        const Gap(10),
                        Divider(color: textField),

                        /// SUMMARY
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            summaryBuilder(
                              title: "Subtotal",
                              value: data.pricing.subtotal.ceil().toAmount(),
                            ),
                            const Gap(10),
                            summaryBuilder(
                              title: "Delivery Fee",
                              value: data.pricing.deliveryFee.ceil().toAmount(),
                            ),
                            if (data.pricing.promoDeduction > 0) ...{
                              const Gap(10),
                              summaryBuilder(
                                title: "Discount",
                                value:
                                    "- ${data.pricing.promoDeduction.toAmount()}",
                              ),
                            },
                            if (nomnomPointsUsed > 0) ...{
                              const Gap(10),
                              summaryBuilder(
                                title: "Nom Nom Coins",
                                value: "- ${nomnomPointsUsed.toAmount()}",
                              ),
                            },
                            if (paymentMethod == 1) ...{
                              const Gap(10),
                              summaryBuilder(
                                title: "Online Payment Fee",
                                value:
                                    ((data.pricing.total - nomnomPointsUsed) *
                                            .032)
                                        .ceil()
                                        .toAmount(),
                              ),
                            },
                          ],
                        ),
                        // ...data.cart.items.map(
                        //   (itm) => Row(
                        //     children: [Text("${itm.quantity}x ${itm.menuName}")],
                        //   ),
                        // )
                      ],
                    ),
                  ),
                  const Gap(15),

                  // Container(

                  // ),
                  const Gap(20),
                  Center(
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 250),
                      child: Column(
                        children: [
                          Text(
                            "By completing this order, I agree to all",
                            style: TextStyle(fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                          InkWell(
                            onTap: () async {
                              await launchUrlString(
                                "https://www.nomnomdelivery.com/terms-conditions",
                              );
                            },
                            child: Text(
                              "Terms & Conditions",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: orangePalette,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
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
                        ((data.pricing.total - nomnomPointsUsed) *
                                (paymentMethod == 1 ? 1.032 : 1))
                            .ceil()
                            .toAmount(),
                        style: TextStyle(
                          fontFamily: "",
                          fontSize: 22,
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
                        if (selectedLocation == null) {
                          Fluttertoast.showToast(
                            msg: "Please select delivery address",
                            toastLength: Toast.LENGTH_LONG,
                            gravity: ToastGravity.CENTER,
                          );
                          return;
                        }
                        if (_kForm.currentState!.validate()) {
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => true);

                          final List<RiderFirestore> f = await _firebase
                              .getRidersFromFirestore();

                          if (f.isNotEmpty) {
                            await checkout(selectedLocation!, currentUser!, f);
                          }
                          // ref
                          //     .read(currentLocationProvider.notifier)
                          //     .update((r) => initLocation);
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => false);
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
                          ((data.pricing.total - nomnomPointsUsed) *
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
                        final List<RiderFirestore> f = await _firebase
                            .getRidersFromFirestore();

                        if (f.isNotEmpty) {
                          await checkout(
                            selectedLocation!,
                            currentUser,
                            f,
                            onlineData: OnlinePaymentData(
                              additionalCharge:
                                  ((data.pricing.total - nomnomPointsUsed) *
                                          .032)
                                      .ceilToDouble(),
                              txID: txID,
                              externalID: externalID,
                            ),
                          );
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => true);

                          // ref
                          //     .read(currentLocationProvider.notifier)
                          //     .update((r) => initLocation);
                          ref
                              .read(cartLoadingProvider.notifier)
                              .update((r) => false);
                        }

                        //
                        //
                        // Fluttertoast.showToast(
                        //     msg: result['status'] ?? "Payment integrated");
                        // if (result['token'].toString().isNotEmpty) {
                        //   //for production
                        // } else {
                        //   // sandbox
                        //   if (Platform.isIOS) {

                        //   }
                        // }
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
                  },
                  // if (paymentMethod == 0) ...{

                  // } else ...{
                  //   MaterialButton(
                  //     height: 50,
                  //     color: orangePalette,
                  //     elevation: 0,
                  //     onPressed: () async {
                  //       if (_kForm.currentState!.validate()) {
                  //         ref
                  //             .read(cartLoadingProvider.notifier)
                  //             .update((r) => true);

                  //         final List<RiderFirestore> f =
                  //             await _firebase.getRidersFromFirestore();

                  //         if (f.isNotEmpty) {
                  //           await checkout(selectedLocation!, currentUser!, f);
                  //         }
                  //         ref
                  //             .read(currentLocationProvider.notifier)
                  //             .update((r) => initLocation);

                  //         // final List<RiderOpinion> riders = f;

                  //         // await Future.delayed(1000.ms);
                  //         ref
                  //             .read(cartLoadingProvider.notifier)
                  //             .update((r) => false);
                  //         // if (f.isNotEmpty) {
                  //         //   // ignore: use_build_context_synchronously
                  //         //   Navigator.of(context).pop();
                  //         // }
                  //       }
                  //     },
                  //     child: Center(
                  //         child: Text(
                  //       "Place Order",
                  //       style: TextStyle(
                  //         color: Colors.white,
                  //         fontWeight: FontWeight.w500,
                  //       ),
                  //     )),
                  //   ),
                  //   // if (Platform.isIOS) ...{
                  //   //   CustomApplePayButton(
                  //   //     isValid: () => _kForm.currentState!.validate(),
                  //   //     items: [
                  //   //       ...data.cart.items.map(
                  //   //         (e) => PaymentItem(
                  //   //           status: PaymentItemStatus.final_price,
                  //   //           type: PaymentItemType.item,
                  //   //           label: e.menuName,
                  //   //           amount: e.subtotal.toStringAsFixed(2),
                  //   //         ),
                  //   //       ),
                  //   //       PaymentItem(
                  //   //         label: "Delivery Fee",
                  //   //         type: PaymentItemType.item,
                  //   //         status: PaymentItemStatus.final_price,
                  //   //         amount: data.pricing.deliveryFee.toStringAsFixed(2),
                  //   //       ),
                  //   //       PaymentItem(
                  //   //         label: "Nom Nom Delivery App",
                  //   //         type: PaymentItemType.total,
                  //   //         status: PaymentItemStatus.final_price,
                  //   //         amount: (data.pricing.total - nomnomPointsUsed)
                  //   //             .ceil()
                  //   //             .toStringAsFixed(2),
                  //   //       ),
                  //   //     ],
                  //   //     onResult: (paymentResult) async {
                  //   //       if (_kForm.currentState!.validate()) {
                  //   //
                  //   //         final List<RiderFirestore> f =
                  //   //             await _firebase.getRidersFromFirestore();
                  //   //         await checkout(
                  //   //           selectedLocation!,
                  //   //           currentUser!,
                  //   //           f,
                  //   //           onlinePaymentGateway: "ApplePay",
                  //   //           onlinePaymentTXId:
                  //   //               paymentResult['transactionIdentifier'],
                  //   //           gatewayFee: 0,
                  //   //         );
                  //   //         ref
                  //   //             .read(currentLocationProvider.notifier)
                  //   //             .update((r) => initLocation);
                  //   //         // final List<RiderOpinion> riders = f;

                  //   //         // await Future.delayed(1000.ms);
                  //   //         ref
                  //   //             .read(cartLoadingProvider.notifier)
                  //   //             .update((r) => false);
                  //   //         // if (f.isNotEmpty) {
                  //   //         //   // ignore: use_build_context_synchronously
                  //   //         //   Navigator.of(context).pop();
                  //   //         // }
                  //   //       }
                  //   //       // await _api.onlinePayment(gateway: "ApplePay", orderId: orderId, amount: amount, referenceNumber: referenceNumber, transactionId: transactionId, gatewayFee: gatewayFee)
                  //   //     },
                  //   //     merchantName: "",
                  //   //     total: (data.pricing.total - nomnomPointsUsed)
                  //   //         .ceilToDouble(),
                  //   //   )
                  //   // } else ...{
                  //   //   CustomGooglePayButton(
                  //   //     onPressed: () => _kForm.currentState!.validate(),
                  //   //     items: [
                  //   //       ...data.cart.items.map(
                  //   //         (e) => PaymentItem(
                  //   //           status: PaymentItemStatus.final_price,
                  //   //           type: PaymentItemType.item,
                  //   //           label: e.menuName,
                  //   //           amount: e.subtotal.toStringAsFixed(2),
                  //   //         ),
                  //   //       ),
                  //   //       PaymentItem(
                  //   //         label: "Delivery Fee",
                  //   //         type: PaymentItemType.item,
                  //   //         status: PaymentItemStatus.final_price,
                  //   //         amount: data.pricing.deliveryFee.toStringAsFixed(2),
                  //   //       ),
                  //   //       PaymentItem(
                  //   //         label: "Nom Nom Delivery App",
                  //   //         type: PaymentItemType.total,
                  //   //         status: PaymentItemStatus.final_price,
                  //   //         amount: (data.pricing.total - nomnomPointsUsed)
                  //   //             .ceil()
                  //   //             .toStringAsFixed(2),
                  //   //       ),
                  //   //     ],
                  //   //     onResult: (paymentResult) async {
                  //   //       if (_kForm.currentState!.validate()) {
                  //   //
                  //   //         final List<RiderFirestore> f =
                  //   //             await _firebase.getRidersFromFirestore();
                  //   //         await checkout(
                  //   //           selectedLocation!,
                  //   //           currentUser!,
                  //   //           f,
                  //   //           onlinePaymentGateway: "GooglePay",
                  //   //           onlinePaymentTXId:
                  //   //               paymentResult['transactionIdentifier'],
                  //   //           gatewayFee: 0,
                  //   //         );
                  //   //         ref
                  //   //             .read(currentLocationProvider.notifier)
                  //   //             .update((r) => initLocation);
                  //   //         // final List<RiderOpinion> riders = f;

                  //   //         // await Future.delayed(1000.ms);
                  //   //         ref
                  //   //             .read(cartLoadingProvider.notifier)
                  //   //             .update((r) => false);
                  //   //       }
                  //   //     },
                  //   //     merchantName: '',
                  //   //     total: (data.pricing.total - nomnomPointsUsed)
                  //   //         .ceilToDouble(),
                  //   //   )
                  //   // }
                  // },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
