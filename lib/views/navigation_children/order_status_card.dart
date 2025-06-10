import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/orders_providers.dart';
import 'package:nomnom/views/navigation_children/chatroom_page.dart';
import 'package:nomnom/views/navigation_children/order_status_page.dart';
import 'package:nomnom/views/navigation_children/track_order_page.dart';
import 'package:url_launcher/url_launcher.dart';

class OrderStatusCard extends ConsumerStatefulWidget {
  const OrderStatusCard({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _OrderStatusCardState();
}

class _OrderStatusCardState extends ConsumerState<OrderStatusCard>
    with ColorPalette {
  @override
  Widget build(BuildContext context) {
    final realtimeActiveOrders = ref.watch(activeOrdersProvider);
    final area = ref.watch(areaSettingsProvider);
    final Size size = MediaQuery.sizeOf(context);
    if (realtimeActiveOrders.isEmpty) return Container();
    return GestureDetector(
      onTap: () {
        if (realtimeActiveOrders.length > 1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OrderStatusPage(),
            ),
          );
        } else {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => TrackOrderPage(
                id: realtimeActiveOrders.first.id,
              ),
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Image.asset(
              realtimeActiveOrders.last.status == 0
                  ? "assets/images/waiting-for-resto.gif"
                  : realtimeActiveOrders.last.status == 1 ||
                          realtimeActiveOrders.last.status == 11
                      ? "assets/images/Preparing-Order.gif"
                      : realtimeActiveOrders.last.status == 2 ||
                              realtimeActiveOrders.last.status == 11
                          ? "assets/images/Ready-for-pickup.gif"
                          : realtimeActiveOrders.last.status == 4 ||
                                  realtimeActiveOrders.last.status == 11
                              ? "assets/images/Arrived.gif"
                              : "assets/images/On-the-way.gif",
              height: 90,
              width: (size.width - 80) * .3,
              fit: BoxFit.fitWidth,
            ),
            // Container(
            //   color: Colors.red,
            // ),
            const Gap(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    realtimeActiveOrders.first.statusString(),
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  const Gap(5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.access_time,
                        color: orangePalette,
                        size: 20,
                      ),
                      const Gap(10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // customTile(
                            //                                     leading: Icon(
                            //                                       Icons
                            //                                           .access_time,
                            //                                       color:
                            //                                           orangePalette,
                            //                                     ),
                            // title: model!
                            //             .eta <
                            //         2
                            //     ? "Anytime now"
                            //     : "${model!.eta.ceil().toString()} min",
                            //                                     subtitle:
                            //                                         "Estimated delivery",
                            //                                   ),
                            //                                 }
                            //                               } else if (model!
                            //                                           .status ==
                            //                                       1 &&
                            //                                   model!.prepTime !=
                            //                                       null) ...{
                            //                                 customTile(
                            //                                   leading: Icon(
                            //                                     Icons
                            //                                         .access_time,
                            //                                     color:
                            //                                         orangePalette,
                            //                                   ),
                            //                                   title:
                            //                                       "${model!.prepTime!.difference(DateTime.now()).inMinutes} min",
                            //                                   subtitle:
                            //                                       "Preparing your order",
                            //                                 ),
                            //                               } else if (model!
                            //                                       .status ==
                            //                                   2) ...{
                            //                                 customTile(
                            //                                   leading: Icon(
                            //                                     Icons
                            //                                         .access_time,
                            //                                     color:
                            //                                         orangePalette,
                            //                                   ),
                            //                                   title: model!
                            //                                       .statusString(),
                            //                                   subtitle:
                            //                                       "Store is waiting for pick up",
                            //                                 ),
                            //                               } else ...{
                            //                                 customTile(
                            //                                   leading: Icon(
                            //                                     Icons
                            //                                         .access_time,
                            //                                     color:
                            //                                         orangePalette,
                            //                                   ),
                            //                                   title:
                            //                                       "Waiting for store",
                            //                                   subtitle:
                            //                                       "Waiting for store to respond",
                            //                                 ),
                            //                               },
                            if (realtimeActiveOrders.first.status == 0) ...{
                              Text(
                                "${area?.setting.storeAcceptanceWindow ?? 5} min",
                                // "Waiting for store",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    height: 1),
                              ),
                              Text(
                                "Waiting for store to respond",
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 12,
                                ),
                              )
                            } else if (realtimeActiveOrders.first.status ==
                                1) ...{
                              Text(
                                "${realtimeActiveOrders.first.prepTime?.difference(DateTime.now()).inMinutes} min",
                                // "Waiting for store",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    height: 1),
                              ),
                              Text(
                                "Your order is being prepared",
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 12,
                                ),
                              )
                            } else if (realtimeActiveOrders.first.status ==
                                2) ...{
                              Text(
                                "--- min",
                                // "Waiting for store",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    height: 1),
                              ),
                              Text(
                                "Waiting for rider to arrive",
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 12,
                                ),
                              )
                            } else if (realtimeActiveOrders.first.status ==
                                3) ...{
                              Text(
                                realtimeActiveOrders.first.eta < 2
                                    ? "Anytime now"
                                    : "${realtimeActiveOrders.first.eta.ceil().toString()} min",
                                // "Waiting for store",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    height: 1),
                              ),
                              Text(
                                "Estimated delivery",
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 12,
                                ),
                              )
                            } else if (realtimeActiveOrders.first.status ==
                                4) ...{
                              Text(
                                "--",
                                // "Waiting for store",
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w500,
                                    height: 1),
                              ),
                              Text(
                                "Order is at your place",
                                style: TextStyle(
                                  color: grey,
                                  fontSize: 12,
                                ),
                              )
                            },
                            //  title: ,
                            //                                     subtitle:
                            //                                         "Estimated delivery",
                          ],
                        ),
                      )
                    ],
                  ),
                  if (realtimeActiveOrders.first.rider != null) ...{
                    const Gap(5),
                    Row(
                      children: [
                        Expanded(
                          child: MaterialButton(
                            height: 32,
                            elevation: 0,
                            color: orangePalette,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            onPressed: () async {
                              final Uri uri = Uri(
                                  scheme: 'tel',
                                  path: realtimeActiveOrders
                                      .first.rider!.phoneNumber);
                              final bool canLaunch = await canLaunchUrl(uri);
                              if (canLaunch) {
                                await launchUrl(uri);
                              }
                            },
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Icon(
                                //   Icons.phone,
                                //   color: Colors.white,
                                //   size: 14,
                                // ),
                                // const Gap(6),
                                Text(
                                  "Call rider",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                        const Gap(5),
                        Expanded(
                          child: MaterialButton(
                            height: 32,
                            elevation: 0,
                            color: Colors.transparent,
                            onPressed: () {
                              Navigator.push(
                                // ignore: use_build_context_synchronously
                                context,
                                MaterialPageRoute(
                                  builder: (context) => ChatroomPage(
                                    receiverID:
                                        realtimeActiveOrders.first.rider!.id,
                                    reference:
                                        realtimeActiveOrders.first.reference,
                                  ),
                                ),
                              );
                            },
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                              side: BorderSide(color: orangePalette),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // Icon(
                                //   Icons.chat_bubble,
                                //   color: orangePalette,
                                //   size: 12,
                                // ),
                                // const Gap(6),
                                Text(
                                  "Chat rider",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: orangePalette,
                                    fontWeight: FontWeight.w500,
                                  ),
                                )
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  }
                ],
              ),
            )
          ],
        ),
      ),
    );
    // return Column(
    //   children: [
    //     if (realtimeActiveOrders.isNotEmpty) ...{
    //       GestureDetector(

    //         child: SizedBox(
    //           height: 150,
    //           // color: Colors.red,
    //           child: Stack(
    //             children: [
    //               Positioned(
    //                 top: 20,
    //                 bottom: 0,
    //                 left: 0,
    //                 right: 0,
    //                 child: Container(
    //                   padding: const EdgeInsets.all(20),
    //                   width: double.infinity,
    //                   decoration: BoxDecoration(
    //                     border: Border.all(color: orangePalette, width: 2),
    //                     color: orangePalette.withOpacity(.5),
    //                     borderRadius: BorderRadius.circular(10),
    //                   ),
    //                   child: Column(
    //                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
    //                     crossAxisAlignment: CrossAxisAlignment.start,
    //                     children: [
    //                       Column(
    //                         crossAxisAlignment: CrossAxisAlignment.start,
    //                         children: [
    // Text(
    //   realtimeActiveOrders.last.statusString(),
    //   style: TextStyle(
    //       color: Colors.white,
    //       fontWeight: FontWeight.w600,
    //       fontSize: 20,
    //       height: 1),
    // ),
    //                           Text(
    //                             realtimeActiveOrders.length > 1
    //                                 ? "You have ${realtimeActiveOrders.length - 1} more order"
    //                                 : "This is your only order for today",
    //                             style: TextStyle(
    //                               fontSize: 12,
    //                               fontWeight: FontWeight.w500,
    //                               color: Colors.white,
    //                             ),
    //                           )
    //                         ],
    //                       ),
    //                       Text(
    //                         "Prepare ${realtimeActiveOrders.fold(0.0, (subtotal, cartItem) => subtotal + cartItem.total).toAmount()}",
    //                         style: TextStyle(
    //                           fontFamily: "",
    //                           fontWeight: FontWeight.w600,
    //                           color: Colors.white,
    //                         ),
    //                       ),
    //                     ],
    //                   ),
    //                 ),
    //               ),
    //               Positioned(
    //                 top: 0,
    //                 right: -10,
    //                 bottom: 0,
    // child: Image.asset(
    //   realtimeActiveOrders.last.status == 0
    //       ? "assets/images/waiting.gif"
    //       : realtimeActiveOrders.last.status == 1 ||
    //               realtimeActiveOrders.last.status == 11
    //           ? "assets/images/preparing.gif"
    //           : realtimeActiveOrders.last.status == 2 ||
    //                   realtimeActiveOrders.last.status == 11
    //               ? "assets/images/ready.gif"
    //               : realtimeActiveOrders.last.status == 4 ||
    //                       realtimeActiveOrders.last.status == 11
    //                   ? "assets/images/arrive.gif"
    //                   : "assets/images/rider.gif",
    // ),
    //               )
    //             ],
    //           ),
    //         ),
    //       ),
    //       const Gap(15)
    //     },
    //   ],
    // );
  }
}
