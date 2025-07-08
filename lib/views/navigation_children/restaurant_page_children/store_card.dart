import 'package:cached_network_image/cached_network_image.dart';
// import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/merchant/operating_day.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details.dart';

// ignore: must_be_immutable
class StoreCard extends StatelessWidget with ColorPalette {
  StoreCard({super.key, required this.store});
  final MerchantWithCity store;
  static final FirebaseFirestoreSupport _ffs = FirebaseFirestoreSupport();
  DateFormat format = DateFormat("EEE, MMM dd");
  DateTime getDateOfCurrentWeek(int dayOfWeek) {
    if (dayOfWeek < 1 || dayOfWeek > 7) {
      throw ArgumentError(
        'dayOfWeek must be between 1 (Monday) and 7 (Sunday)',
      );
    }

    final now = DateTime.now();
    final currentWeekday = now.weekday; // 1 (Monday) to 7 (Sunday)

    // Calculate the difference to the target day
    final difference = dayOfWeek - currentWeekday;

    // Return the target date
    return now.add(Duration(days: difference));
  }

  bool _computeStoreOpenStatus({
    required String? overrideStatus,
    required Map schedule,
    required DateTime now,
  }) {
    // Handle override first
    if (overrideStatus == "open") return true;
    if (overrideStatus == "closed") return false;

    final String openTimeStr = schedule['open'] ?? "00:00:00";
    final String closeTimeStr = schedule['close'] ?? "00:00:00";
    final String? dateStr = schedule['date'];

    if (dateStr == null) return false; // no valid date

    try {
      final DateTime date = DateTime.parse(dateStr);

      // Parse open and close time based on the given date
      final openParts = openTimeStr
          .split(':')
          .map(int.parse)
          .toList(); // [08,00,00]
      final closeParts = closeTimeStr.split(':').map(int.parse).toList();

      final open = DateTime(
        date.year,
        date.month,
        date.day,
        openParts[0],
        openParts[1],
      );
      final close = DateTime(
        date.year,
        date.month,
        date.day,
        closeParts[0],
        closeParts[1],
      );

      return now.isAfter(open) && now.isBefore(close);
    } catch (e) {
      print("Invalid schedule format: $e");
      return false;
    }
  }

  int getNextOperatingDay(Map<String, dynamic>? rawData) {
    if (rawData != null) {
      final schedule =
          rawData['current_schedule'] as Map<String, dynamic>? ?? {};
      final overrideStatus = rawData['override_status'] as String?;

      final now = DateTime.now();
      final isOpen = _computeStoreOpenStatus(
        overrideStatus: overrideStatus,
        schedule: schedule,
        now: now,
      );
      if (isOpen) {
        return 0;
      }
    }

    final _now = DateTime.now();
    final currentDayOfWeek = _now.weekday; // 1 (Monday) to 7 (Sunday)
    final List<OperatingDay> operatingDays = store.operatingDays;
    // if(now.ov)
    // Filter only enabled operating days
    final activeDays = operatingDays.where((day) => day.enable).toList();

    // Sort by dayOfWeek
    activeDays.sort((a, b) => a.day.compareTo(b.day));

    // Find the next valid operating day
    for (var day in activeDays) {
      if (day.day == currentDayOfWeek) {
        // Include the current day if within operating hours
        if (_now.isBefore(day.endTime.toDateTime())) {
          return 0; // Operating today
        }
      } else if (day.day > currentDayOfWeek) {
        // Future days in the current week
        return day.day - currentDayOfWeek;
      }
    }

    if (activeDays.isNotEmpty) {
      final firstDay = activeDays.first;
      return (7 - currentDayOfWeek) + firstDay.day;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    // final TimeOfDay nowTime = TimeOfDay.now();
    // final DateTime now = DateTime.now();

    return StreamBuilder<Map<String, dynamic>?>(
      stream: _ffs.listenMerchantSchedule(id: store.id),
      builder: (context, asyncSnapshot) {
        final int next = getNextOperatingDay(asyncSnapshot.data);
        print(asyncSnapshot.data);
        final int orderTime = store.determineOrderTime(
          ffStoreSchedule: asyncSnapshot.data,
        );
        print("MERCHANT ORDER TIME: $orderTime");
        return LayoutBuilder(
          builder: (context, c) {
            return Consumer(
              builder: (context, ref, child) {
                final u = ref.watch(currentUserProvider);
                return ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: GestureDetector(
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => StoreDetailsPage(
                            model: store,
                            deliveryDate: next > 1
                                ? DateTime.now().add(
                                    getNextOperatingDay(
                                      asyncSnapshot.data,
                                    ).days,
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
                                                borderRadius:
                                                    BorderRadius.circular(6),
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
                                                      store.name
                                                          .capitalizeWords(),
                                                      maxLines: 2,
                                                      style: TextStyle(
                                                        fontSize: 16,
                                                        height: 1,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                    ),
                                                    // Spacer(),
                                                    Row(
                                                      children: [
                                                        ...List.generate(
                                                          5,
                                                          (i) => Icon(
                                                            i <
                                                                    store
                                                                        .rating
                                                                        .averageRating
                                                                ? Icons.star
                                                                : Icons
                                                                      .star_border,
                                                            color:
                                                                orangePalette,
                                                            size: 18,
                                                          ),
                                                        ),
                                                        const Gap(5),
                                                        Text(
                                                          "(${store.rating.count} reviews)",
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: Colors.black
                                                                .hasOpacity(.5),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const Gap(5),
                                                    Text(
                                                      store
                                                          .displayAddressString,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w400,
                                                        color: Colors.black
                                                            .hasOpacity(.5),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // Container(width: 60,height: 60,)
                                            ],
                                          ),
                                        ),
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
                                color: Colors.black.hasOpacity(.2),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 15,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: grey.hasOpacity(.6),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        orderTime == 2
                                            ? next > 1
                                                  ? format.format(
                                                      DateTime.now().add(
                                                        getNextOperatingDay(
                                                          asyncSnapshot.data,
                                                        ).days,
                                                      ),
                                                    )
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
                                  ],
                                ),
                              ),
                            ),
                          },
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
