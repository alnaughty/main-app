import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/menu_details.dart';

// ignore: must_be_immutable
class PopularCard extends StatelessWidget with ColorPalette {
  PopularCard({
    super.key,
    required this.item,
    required this.width,
    required this.placeholderImage,
    required this.preorderDateTime,
  });
  final MenuItem item;
  final double width;
  final DateTime? preorderDateTime;
  final String placeholderImage;
  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, child) {
        final AreaSetting? settings = ref.watch(areaSettingsProvider);
        final markUpRate = settings == null
            ? .03
            : settings.setting.markupRate / 100;
        final double price = item.itemVariation == null
            ? item.price
            : item.itemVariation!.variations.isEmpty
            ? item.price
            : item.itemVariation!.variations.map((e) => e.price).reduce(min);
        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    MenuDetails(preorderDateTime: preorderDateTime, item: item),
              ),
            );
          },
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    height: 160,
                    width: width,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CachedNetworkImage(
                            imageUrl: item.photoUrl,
                            width: width,
                            height: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                        if (!item.isAvailable) ...{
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
                                    style: TextStyle(
                                      fontSize: 12,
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
                // Container(
                // width: width,
                // height: 160,
                //   color: Colors.red,
                // ),
                const Gap(5),
                SizedBox(
                  width: width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name.capitalizeWords(),
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        "${item.itemVariation != null && item.itemVariation!.variations.isNotEmpty ? "starts at " : ""}${(price * (1 + markUpRate)).ceil().toAmount()}",
                        style: TextStyle(
                          fontFamily: "",
                          color: Colors.black,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
