import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/dashed_divider.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';

class OrderSummaryDisplay extends StatelessWidget {
  const OrderSummaryDisplay({
    super.key,
    required this.onReorder,
    required this.items,
    this.coinsSpent = 0,
    required this.deliveryFee,
    this.showCoins = false,
    required this.subtotal,
  });
  final Function()? onReorder;
  final bool showCoins;
  final List<CartItem> items;
  final double deliveryFee, subtotal;
  final int coinsSpent;

  double cartItemTotal(CartItem item, double markupRate) {
    final double mainPrice =
        ((item.selectedVariant?.price ?? item.rawPrice) * (1 + markupRate))
            .ceilToDouble();
    double optPrice = item.options.fold(0.0, (price, cat) {
      return price +
          cat.options.fold(0.0, (optSum, opt) {
            return optSum + (opt.suboption?.price ?? opt.price ?? 0);
          });
    });
    optPrice = (optPrice * (1 + markupRate)).ceilToDouble();
    return (mainPrice + optPrice) * item.quantity;
  }

  double withMarkup(double value, double markUpRate) =>
      (value * (1 + markUpRate)).ceilToDouble();

  double calculateTotal(double markUpRate, [bool calcAvailable = true]) {
    double subtotal = 0;
    for (CartItem item in items) {
      if ((calcAvailable && !item.isAvailable) ||
          (!calcAvailable && item.isAvailable)) {
        continue; // Skip unavailable items
      }
      final itemPrice = cartItemTotal(item, markUpRate);

      // final double mainPrice = item.selectedVariant?.price ?? item.rawPrice;
      // double optPrice = item.options.fold(0.0, (price, cat) {
      //   return price +
      //       cat.options.fold(0.0, (optSum, opt) {
      //         return optSum + (opt.suboption?.price ?? opt.price ?? 0);
      //       });
      // });

      subtotal += itemPrice;
    }
    return subtotal;
  }

  titlerX(context, String title, String value) => Row(
    children: [
      Text(title, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
      const Gap(10),
      Expanded(
        child: DashedDivider(
          spaceWidth: 10,
          dashWidth: 4,
          dashHeight: 1.5,
          color: ColorPalette.sgrey.hasOpacity(.3),
        ),
      ),
      const Gap(5),
      ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .4,
        ),
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, c) {
        final AreaSetting? settings = ref.watch(areaSettingsProvider);
        final markUpRate = settings == null
            ? .03
            : settings.setting.markupRate / 100;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titler(
                label: "Order summary",
                icon: ImageIcon(
                  AssetImage("assets/icons/receipt.png"),
                  size: 15,
                  color: ColorPalette.orange,
                ),
              ),
              Row(),
              const Gap(20),
              ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.all(0),
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (_, i) {
                  final CartItem itm = items[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                text: "${itm.quantity}x ${itm.menuName}",
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: !itm.isAvailable
                                      ? ColorPalette.sred
                                      : Colors.black,
                                ),
                                children: [
                                  if (itm.selectedVariant != null) ...{
                                    TextSpan(
                                      text: " (${itm.selectedVariant!.name})",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: ColorPalette.sgrey,
                                      ),
                                    ),
                                  },
                                  if (!itm.isAvailable) ...{
                                    TextSpan(
                                      text: " Not available",
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  },
                                ],
                              ),
                              textAlign: TextAlign.start,
                            ),
                          ),
                          const Gap(10),
                          // Text(
                          //   "${itm.quantity}x ${itm.menuName}",
                          //   style: TextStyle(fontWeight: FontWeight.w500),
                          // ),
                          Text(
                            cartItemTotal(itm, markUpRate).toAmount(),
                            style: TextStyle(
                              fontFamily: "",
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: !itm.isAvailable
                                  ? ColorPalette.sred
                                  : Colors.black,
                            ),
                          ),
                        ],
                      ),
                      if (itm.instruction.isNotEmpty) ...{
                        titlerX(
                          context,
                          "Special Instruction",
                          itm.instruction,
                        ),
                      },
                      titlerX(
                        context,
                        "Base Price",
                        (withMarkup(
                          itm.selectedVariant?.price ?? itm.rawPrice,
                          markUpRate,
                        )).toAmount(),
                      ),
                      titlerX(context, "Quantity", '${itm.quantity}x'),
                      if (itm.options.isNotEmpty) ...{
                        ...itm.options.map(
                          (e) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.name,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              ...e.options.map(
                                (ee) => titlerX(
                                  context,
                                  "• ${ee.name} ${ee.suboption != null ? "(${ee.suboption!.name})" : ""}",
                                  withMarkup(
                                    (ee.suboption?.price ?? (ee.price ?? 0)),
                                    markUpRate,
                                  ).toAmount(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      },
                    ],
                  );
                  // return Row(
                  //   crossAxisAlignment: CrossAxisAlignment.start,
                  //   children: [
                  //     // Expanded(
                  //     //   child: Column(
                  //     //     crossAxisAlignment: CrossAxisAlignment.start,
                  //     //     children: [

                  //     //       if (itm.options.isNotEmpty) ...{
                  //     //         const Gap(5),
                  //     //         // Text(
                  //     //         //   itm.options
                  //     //         //       .where((x) => x.options.isNotEmpty)
                  //     //         //       .map((e) =>
                  //     //         //           "${e.name}: ${e.options.where((x) => x.name.isNotEmpty).map((ee) => ee.suboption == null ? ee.name : ee.suboption?.name).toList().join(', ')}")
                  //     //         //       .toList()
                  //     //         //       .join(', '),
                  //     //         //   style: TextStyle(
                  //     //         //       fontSize: 12,
                  //     //         //       fontWeight: FontWeight.w500,
                  //     //         //       color: Colors.grey),
                  //     //         // )
                  //     //       },
                  //     //       // if (itm.instruction.isNotEmpty) ...{
                  //     //       //   const Gap(10),
                  //     //       //   Text(
                  //     //       //     itm.instruction,
                  //     //       //     style: TextStyle(
                  //     //       //         fontSize: 12, color: ColorPalette.sgrey),
                  //     //       //   )
                  //     //       // },
                  //     //     ],
                  //     //   ),
                  //     // ),
                  //     const Gap(10),
                  //     Text(
                  //       itm.subtotal.toAmount(),
                  //       style: TextStyle(
                  //         fontFamily: "",
                  //         fontWeight: FontWeight.w500,
                  //       ),
                  //     )
                  //   ],
                  // );
                },
                separatorBuilder: (_, i) => DashedDivider(
                  spaceWidth: 10,
                  color: ColorPalette.sgrey,
                  dashHeight: 1,
                ),
                itemCount: items.length,
              ),
              const Gap(10),
              DashedDivider(
                spaceWidth: 10,
                color: ColorPalette.sgrey.withAlpha((255 * .5).toInt()),
                dashHeight: 1,
              ),
              const Gap(15),
              summaryBuilder(
                title: "Subtotal",
                value: calculateTotal(markUpRate).toAmount(),
              ),
              const Gap(10),
              summaryBuilder(
                title: "Delivery Fee",
                value: deliveryFee.toAmount(),
              ),
              const Gap(10),
              summaryBuilder(
                title: "Total",
                value: (calculateTotal(markUpRate) + deliveryFee).toAmount(),
              ),
              // Row(
              //   children: [],
              // ),
              if (onReorder != null) ...{
                const Gap(15),
                MaterialButton(
                  color: ColorPalette.orange,
                  height: 55,
                  elevation: 0,
                  onPressed: onReorder,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: ColorPalette.orange),
                    borderRadius: BorderRadius.circular(6),
                  ),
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
              },
              if (showCoins) ...{
                Consumer(
                  builder: (context, ref, _) {
                    final settings = ref.watch(areaSettingsProvider);
                    if (settings == null) return Container();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Gap(10),
                        Text(
                          "Nom Nom coins",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Gap(5),
                        summaryBuilder(
                          title: "Coins Earned : ",
                          value:
                              (((subtotal + deliveryFee) *
                                      (settings.setting.coinsEarnRate / 100)))
                                  .toAmount(),
                        ),
                        summaryBuilder(
                          title: "Coins Spent : ",
                          value: coinsSpent.toAmount(),
                        ),
                      ],
                    );
                  },
                ),
              },
            ],
          ),
        );
      },
    );
  }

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
  Widget summaryBuilder({required String title, required String value}) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: TextStyle(fontSize: 12, color: ColorPalette.sgrey)),
      Text(
        value,
        style: TextStyle(fontWeight: FontWeight.w500, fontFamily: ""),
      ),
    ],
  );
}
