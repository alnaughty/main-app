import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/menu_details.dart';

class MenuCard extends StatefulWidget {
  const MenuCard({
    super.key,
    required this.item,
    required this.preorderDateTime,
    required this.markupRate,
  });
  final MenuItem item;
  final DateTime? preorderDateTime;
  final double markupRate;
  @override
  State<MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<MenuCard> with ColorPalette {
  // late final double price = widget.item.var
  double getPrice() {
    if (widget.item.itemVariation == null) {
      return widget.item.price;
    } else {
      final List<double> prices = widget.item.itemVariation!.variations
          .map((e) => e.price)
          .toList();

      if (prices.isEmpty) {
        return widget.item.price;
      }
      final minimum = prices.reduce(math.min);

      // for()
      // double min = widget.item.itemVariation!.variations
      //     .map((e) => e.price)
      //     .toList()
      //     .reduce((a, b) => a < b ? a : b);
      return minimum;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => MenuDetails(
              preorderDateTime: widget.preorderDateTime,
              item: widget.item,
            ),
          ),
        );
      },
      child: Container(
        color: scaffoldColor,
        height: 110,
        width: double.infinity,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 110,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.name.capitalizeWords(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.black.withOpacity(1),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text.rich(
                      TextSpan(
                        text: (getPrice() * (1 + (widget.markupRate)))
                            .ceil()
                            .toAmount(),
                        style: TextStyle(
                          fontFamily: "",
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                        children: [
                          if (widget.item.orderType > 1) ...{
                            TextSpan(
                              text:
                                  " ${widget.item.orderType == 2 ? "Pre-order Only" : ""}",
                              style: TextStyle(
                                color: orangePalette,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          },
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (widget.item.photoUrl.isNotEmpty &&
                !widget.item.photoUrl.contains("placeholder")) ...{
              const Gap(10),
              Hero(
                tag: widget.item.photoUrl,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 110,
                    height: 110,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CachedNetworkImage(
                            imageUrl: widget.item.photoUrl,
                            fit: BoxFit.cover,
                          ),
                        ),
                        if (!widget.item.isAvailable) ...{
                          Positioned.fill(
                            child: Container(
                              color: Colors.black.withOpacity(.1),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: grey.darken().withOpacity(.7),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    "Not Available",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        },
                      ],
                    ),
                  ),
                ),
              ),
            },
          ],
        ),
      ),
    );
  }
}
