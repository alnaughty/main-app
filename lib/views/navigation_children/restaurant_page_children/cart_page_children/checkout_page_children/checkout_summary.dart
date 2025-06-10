import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/dashed_divider.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/checkout_data.dart';
import 'package:nomnom/views/navigation_children/track_order_page.dart';

// ignore: must_be_immutable
class CheckoutSummary extends StatelessWidget with ColorPalette {
  CheckoutSummary(
      {super.key,
      required this.data,
      required this.orderId,
      required this.items,
      required this.orderRef});
  final List<CartItem> items;
  final CheckoutData data;
  final int orderId;
  final String orderRef;
  Widget titler({required String label, required Widget icon}) => Row(
        children: [
          icon,
          const Gap(10),
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          )
        ],
      );
  Widget summaryBuilder({required String title, required String value}) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: grey,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              fontFamily: "",
            ),
          )
        ],
      );
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return SingleChildScrollView(
      child: Material(
        elevation: 0,
        color: Colors.transparent,
        child: Container(
          margin: EdgeInsets.symmetric(
              horizontal: size.width * .1, vertical: size.height * .05),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          padding: EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Column(
                    spacing: 20,
                    children: [
                      Text(
                        "Order Successful!",
                        style: TextStyle(
                          color: orangePalette,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Image.asset(
                        "assets/images/rider.png",
                        height: 150,
                      ),
                      Text(
                        "Waiting for store".capitalizeWords(),
                        style: TextStyle(
                          color: orangePalette,
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    ],
                  ),
                ),
                const Gap(20),
                Center(
                  child: Text(
                    "Order $orderRef",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${itm.quantity}x ${itm.menuName}",
                                      style: TextStyle(
                                          fontWeight: FontWeight.w500),
                                    ),
                                    if (itm.options.isNotEmpty) ...{
                                      const Gap(5),
                                      Text(
                                        itm.options
                                            .where((x) => x.options.isNotEmpty)
                                            .map((e) =>
                                                "${e.name}: ${e.options.where((x) => x.name.isNotEmpty).map((ee) => ee.suboption == null ? ee.name : ee.suboption?.name).toList().join(', ')}")
                                            .toList()
                                            .join(', '),
                                        style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.grey),
                                      )
                                    },
                                    if (itm.instruction.isNotEmpty) ...{
                                      const Gap(10),
                                      Text(
                                        itm.instruction,
                                        style: TextStyle(
                                            fontSize: 12, color: grey),
                                      )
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
                              )
                            ],
                          );
                        },
                        separatorBuilder: (_, i) => DashedDivider(
                          color: textField,
                          dashHeight: 1.5,
                        ),
                        itemCount: data.cart.items.length,
                      ),
                      const Gap(10),
                      Divider(
                        color: textField,
                      ),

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
                              value:
                                  data.pricing.deliveryFee.ceil().toAmount()),
                          if (data.pricing.promoDeduction > 0) ...{
                            const Gap(10),
                            summaryBuilder(
                                title: "Discount",
                                value:
                                    "- ${data.pricing.promoDeduction.toAmount()}"),
                          },
                          if (data.pricing.promoDeduction > 0) ...{
                            const Gap(10),
                            summaryBuilder(
                                title: "Nom Nom Coins",
                                value: "- ${data.pricing.promoDeduction}"),
                          }
                        ],
                      )
                      // ...data.cart.items.map(
                      //   (itm) => Row(
                      //     children: [Text("${itm.quantity}x ${itm.menuName}")],
                      //   ),
                      // )
                    ],
                  ),
                ),
                const Gap(20),
                MaterialButton(
                  height: 50,
                  color: orangePalette,
                  onPressed: () async {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => TrackOrderPage(id: orderId),
                      ),
                    );
                  },
                  elevation: 0,
                  child: Center(
                    child: Text(
                      "Track my order",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const Gap(5),
                MaterialButton(
                  height: 50,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: BorderSide(
                      color: orangePalette,
                    ),
                  ),
                  color: Colors.transparent,
                  onPressed: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).pop();
                  },
                  elevation: 0,
                  child: Center(
                    child: Text(
                      "Continue ordering",
                      style: TextStyle(
                        color: orangePalette,
                        fontSize: 12,
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
