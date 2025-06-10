import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';

class NeoOrderStatusCard extends StatelessWidget {
  const NeoOrderStatusCard({super.key, required this.model});
  final DeliveryModel model;

  cardTitleBuilder(String title, {required Widget child}) => Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: ColorPalette.sgrey,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Gap(10),
          Expanded(
              child: Align(alignment: Alignment.centerRight, child: child)),
        ],
      );
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          cardTitleBuilder(
            "Reference ID :",
            child: Text(
              model.reference,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w500,
                fontSize: 16,
              ),
            ),
          ),
          const Gap(15),
          cardTitleBuilder(
            "Status :",
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                  color: model.statusColor(),
                  borderRadius: BorderRadius.circular(3)),
              child: Text(
                model.statusString(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          if (model.cancelReason != null) ...{
            const Gap(15),
            cardTitleBuilder(
              "Reason :",
              child: Text(
                model.cancelReason!,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ),
          },
          const Gap(15),
          cardTitleBuilder(
            "Order Date :",
            child: Text(
              DateFormat("EEE, dd MMM yyyy hh:mm a")
                  .format(model.timestamp.toDate()),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ),
          if (model.isForFriend) ...{
            const Gap(15),
            cardTitleBuilder(
              "Order for a friend :",
              child: Text(
                model.recipient.name.capitalizeWords(),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ),
          },
          const Gap(15),
          cardTitleBuilder(
            "Delivery Address :",
            child: Text(
              model.destination.address,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.black,
              ),
            ),
          ),
          if (model.rider != null) ...{
            const Gap(15),
            cardTitleBuilder(
              "Assigned Rider :",
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: CachedNetworkImage(
                      imageUrl: model.rider!.photoUrl,
                      height: 40,
                      width: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const Gap(10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        model.rider!.fullname.capitalizeWords(),
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        "nom nom rider",
                        style: TextStyle(
                          color: ColorPalette.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  )
                ],
              ),
            )
          },
        ],
      ),
    );
  }
}
