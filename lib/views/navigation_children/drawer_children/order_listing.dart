import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/menu_options/selected_option.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/orders_providers.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/drawer_children/order_card.dart';

class OrderListingPage extends ConsumerStatefulWidget {
  const OrderListingPage({super.key, this.returnable = true, this.changeNav});
  final bool returnable;
  final ValueChanged<int>? changeNav;
  @override
  ConsumerState<OrderListingPage> createState() => _OrderListingPageState();
}

class _OrderListingPageState extends ConsumerState<OrderListingPage>
    with ColorPalette {
  final CartApi _cartApi = CartApi();
  late Stream<List<DeliveryModel>> orderStream;
  late StreamSubscription<List<DeliveryModel>> orderStreamSubscription;
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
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

  initStream() {
    final cu = ref.watch(currentUserProvider);
    if (cu == null) return;
    orderStream = _firestore.listenToDeliveries(value: cu.id, key: "user_id");
    orderStreamSubscription = orderStream.listen((r) async {
      final List<DeliveryModel> actives = r
          .where(
            (e) =>
                e.status < 5 && e.timestamp.toDate().isSameDay(DateTime.now()),
          )
          .toList();
      final List<DeliveryModel> history = r
          .where(
            (e) =>
                e.status >= 5 ||
                !e.timestamp.toDate().isSameDay(DateTime.now()),
          )
          .toList();
      history.sort((a, b) {
        return b.deliveryDate.compareTo(a.deliveryDate);
      });
      actives.sort((a, b) {
        return b.deliveryDate.compareTo(a.deliveryDate);
      });
      // final List<DeliveryModel> returnableCart =
      //     r.where((e) => e.status > 5 && e.returnableCart).toList();
      // if (returnableCart.isNotEmpty) {
      //   final cartItems = returnableCart
      //       .expand((e) => e.items.map((ee) => ee).toList())
      //       .toList();
      //   final AreaSetting? settings = ref.watch(areaSettingsProvider);
      //   final markUpRate =
      //       settings == null ? .03 : settings.setting.markupRate / 100;
      //   for (CartItem item in cartItems) {
      //     final bool added = await _cartApi.add(
      //       menuItemID: item.menuId,
      //       instruction: item.instruction,
      //       quantity: item.quantity,
      //       // item.options.fol
      //       subtotal: calculateSubtotal(item, markUpRate),
      //       optionSelection: item.options,
      //       orderType: item.orderType.id,
      //       variationId: item.selectedVariant?.id,
      //     );
      //   }
      //   //     for (CartItem item in items) {

      //   // }
      // }
      ref.read(activeOrdersProvider.notifier).update(actives);
      ref.read(pastOrdersProvider.notifier).update(history);
    });
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      initStream();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    orderStreamSubscription.cancel();
    // TODO: implement dispose
    super.dispose();
  }

  final TextStyle titleStyle = const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final activeOrders = ref.watch(activeOrdersProvider);
    final historyOrders = ref.watch(pastOrdersProvider);

    historyOrders.sort((a, b) => b.id.compareTo(a.id));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Active Orders", style: titleStyle),
          if (activeOrders.isEmpty) ...{
            SizedBox(
              height: size.height * .25,
              width: size.width,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset("assets/images/open-box.png", height: 110),
                  const Gap(10),
                  Text(
                    "You have no active orders for today",
                    style: TextStyle(fontWeight: FontWeight.w500, color: grey),
                  ),
                  TextButton(
                    onPressed: () {
                      if (widget.returnable) {
                        Navigator.of(context).pop();
                        Navigator.of(context).pop();
                      } else {
                        if (widget.changeNav != null) {
                          widget.changeNav!(1);
                        }
                      }
                    },
                    child: Text(
                      "Order now",
                      style: TextStyle(color: orangePalette),
                    ),
                  ),
                ],
              ),
            ),
          } else ...{
            const Gap(20),
            ListView.separated(
              padding: const EdgeInsets.all(0),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (_, i) {
                final DeliveryModel order = activeOrders[i];
                return OrderCard(order: order);
              },
              separatorBuilder: (_, i) => const Gap(10),
              itemCount: activeOrders.length,
            ),
          },
          const Gap(20),
          Text("Past Orders ", style: titleStyle),
          if (historyOrders.isEmpty) ...{
            SizedBox(
              height: size.height * .25,
              width: size.width,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset("assets/images/open-box.png", height: 110),
                  const Gap(10),
                  Text(
                    "You have no past orders",
                    style: TextStyle(fontWeight: FontWeight.w500, color: grey),
                  ),
                  TextButton(
                    onPressed: () {
                      if (widget.returnable) {
                        Navigator.of(context).pop();
                        Navigator.of(context).pop();
                      } else {
                        if (widget.changeNav != null) {
                          widget.changeNav!(1);
                        }
                      }
                    },
                    child: Text(
                      "Order now",
                      style: TextStyle(color: orangePalette),
                    ),
                  ),
                ],
              ),
            ),
          } else ...{
            const Gap(20),
            ListView.separated(
              padding: const EdgeInsets.all(0),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (_, i) {
                final DeliveryModel order = historyOrders[i];
                return OrderCard(order: order);
              },
              separatorBuilder: (_, i) => const Gap(10),
              itemCount: historyOrders.length,
            ),
          },
        ],
      ),
    );
  }
}
