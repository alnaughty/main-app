import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/geo_point_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/app/widgets/maps/full_screen_map.dart';
import 'package:nomnom/app/widgets/maps/rider_customer.dart';
import 'package:nomnom/app/widgets/vertical_dash_divider.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/menu_options/selected_option.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/cart/order_model.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/user/rider_firestore.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/api/order_api.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/chatroom_page.dart';
import 'package:nomnom/views/navigation_children/drawer_children/cancel_content.dart';
import 'package:nomnom/views/navigation_children/rate_delivered_order_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/order_cancelled_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/order_summary_display.dart';
import 'package:url_launcher/url_launcher.dart';

class TrackOrderPage extends ConsumerStatefulWidget {
  const TrackOrderPage({super.key, required this.id});
  final int id;
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _TrackOrderPageState();
}

class _TrackOrderPageState extends ConsumerState<TrackOrderPage>
    with ColorPalette {
  final DateFormat format = DateFormat('dd MMM, hh:mm');
  final DateFormat timeStampFormat = DateFormat("EEEE, MMM dd");
  final DateFormat timeFormat = DateFormat("hh:mm aa");
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
  late StreamSubscription<DeliveryModel?> _deliverySubscription;
  late final Stream<DeliveryModel?> deliveryStream;
  StreamSubscription<RiderFirestore?>? _riderPositionSubscription;
  double calculateETA(double distance, double speed) {
    // ETA = Distance / Speed
    // Speed is assumed in km/h, so ETA will be in hours
    return ((distance / speed) * 1000);
  }

  // Stream<RiderFirestore> r
  final OrderApi _api = OrderApi();
  final CartApi _cartApi = CartApi();
  int currentStatus = 0;
  DeliveryModel? model;
  RiderFirestore? assignedRider;
  late final detailsProvider = FutureProvider<OrderModel?>((ref) async {
    final result = await _api.getDetails(widget.id);
    if (result != null) {
      deliveryStream = _firestore.listenToSpecificItem(
        referenceCode: result.reference,
      );
      _deliverySubscription = deliveryStream.listen((d) {
        setState(() {
          model = d;
        });
        if (d == null) return;
        if (_riderPositionSubscription == null && d.rider != null) {
          _riderPositionSubscription = _firestore
              .listenSpecificRider(d.rider!.id)
              .listen((rr) async {
                setState(() {
                  assignedRider = rr;
                });
                final nEta = calculateETA(
                  rr!.coordinates.calculateDistance(
                    model!.destination.coordinates,
                  ),
                  rr.speed < 20 ? 30 : rr.speed,
                );
                await _firestore.updateETA(model!.reference, nEta);
              });
        }
        // if (_riderPositionSubscription == null &&
        //     d.rider != null &&
        //     (d.status > 2 && d.status <= 4)) {
        //   _riderPositionSubscription =
        //       _firestore.listenSpecificRider(d.rider!.id).listen((rr) async {
        //     setState(() {
        //       assignedRider = rr;
        //     });

        //
        //
        //   });
        // }
      });
    } else {}
    return result;
  });
  customTile({required String title, String? subtitle, Widget? leading}) => Row(
    children: [
      if (leading != null) ...{leading, const Gap(10)},
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
            ),
            if (subtitle != null) ...{
              Text(subtitle, style: TextStyle(fontSize: 12, color: grey)),
            },
          ],
        ),
      ),
    ],
  );
  customStep({
    required IconData icon,
    required String title,
    required Widget child,
    required bool isEnabled,
    double height = 66,
    double dividerWidth = 33,
    double sizePercent = 1,
  }) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: isEnabled ? orangePalette : grey,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(6),
              child: Icon(icon, color: Colors.white),
            ),
            const Gap(15),
            Text(
              title,
              style: TextStyle(
                fontSize: 13 * sizePercent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const Gap(10),
        SizedBox(
          height: height,
          width: double.infinity,
          child: Row(
            children: [
              SizedBox(
                width: dividerWidth,
                child: Center(
                  child: VerticalDashDivider(height: height, color: grey),
                ),
              ),
              const Gap(15),
              Expanded(child: child),
            ],
          ),
        ),
      ],
    );
  }

  customStepV2({
    required Widget icon,
    required String title,
    required Widget child,
  }) {
    return Column(
      children: [
        Row(
          children: [
            icon,
            const Gap(15),
            Text(
              title,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const Gap(10),
        Row(
          children: [
            SizedBox(
              width: 32,
              // child: Center(
              //   child: VerticalDashDivider(
              //     height: 66,
              //     color: grey,
              //   ),
              // ),
            ),
            const Gap(15),
            Expanded(child: child),
          ],
        ),
      ],
    );
  }

  final List<Map<String, dynamic>> reasonsChoice = [
    {'id': 1, 'reason': 'Changed my mind'},
    {"id": 2, "reason": 'Ordered wrong item(s)'},
    {'id': 3, "reason": "Wrong delivery address"},
    {"id": 4, "reason": 'Merchant took too long to respond'},
    {"id": 5, "reason": "Others"},
  ];
  Future<void> cancel(orderNum, orderID) async {
    ref.read(loadingProvider.notifier).update((r) => true);
    await showGeneralDialog(
      context: context,
      pageBuilder: (context, a1, a2) {
        int? selectedID;
        String? reason;
        final GlobalKey<FormState> kForm = GlobalKey();
        return AlertDialog.adaptive(
          title: Text("Cancel Order"),
          content: Form(
            key: kForm,
            child: CancelContent(
              orderNum: orderNum,
              onChanged: (Map<String, dynamic> val) {
                setState(() {
                  selectedID = val['id'];
                  reason = val['reason'];
                });
              },
              choices: reasonsChoice,
            ),
          ),
          actions: [
            TextButton(
              style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(
                  ColorPalette.sgrey.darken(),
                ),
              ),
              onPressed: () {
                ref.read(loadingProvider.notifier).update((r) => false);
                Navigator.of(context).pop();
              },
              child: Text("Cancel"),
            ),
            TextButton(
              style: ButtonStyle(
                foregroundColor: WidgetStatePropertyAll(ColorPalette.sred),
              ),
              onPressed: () async {
                if (kForm.currentState!.validate()) {
                  Navigator.of(context).pop();
                  await _api.cancelOrder(orderID, selectedID!);
                  await _firestore.cancel(
                    reasonPhrase: reason ?? "No reason",
                    refcode: orderNum,
                    errorCode: selectedID!,
                  );
                  ref.read(loadingProvider.notifier).update((r) => false);
                }
              },
              child: Text("Proceed"),
            ),
          ],
        );
      },
      transitionDuration: 600.ms,
      transitionBuilder: (context, a1, a2, c) => FadeTransition(
        opacity: a1,
        child: ScaleTransition(scale: a1, child: c),
      ),
    ).whenComplete(() {});
  }

  double calculateTotal(List<CartItem> items, [bool calcAvailable = true]) {
    double subtotal = 0;
    for (CartItem item in items) {
      if ((calcAvailable && !item.isAvailable) ||
          (!calcAvailable && item.isAvailable)) {
        continue; // Skip unavailable items
      }

      final double mainPrice = item.selectedVariant?.price ?? item.rawPrice;
      double optPrice = item.options.fold(0.0, (price, cat) {
        return price +
            cat.options.fold(0.0, (optSum, opt) {
              return optSum + (opt.suboption?.price ?? opt.price ?? 0);
            });
      });

      subtotal += (mainPrice + optPrice) * item.quantity;
    }
    return subtotal;
  }

  // double calculateItemSubtotal(CartItem item) async {
  //   double subtotal = 0;
  //   for()
  // }
  double calculateSubtotal(CartItem item, double markupRate) {
    double subtotal = 0;

    for (SelectedOptionCat cat in item.options) {
      if (cat.options.isNotEmpty) {
        for (SelectedOption opt in cat.options) {
          subtotal +=
              ((opt.suboption?.price ?? opt.price ?? 0) * (1 + markupRate))
                  .ceilToDouble();
        }
      }
    }
    final double markedUpPrice =
        ((item.selectedVariant?.price ?? item.rawPrice) * (1 + markupRate))
            .ceilToDouble();
    return ((subtotal + markedUpPrice) * item.quantity).ceilToDouble();
  }

  Future<void> reorder(List<CartItem> items, double markupRate) async {
    // ref.read(provider)
    ref.read(loadingProvider.notifier).update((r) => true);
    // late double subtotal = data.subtotal;
    //
    for (CartItem item in items) {
      final bool added = await _cartApi.add(
        menuItemID: item.menuId,
        instruction: item.instruction,
        quantity: item.quantity,
        // item.options.fol
        subtotal: calculateSubtotal(item, markupRate),
        optionSelection: item.options,
        orderType: item.orderType.id,
        variationId: item.selectedVariant?.id,
      );
    }
    // // if (added) {
    // //   Navigator.of(context).pop();
    // // }
    ref.read(loadingProvider.notifier).update((r) => false);
    // ref.invalidate(futureCartProvider);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CartPage()),
    );
  }

  @override
  void initState() {
    // WidgetsBinding.instance.addPostFrameCallback((_){
    //   initStream();
    // });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    _deliverySubscription.cancel();
    _riderPositionSubscription?.cancel();
    // TODO: implement dispose
    super.dispose();
  }

  final showTrackerProvider = StateProvider<bool>((ref) => false);
  final loadingProvider = StateProvider<bool>((ref) => false);
  @override
  Widget build(BuildContext context) {
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final bool isLoading = ref.watch(loadingProvider);
    final result = ref.watch(detailsProvider);
    final Size size = MediaQuery.of(context).size;
    final UserModel? currentUser = ref.watch(currentUserProvider);
    final bool isShow = ref.watch(showTrackerProvider);
    final markUpRate = settings == null
        ? .03
        : settings.setting.markupRate / 100;
    try {
      return result.when(
        data: (data) {
          if (data == null || model == null) {
            return Scaffold(
              appBar: AppBar(title: Text("Something went wrong")),
            );
          }
          return PopScope(
            canPop: !isLoading,
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Scaffold(
                      backgroundColor: subScaffoldColor,
                      body: Column(
                        children: [
                          Container(
                            color: orangePalette,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: Image.asset(
                                    "assets/images/vector_background.png",
                                    fit: BoxFit.cover,
                                    color: Colors.white.withOpacity(.5),
                                  ),
                                ),
                                Column(
                                  children: [
                                    PreferredSize(
                                      preferredSize: Size.fromHeight(56),
                                      child: AppBar(
                                        iconTheme: IconThemeData(
                                          color: Colors.white,
                                        ),
                                        backgroundColor: Colors.transparent,
                                        elevation: 0,
                                        centerTitle: true,
                                        title: Text(
                                          model!.status > 4
                                              ? "Order Details"
                                              : "Order Status",
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: model!.status == 5
                                ? RateDeliveredOrderPage(
                                    onReorder: () async {
                                      await reorder(model!.items, markUpRate);
                                    },
                                    isNew: model!.riderDeliveredAt == null
                                        ? false
                                        : model!.riderDeliveredAt!
                                                  .difference(DateTime.now())
                                                  .inMinutes <=
                                              2,
                                    model: model!,
                                    loadingProvider: loadingProvider,
                                  )
                                : model!.status >= 6 && model!.status <= 8
                                ? OrderCancelledPage(
                                    onReorder: () async {
                                      await reorder(model!.items, markUpRate);
                                    },
                                    model: model!,
                                    loadingProvider: loadingProvider,
                                  )
                                : SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        Container(
                                          color: Colors.white,
                                          padding: const EdgeInsets.all(20),
                                          child: Row(
                                            children: [
                                              Image.asset(
                                                "assets/images/rider.png",
                                                width: 80,
                                              ),
                                              const Gap(20),
                                              Expanded(
                                                child: Column(
                                                  children: [
                                                    if (model!.status == 8) ...{
                                                      customTile(
                                                        leading: Icon(
                                                          Icons
                                                              .info_outline_rounded,
                                                          color: red,
                                                        ),
                                                        title:
                                                            "System cancelled",
                                                        subtitle:
                                                            "We are sorry",
                                                      ),
                                                    } else if (model!.status ==
                                                        6) ...{
                                                      customTile(
                                                        leading: Icon(
                                                          Icons
                                                              .info_outline_rounded,
                                                          color: red,
                                                        ),
                                                        title:
                                                            "Customer cancelled",
                                                        subtitle:
                                                            model!
                                                                .cancelReason ??
                                                            "We are sorry",
                                                      ),
                                                    } else if (model!.status <
                                                            8 &&
                                                        model!.status > 2) ...{
                                                      if (model!.rider ==
                                                          null) ...{
                                                        customTile(
                                                          leading: Icon(
                                                            Icons.access_time,
                                                            color:
                                                                orangePalette,
                                                          ),
                                                          title:
                                                              "Waiting for rider",
                                                          subtitle:
                                                              "Rider is unassigned",
                                                        ),
                                                      } else ...{
                                                        customTile(
                                                          leading: Icon(
                                                            Icons.access_time,
                                                            color:
                                                                orangePalette,
                                                          ),
                                                          title: model!.eta < 2
                                                              ? "Anytime now"
                                                              : "${model!.eta.ceil().toString()} min",
                                                          subtitle:
                                                              "Estimated delivery",
                                                        ),
                                                      },
                                                    } else if (model!.status ==
                                                            1 &&
                                                        model!.prepTime !=
                                                            null) ...{
                                                      customTile(
                                                        leading: Icon(
                                                          Icons.access_time,
                                                          color: orangePalette,
                                                        ),
                                                        title:
                                                            "${model!.prepTime!.difference(DateTime.now()).inMinutes} min",
                                                        subtitle:
                                                            "Preparing your order",
                                                      ),
                                                    } else if (model!.status ==
                                                        2) ...{
                                                      customTile(
                                                        leading: Icon(
                                                          Icons.access_time,
                                                          color: orangePalette,
                                                        ),
                                                        title: model!
                                                            .statusString(),
                                                        subtitle:
                                                            "Store is waiting for pick up",
                                                      ),
                                                    } else ...{
                                                      customTile(
                                                        leading: Icon(
                                                          Icons.access_time,
                                                          color: orangePalette,
                                                        ),
                                                        title:
                                                            "Waiting for store",
                                                        subtitle:
                                                            "Waiting for store to respond",
                                                      ),
                                                    },
                                                    // if (model!.status <= 1) ...{
                                                    // customTile(
                                                    //   leading: Icon(
                                                    //     Icons.access_time,
                                                    //     color: orangePalette,
                                                    //   ),
                                                    //   title:
                                                    //       "Waiting for store",
                                                    //   subtitle:
                                                    //       "Waiting for store to respond",
                                                    // ),
                                                    // } else if (model!.status ==
                                                    //         2 &&
                                                    //     model!.prepTime !=
                                                    //         null) ...{

                                                    // } else if (model!.status <
                                                    //     8) ...{
                                                    // if (model!.rider ==
                                                    //     null) ...{
                                                    //   customTile(
                                                    //     leading: Icon(
                                                    //       Icons.access_time,
                                                    //       color:
                                                    //           orangePalette,
                                                    //     ),
                                                    //     title:
                                                    //         "Waiting for rider",
                                                    //     subtitle:
                                                    //         "Rider is unassigned",
                                                    //   ),
                                                    // },
                                                    // customTile(
                                                    //   leading: Icon(
                                                    //     Icons.access_time,
                                                    //     color: orangePalette,
                                                    //   ),
                                                    //   title: model!.eta < 2
                                                    //       ? "Anytime now"
                                                    //       : "${model!.eta.ceil().toString()} min",
                                                    //   subtitle:
                                                    //       "Estimated delivery",
                                                    // ),
                                                    // } else ...{
                                                    // customTile(
                                                    //   leading: Icon(
                                                    //     Icons
                                                    //         .info_outline_rounded,
                                                    //     color: red,
                                                    //   ),
                                                    //   title:
                                                    //       "System cancelled",
                                                    //   subtitle:
                                                    //       "We are sorry",
                                                    // ),
                                                    // },
                                                    const Gap(10),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                          Icons
                                                              .location_on_rounded,
                                                          color: orangePalette,
                                                        ),
                                                        const Gap(10),
                                                        Expanded(
                                                          child: Text(
                                                            model!
                                                                .destination
                                                                .address,
                                                            maxLines: 3,
                                                            style: TextStyle(
                                                              fontSize: 12,
                                                            ),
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
                                        if (assignedRider != null &&
                                            (model!.status > 2 &&
                                                model!.status < 5)) ...{
                                          const Gap(10),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              child: Hero(
                                                tag: model!.reference,
                                                child: RiderCustomerMap(
                                                  size: 200,
                                                  riderID: model!.rider!.id,
                                                  riderImage:
                                                      model!.rider!.photoUrl,
                                                  destination: model!
                                                      .destination
                                                      .coordinates,
                                                  onTap: (latlng) async {
                                                    await Navigator.push(
                                                      context,
                                                      MaterialPageRoute(
                                                        builder: (context) =>
                                                            FullScreenMap(
                                                              riderID: model!
                                                                  .rider!
                                                                  .id,
                                                              riderImage: model!
                                                                  .rider!
                                                                  .photoUrl,
                                                              destination: model!
                                                                  .destination
                                                                  .coordinates,
                                                              heroTag: model!
                                                                  .reference,
                                                              riderName: model!
                                                                  .rider!
                                                                  .fullname,
                                                            ),
                                                      ),
                                                    );
                                                  },
                                                  riderName:
                                                      model!.rider!.fullname,
                                                  disableInteraction: true,
                                                ),
                                                // child: PickupAndDestMap(
                                                //   onTap: (f) {
                                                //     Navigator.push(
                                                //       context,
                                                //       MaterialPageRoute(
                                                //         builder: (context) => FullScreenMap(
                                                //           riderName: model!.rider!.fullname,
                                                //           riderPhotoUrl:
                                                //               "https://back.nomnomdelivery.com${model!.rider!.photoUrl}",
                                                //           dest: model!.destination.coordinates,
                                                //           pickup: assignedRider!.coordinates,
                                                //         ),
                                                //       ),
                                                //     );
                                                //   },
                                                //   riderName: model!.rider!.fullname,
                                                //   riderAvatar:
                                                //       "https://back.nomnomdelivery.com${model!.rider!.photoUrl}",
                                                //   disableInteraction: true,
                                                //   destination: model!.destination.coordinates,
                                                //   size: 200,
                                                //   pickUpLocation: assignedRider!.coordinates,
                                                // ),
                                              ),
                                            ),
                                          ),
                                        },
                                        const Gap(10),
                                        const Gap(15),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                          ),
                                          alignment:
                                              AlignmentDirectional.centerStart,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      "Order #${model!.reference}",
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        height: 1,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    Text(
                                                      "Ordered on ${timeStampFormat.format(model!.timestamp.toDate())} at ${timeFormat.format(model!.timestamp.toDate())}",
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: grey,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Gap(10),
                                              TextButton(
                                                onPressed: () {
                                                  ref
                                                      .read(
                                                        showTrackerProvider
                                                            .notifier,
                                                      )
                                                      .update((r) => !isShow);
                                                },
                                                style: ButtonStyle(
                                                  foregroundColor:
                                                      WidgetStatePropertyAll(
                                                        ColorPalette.orange,
                                                      ),
                                                ),
                                                child: Text(
                                                  isShow
                                                      ? "Hide tracker"
                                                      : "Track your order",
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        AnimatedSize(
                                          duration: 600.ms,
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: !isShow
                                                ? SizedBox.shrink()
                                                : Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      // const Gap(15),
                                                      customStep(
                                                        icon: Icons.access_time,
                                                        title:
                                                            "Waiting for store",
                                                        child: SizedBox(
                                                          width:
                                                              size.width - (88),
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            children: [
                                                              Text(
                                                                model!
                                                                    .merchant
                                                                    .name
                                                                    .capitalizeWords(),
                                                                style: TextStyle(
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              ),
                                                              Row(
                                                                children: [
                                                                  Icon(
                                                                    Icons
                                                                        .access_time,
                                                                    color:
                                                                        orangePalette,
                                                                    size: 15,
                                                                  ),
                                                                  const Gap(10),
                                                                  Text(
                                                                    format.format(
                                                                      model!
                                                                          .deliveryTime
                                                                          .toDateTime(
                                                                            date:
                                                                                model!.deliveryDate,
                                                                          ),
                                                                    ),
                                                                    style: TextStyle(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w500,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        isEnabled:
                                                            model!.status >=
                                                                0 &&
                                                            model!.status <= 5,
                                                      ),
                                                      const Gap(15),
                                                      customStep(
                                                        icon:
                                                            Icons.receipt_long,
                                                        title: "Order received",
                                                        child: SizedBox(
                                                          width:
                                                              size.width - (88),
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            children: [
                                                              Text(
                                                                model!
                                                                    .merchant
                                                                    .name
                                                                    .capitalizeWords(),
                                                                style: TextStyle(
                                                                  fontSize: 16,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                ),
                                                              ),
                                                              if (model!
                                                                      .storeAcceptedAt !=
                                                                  null) ...{
                                                                Row(
                                                                  children: [
                                                                    Icon(
                                                                      Icons
                                                                          .access_time,
                                                                      color:
                                                                          orangePalette,
                                                                      size: 15,
                                                                    ),
                                                                    const Gap(
                                                                      10,
                                                                    ),
                                                                    Text(
                                                                      format.format(
                                                                        model!
                                                                            .storeAcceptedAt!
                                                                            .toDate(),
                                                                      ),
                                                                      style: TextStyle(
                                                                        fontWeight:
                                                                            FontWeight.w500,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              },
                                                            ],
                                                          ),
                                                        ),
                                                        isEnabled:
                                                            model!.storeAcceptedAt !=
                                                                null &&
                                                            model!.status >= 1,
                                                      ),
                                                      const Gap(15),
                                                      //  customStep(
                                                      //   icon: Icons.person,
                                                      //   title: "Assigned rider",
                                                      // child: model!.rider == null
                                                      //     ? model!.status == 8
                                                      //         ? Text(
                                                      //             "No assigned rider for this order.")
                                                      //         : SizedBox(
                                                      //             width: size.width -
                                                      //                 (88),
                                                      //             child: CustomLoader(
                                                      //               color: darkGrey,
                                                      //               label:
                                                      //                   "Waiting for rider to accept",
                                                      //             ),
                                                      //           )
                                                      // : ,
                                                      //   isEnabled: model!.rider != null,
                                                      // ),
                                                      customStep(
                                                        icon: Icons.person,
                                                        title: "Nom Nom Rider",
                                                        child:
                                                            model!.rider == null
                                                            ? model!.status == 8
                                                                  ? Text(
                                                                      "No assigned rider for this order.",
                                                                    )
                                                                  : SizedBox(
                                                                      width:
                                                                          size.width -
                                                                          (88),
                                                                      child: Row(
                                                                        spacing:
                                                                            10,
                                                                        children: [
                                                                          Container(
                                                                            padding: const EdgeInsets.all(
                                                                              8,
                                                                            ),
                                                                            decoration: BoxDecoration(
                                                                              color: grey,
                                                                              shape: BoxShape.circle,
                                                                            ),
                                                                            child: ImageIcon(
                                                                              AssetImage(
                                                                                "assets/icons/rider_icon.png",
                                                                              ),
                                                                              size: 20,
                                                                              color: Colors.white,
                                                                            ),
                                                                          ),
                                                                          Text(
                                                                            "Waiting for rider to be assigned",
                                                                            style: TextStyle(
                                                                              fontWeight: FontWeight.w600,
                                                                              fontSize: 12,
                                                                              color: grey.darken(),
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    )
                                                            : SizedBox(
                                                                width:
                                                                    size.width -
                                                                    (88),
                                                                child: Row(
                                                                  children: [
                                                                    ClipRRect(
                                                                      borderRadius:
                                                                          BorderRadius.circular(
                                                                            3,
                                                                          ),
                                                                      child: CachedNetworkImage(
                                                                        imageUrl: model!
                                                                            .rider!
                                                                            .photoUrl,
                                                                        height:
                                                                            50,
                                                                        width:
                                                                            50,
                                                                        fit: BoxFit
                                                                            .cover,
                                                                      ),
                                                                    ),
                                                                    const Gap(
                                                                      10,
                                                                    ),
                                                                    Expanded(
                                                                      child: Column(
                                                                        mainAxisAlignment:
                                                                            MainAxisAlignment.center,
                                                                        crossAxisAlignment:
                                                                            CrossAxisAlignment.start,
                                                                        children: [
                                                                          Text(
                                                                            model!.rider!.fullname.capitalizeWords(),
                                                                            style: TextStyle(
                                                                              fontWeight: FontWeight.w500,
                                                                            ),
                                                                          ),
                                                                          Text(
                                                                            "Nom nom rider",
                                                                            style: TextStyle(
                                                                              color: orangePalette,
                                                                              fontSize: 12,
                                                                            ),
                                                                          ),
                                                                        ],
                                                                      ),
                                                                    ),
                                                                    Row(
                                                                      children: [
                                                                        if (model!.rider!.phoneNumber !=
                                                                            null) ...{
                                                                          InkWell(
                                                                            onTap: () async {
                                                                              final Uri
                                                                              uri = Uri(
                                                                                scheme: 'tel',
                                                                                path: model!.rider!.phoneNumber?.formatPhoneNumber(),
                                                                              );
                                                                              final bool
                                                                              canLaunch = await canLaunchUrl(
                                                                                uri,
                                                                              );
                                                                              if (canLaunch) {
                                                                                await launchUrl(
                                                                                  uri,
                                                                                );
                                                                              }
                                                                            },
                                                                            child: Column(
                                                                              mainAxisAlignment: MainAxisAlignment.center,
                                                                              children: [
                                                                                Icon(
                                                                                  Icons.phone,
                                                                                  color: orangePalette,
                                                                                ),
                                                                                const Gap(
                                                                                  5,
                                                                                ),
                                                                                Text(
                                                                                  "Call",
                                                                                  style: TextStyle(
                                                                                    fontSize: 10,
                                                                                    fontWeight: FontWeight.w500,
                                                                                  ),
                                                                                ),
                                                                              ],
                                                                            ),
                                                                          ),
                                                                          const Gap(
                                                                            10,
                                                                          ),
                                                                        },
                                                                        InkWell(
                                                                          onTap: () async {
                                                                            // await _firestore.createChatroom(
                                                                            //     refcode: model!.reference);

                                                                            Navigator.push(
                                                                              // ignore: use_build_context_synchronously
                                                                              context,
                                                                              MaterialPageRoute(
                                                                                builder:
                                                                                    (
                                                                                      context,
                                                                                    ) => ChatroomPage(
                                                                                      receiverID: model!.rider!.id,
                                                                                      reference: model!.reference,
                                                                                    ),
                                                                              ),
                                                                            );
                                                                          },
                                                                          child: Column(
                                                                            mainAxisAlignment:
                                                                                MainAxisAlignment.center,
                                                                            children: [
                                                                              Icon(
                                                                                Icons.chat_bubble,
                                                                                color: orangePalette,
                                                                              ),
                                                                              const Gap(
                                                                                5,
                                                                              ),
                                                                              Text(
                                                                                "Chat",
                                                                                style: TextStyle(
                                                                                  fontSize: 10,
                                                                                  fontWeight: FontWeight.w500,
                                                                                ),
                                                                              ),
                                                                            ],
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                        // child: SizedBox(
                                                        //     width: size.width - (88),
                                                        //     child: Column(
                                                        //       crossAxisAlignment:
                                                        //           CrossAxisAlignment
                                                        //               .start,
                                                        //       mainAxisAlignment:
                                                        //           MainAxisAlignment
                                                        //               .center,
                                                        //       children: [
                                                        //         Text(
                                                        //           model!.merchant.name
                                                        //               .capitalizeWords(),
                                                        //           style: TextStyle(
                                                        //             fontSize: 16,
                                                        //             fontWeight:
                                                        //                 FontWeight.w500,
                                                        //           ),
                                                        //         ),
                                                        //         if (model!
                                                        //                 .storeAcceptedAt !=
                                                        //             null) ...{
                                                        //           Row(
                                                        //             children: [
                                                        //               Icon(
                                                        //                 Icons
                                                        //                     .access_time,
                                                        //                 color:
                                                        //                     orangePalette,
                                                        //                 size: 15,
                                                        //               ),
                                                        //               const Gap(10),
                                                        //               Text(
                                                        //                 format.format(
                                                        //                   model!
                                                        //                       .storeAcceptedAt!
                                                        //                       .toDate(),
                                                        //                 ),
                                                        //                 style:
                                                        //                     TextStyle(
                                                        //                   fontWeight:
                                                        //                       FontWeight
                                                        //                           .w500,
                                                        //                 ),
                                                        //               ),
                                                        //             ],
                                                        //           )
                                                        //         },
                                                        //       ],
                                                        //     )),
                                                        isEnabled:
                                                            model!.rider !=
                                                            null,
                                                      ),
                                                      const Gap(15),

                                                      customStepV2(
                                                        icon: Container(
                                                          decoration: BoxDecoration(
                                                            color:
                                                                model!.status >
                                                                        2 &&
                                                                    model!.status <=
                                                                        5
                                                                ? orangePalette
                                                                : grey,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                          padding:
                                                              const EdgeInsets.all(
                                                                10,
                                                              ),
                                                          child: ImageIcon(
                                                            AssetImage(
                                                              "assets/icons/rider_icon.png",
                                                            ),
                                                            color: Colors.white,
                                                            size: 17,
                                                          ),
                                                          // child: Icon(
                                                          //   icon,
                                                          //   color: Colors.white,
                                                          // ),
                                                        ),
                                                        title: "Status",
                                                        child: Column(
                                                          children: [
                                                            customStep(
                                                              icon: Icons.check,
                                                              title:
                                                                  "Picked-up",
                                                              sizePercent: 1.2,
                                                              height: 40,
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Text(
                                                                    "Arrived at shop, and picked-up your order",
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          12,
                                                                    ),
                                                                  ),
                                                                  if (model!
                                                                          .riderPickedUpAt !=
                                                                      null) ...{
                                                                    Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .access_time,
                                                                          color:
                                                                              orangePalette,
                                                                          size:
                                                                              15,
                                                                        ),
                                                                        const Gap(
                                                                          10,
                                                                        ),
                                                                        Text(
                                                                          format.format(
                                                                            model!.riderPickedUpAt!,
                                                                          ),
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  },
                                                                ],
                                                              ),
                                                              // child:
                                                              isEnabled:
                                                                  model!.status >
                                                                      2 &&
                                                                  model!.status <=
                                                                      5,
                                                            ),
                                                            const Gap(10),
                                                            customStep(
                                                              icon: Icons.check,
                                                              title: "Arrived",
                                                              sizePercent: 1.2,
                                                              // height: 60,
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Text(
                                                                    "Arrived at your location, please prepare payment if there is",
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          12,
                                                                    ),
                                                                  ),
                                                                  if (model!
                                                                          .riderArrivedAt !=
                                                                      null) ...{
                                                                    Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .access_time,
                                                                          color:
                                                                              orangePalette,
                                                                          size:
                                                                              15,
                                                                        ),
                                                                        const Gap(
                                                                          10,
                                                                        ),
                                                                        Text(
                                                                          format.format(
                                                                            model!.riderArrivedAt!,
                                                                          ),
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  },
                                                                ],
                                                              ),
                                                              // child: Text(
                                                              //   "Arrived at your location, please prepare payment if there is",
                                                              //   style:
                                                              //       TextStyle(
                                                              //     fontSize:
                                                              //         12,
                                                              //   ),
                                                              // ),
                                                              isEnabled:
                                                                  model!.status >
                                                                      3 &&
                                                                  model!.status <=
                                                                      5,
                                                            ),
                                                            const Gap(10),
                                                            customStep(
                                                              icon: Icons.check,
                                                              title:
                                                                  "Delivered",
                                                              sizePercent: 1.2,
                                                              child: Column(
                                                                crossAxisAlignment:
                                                                    CrossAxisAlignment
                                                                        .start,
                                                                children: [
                                                                  Text(
                                                                    "Order is completed, thank your for trusting us.",
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          12,
                                                                    ),
                                                                  ),
                                                                  if (model!
                                                                          .riderDeliveredAt !=
                                                                      null) ...{
                                                                    Row(
                                                                      children: [
                                                                        Icon(
                                                                          Icons
                                                                              .access_time,
                                                                          color:
                                                                              orangePalette,
                                                                          size:
                                                                              15,
                                                                        ),
                                                                        const Gap(
                                                                          10,
                                                                        ),
                                                                        Text(
                                                                          format.format(
                                                                            model!.riderDeliveredAt!,
                                                                          ),
                                                                          style: TextStyle(
                                                                            fontWeight:
                                                                                FontWeight.w500,
                                                                          ),
                                                                        ),
                                                                      ],
                                                                    ),
                                                                  },
                                                                ],
                                                              ),
                                                              // child: Text(
                                                              //   "Order is completed, thank your for trusting us.",
                                                              //   style:
                                                              //       TextStyle(
                                                              //     fontSize:
                                                              //         12,
                                                              //   ),
                                                              // ),
                                                              isEnabled:
                                                                  model!.status >
                                                                      4 &&
                                                                  model!.status <=
                                                                      5,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: OrderSummaryDisplay(
                                            subtotal:
                                                model!.total -
                                                model!.deliveryFee,
                                            deliveryFee: model!.deliveryFee,
                                            onReorder:
                                                model!.status == 5 ||
                                                    model!.status == 8 ||
                                                    model!.status == 6
                                                ? () async {
                                                    await reorder(
                                                      model!.items,
                                                      markUpRate,
                                                    );
                                                  }
                                                : null,
                                            items: model!.items,
                                          ),
                                        ),
                                        if (model!.status >= 4 ||
                                            model!.status == 8) ...{
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: MaterialButton(
                                              color: orangePalette,
                                              height: 55,
                                              elevation: 0,
                                              onPressed: () async {
                                                await reorder(
                                                  model!.items,
                                                  markUpRate,
                                                );
                                              },
                                              child: Center(
                                                child: Text(
                                                  "Reorder",
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        },
                                        if (model!.status == 0) ...{
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 20,
                                            ),
                                            child: MaterialButton(
                                              color: Colors.transparent,
                                              height: 55,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                side: BorderSide(
                                                  color: ColorPalette.sred,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              onPressed: () async {
                                                await cancel(
                                                  model!.reference,
                                                  model!.id,
                                                );
                                              },
                                              child: Center(
                                                child: Text(
                                                  "Cancel Order",
                                                  style: TextStyle(
                                                    color: ColorPalette.sred,
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        },
                                        SafeArea(top: false, child: SizedBox()),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isLoading) ...{
                    Positioned.fill(
                      child: Material(
                        color: Colors.black.withOpacity(.5),
                        child: Center(child: CustomLoader(label: "")),
                      ),
                    ),
                  },
                ],
              ),
            ),
          );
        },
        error: (error, s) =>
            Scaffold(appBar: AppBar(title: Text("Something went wrong"))),
        loading: () => Scaffold(
          appBar: AppBar(),
          body: Center(
            child: CustomLoader(
              label: "Fetching order details",
              color: darkGrey,
            ),
          ),
        ),
      );
    } catch (e) {
      return Scaffold(appBar: AppBar(title: Text("An error occured")));
    }
  }
}
