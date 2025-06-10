import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/merchant/operating_day.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details.dart';

// ignore: must_be_immutable
class StoreCard extends StatelessWidget with ColorPalette {
  StoreCard({super.key, required this.store});
  final MerchantWithCity store;

  DateFormat format = DateFormat("EEE, MMM dd");
  DateTime getDateOfCurrentWeek(int dayOfWeek) {
    if (dayOfWeek < 1 || dayOfWeek > 7) {
      throw ArgumentError(
          'dayOfWeek must be between 1 (Monday) and 7 (Sunday)');
    }

    final now = DateTime.now();
    final currentWeekday = now.weekday; // 1 (Monday) to 7 (Sunday)

    // Calculate the difference to the target day
    final difference = dayOfWeek - currentWeekday;

    // Return the target date
    return now.add(Duration(days: difference));
  }

  int getNextOperatingDay() {
    final now = DateTime.now();
    final currentDayOfWeek = now.weekday; // 1 (Monday) to 7 (Sunday)
    final List<OperatingDay> operatingDays = store.operatingDays;

    // Filter only enabled operating days
    final activeDays = operatingDays.where((day) => day.enable).toList();

    // Sort by dayOfWeek
    activeDays.sort((a, b) => a.day.compareTo(b.day));

    // Find the next valid operating day
    for (var day in activeDays) {
      if (day.day == currentDayOfWeek) {
        // Include the current day if within operating hours
        if (now.isBefore(day.endTime.toDateTime())) {
          return 0; // Operating today
        }
      } else if (day.day > currentDayOfWeek) {
        // Future days in the current week
        return day.day - currentDayOfWeek;
      }
    }

    // If no day in the current week, wrap around to the next week
    if (activeDays.isNotEmpty) {
      final firstDay = activeDays.first;
      return (7 - currentDayOfWeek) + firstDay.day;
    }

    // Return 0 if no operating days are enabled
    return 0;
  }
  // OperatingDay? getNextOperatingDay() {
  //   final now = DateTime.now();
  //   final currentDayOfWeek = now.weekday; // 1 (Monday) to 7 (Sunday)
  //   final List<OperatingDay> operatingDays = store.operatingDays;
  //   // Filter only enabled operating days
  //   final activeDays = operatingDays.where((day) => day.enable).toList();

  //   // Sort by dayOfWeek
  //   activeDays.sort((a, b) => a.day.compareTo(b.day));

  //   // Find the next valid operating day
  //   for (var day in activeDays) {
  //     if (day.day == currentDayOfWeek) {
  //       // Include the current day if within operating hours
  //       if (now.isBefore(day.endTime.toDateTime())) {
  //         return day;
  //       }
  //     } else if (day.day > currentDayOfWeek) {
  //       // Future days in the current week
  //       return day;
  //     }
  //   }

  //   // If no day in the current week, wrap around to the next week
  //   return activeDays.where((day) => day.day < currentDayOfWeek).firstOrNull;
  // }

  @override
  Widget build(BuildContext context) {
    final TimeOfDay nowTime = TimeOfDay.now();
    final DateTime now = DateTime.now();
    final int next = getNextOperatingDay();
    final int orderTime = store.determineOrderTime();

    return LayoutBuilder(builder: (context, c) {
      return Consumer(builder: (context, ref, child) {
        final u = ref.watch(currentUserProvider);
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: GestureDetector(
            onTap: () async {
              // if (u == null) {
              //   Fluttertoast.showToast(
              //       msg: "Please login your Nom Nom account");
              //   context.push("/main-login-page");
              //   return;
              // }
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => StoreDetailsPage(
                    model: store,
                    deliveryDate: next > 1
                        ? DateTime.now().add(
                            getNextOperatingDay().days,
                          )
                        : store.currentSchedule.startTime.toTimeOfDay
                            .toDateTime(),
                  ),
                ),
              );
            },
            child: Container(
              width: c.maxWidth,
              height: 230,
              color: Colors.white,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LayoutBuilder(
                      builder: (context, cc) {
                        return GestureDetector(
                          onTap: () {
                            // if (u == null) {
                            //   Fluttertoast.showToast(
                            //       msg: "Please login your Nom Nom account");
                            //   context.push("/main-login-page");
                            //   return;
                            // }
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (context) =>
                                    StoreDetailsPage(model: store),
                              ),
                            );
                          },
                          child: Container(
                            color: Colors.white,
                            child: Column(
                              children: [
                                SizedBox(
                                  height: cc.maxHeight * .6,
                                  width: double.infinity,
                                  child: Hero(
                                    tag: store.id,
                                    child: CachedNetworkImage(
                                      imageUrl: store.coverPhotoUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: Hero(
                                          tag: store.photoUrl,
                                          child: CachedNetworkImage(
                                            imageUrl: store.photoUrl,
                                            height: 70,
                                            width: 70,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      const Gap(10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              store.name.capitalizeWords(),
                                              maxLines: 2,
                                              style: TextStyle(
                                                fontSize: 16,
                                                height: 1,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            // Spacer(),
                                            Row(children: [
                                              ...List.generate(
                                                5,
                                                (i) => Icon(
                                                  i < store.rating.averageRating
                                                      ? Icons.star
                                                      : Icons.star_border,
                                                  color: orangePalette,
                                                  size: 18,
                                                ),
                                              ),
                                              const Gap(5),
                                              Text(
                                                "(${store.rating.count} reviews)",
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w500,
                                                    color: Colors.black
                                                        .withOpacity(.5)),
                                              )
                                            ]),
                                            const Gap(5),
                                            Text(
                                              store.displayAddressString,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w400,
                                                  color: Colors.black
                                                      .withOpacity(.5)),
                                            )
                                          ],
                                        ),
                                      )
                                      // Container(width: 60,height: 60,)
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (orderTime > 0) ...{
                    Positioned.fill(
                      child: Container(
                        padding: const EdgeInsets.all(30),
                        color: Colors.black.withOpacity(.2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 15, vertical: 10),
                              decoration: BoxDecoration(
                                  color: grey.withOpacity(.6),
                                  borderRadius: BorderRadius.circular(6)),
                              child: Text(
                                orderTime == 2
                                    ? next > 1
                                        ? format.format(DateTime.now()
                                            .add(getNextOperatingDay().days))
                                        : "Order tomorrow"
                                    : "Order later at ${store.currentSchedule.startTime.toTimeOfDay.format(context)}",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            // const Gap(5),
                            // MaterialButton(
                            //   disabledColor: orangePalette,
                            //   onPressed: null,
                            //   elevation: 0,
                            //   color: orangePalette,
                            //   child: Text(
                            //     "Preorder",
                            //     style: TextStyle(
                            //         color: Colors.white,
                            //         fontWeight: FontWeight.w600),
                            //   ),
                            // )
                            // Text(determineOrderTime(
                            //     startTime: store
                            //         .currentSchedule.startTime.toTimeOfDay
                            //         .toDateTime(),
                            //     endTime: store.currentSchedule.endTime.toTimeOfDay
                            //         .toDateTime()))
                            // Text(
                            //     "${store.currentSchedule.startTime.toTimeOfDay.format(context)} -  ${store.currentSchedule.endTime.toTimeOfDay.format(context)}")
                          ],
                        ),
                      ),
                    )
                  },
                ],
              ),
            ),
          ),
          // child: Stack(
          //   children: [
          //     Positioned.fill(
          //       child: GestureDetector(
          //         onTap: () {
          //           Navigator.of(context).push(
          //             MaterialPageRoute(
          //               builder: (context) => StoreDetailsPage(model: store),
          //             ),
          //           );
          //         },
          //         child: Container(
          //           color: Colors.white,
          //           child: Column(
          //             children: [
          //               SizedBox(
          //                 height: 160,
          //                 width: double.infinity,
          //                 child: Hero(
          //                   tag: store.id,
          //                   child: CachedNetworkImage(
          //                     imageUrl: store.featuredPhoto ??
          //                         "https://customer.nomnomdelivery.com/images/no_image_placeholder.jpg",
          //                     fit: BoxFit.cover,
          //                   ),
          //                 ),
          //               ),
          //               Padding(
          //                 padding: const EdgeInsets.all(10),
          //                 child: Row(
          //                   crossAxisAlignment: CrossAxisAlignment.start,
          //                   children: [
          //                     ClipRRect(
          //                       borderRadius: BorderRadius.circular(6),
          //                       child: Hero(
          //                         tag: store.photoUrl,
          //                         child: CachedNetworkImage(
          //                           imageUrl: store.photoUrl,
          //                           height: 60,
          //                           width: 60,
          //                           fit: BoxFit.cover,
          //                         ),
          //                       ),
          //                     ),
          //                     const Gap(10),
          //                     Expanded(
          //                       child: Column(
          //                         crossAxisAlignment: CrossAxisAlignment.start,
          //                         children: [
          //                           Text(
          //                             store.name.capitalizeWords(),
          //                             style: TextStyle(
          //                               fontSize: 16,
          //                               fontWeight: FontWeight.w500,
          //                             ),
          //                           ),
          //                           Row(children: [
          //                             ...List.generate(
          //                               5,
          //                               (i) => Icon(
          //                                 i < store.rating.averageRating
          //                                     ? Icons.star
          //                                     : Icons.star_border,
          //                                 color: orangePalette,
          //                                 size: 18,
          //                               ),
          //                             ),
          //                             const Gap(5),
          //                             Text(
          //                               "(${store.rating.count} reviews)",
          //                               style: TextStyle(
          //                                   fontSize: 12,
          //                                   fontWeight: FontWeight.w500,
          //                                   color: Colors.black.withOpacity(.5)),
          //                             )
          //                           ]),
          //                           const Gap(5),
          //                           Text(
          //                             store.address,
          //                             maxLines: 2,
          //                             overflow: TextOverflow.ellipsis,
          //                             style: TextStyle(
          //                                 fontSize: 12,
          //                                 fontWeight: FontWeight.w400,
          //                                 color: Colors.black.withOpacity(.5)),
          //                           )
          //                         ],
          //                       ),
          //                     )
          //                     // Container(width: 60,height: 60,)
          //                   ],
          //                 ),
          //               )
          //             ],
          //           ),
          //         ),
          //       ),
          //     ),
          //   ],
          // ),
        );
      });
    });
  }
}
