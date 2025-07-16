import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';
import 'package:nomnom/views/navigation_children/rate_delivered_order_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/order_status_card.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/order_summary_display.dart';

class OrderCancelledPage extends ConsumerStatefulWidget {
  const OrderCancelledPage({
    super.key,
    required this.model,
    required this.loadingProvider,
    required this.onReorder,
  });
  final DeliveryModel model;
  final StateProvider<bool> loadingProvider;
  final Function()? onReorder;
  @override
  ConsumerState<OrderCancelledPage> createState() => _OrderCancelledPageState();
}

class _OrderCancelledPageState extends ConsumerState<OrderCancelledPage>
    with ColorPalette {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                NeoOrderStatusCard(model: widget.model),
                const Gap(15),
                OrderSummaryDisplay(
                  onReorder:
                      widget.model.status == 5 ||
                          widget.model.status == 8 ||
                          widget.model.status == 6
                      ? widget.onReorder
                      : null,
                  items: widget.model.items,
                  deliveryFee: widget.model.deliveryFee,
                  subtotal: widget.model.total - widget.model.deliveryFee,
                ),
              ],
            ),
          ),
        ),
        const Gap(10),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: MaterialButton(
              elevation: 0,
              disabledColor: ColorPalette.sgrey,
              height: 55,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
              color: ColorPalette.orange,
              onPressed: widget.model.status != 5
                  ? null
                  : () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => Scaffold(
                            appBar: AppBar(
                              title: Text("Add review"),
                              titleTextStyle: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                                fontFamily: "Poppins",
                              ),
                              elevation: 0,
                              backgroundColor: Colors.transparent,
                            ),
                            body: RateDeliveredOrderPage(
                              onReorder: widget.onReorder,
                              model: widget.model,
                              loadingProvider: widget.loadingProvider,
                            ),
                          ),
                        ),
                      );
                    },
              child: Center(
                child: Text(
                  "Add Review",
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

cardTitleBuilder(String s, {required Text child}) {}
