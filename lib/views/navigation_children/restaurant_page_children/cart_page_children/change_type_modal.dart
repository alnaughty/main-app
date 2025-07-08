import 'package:easy_date_timeline/easy_date_timeline.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/cart/delivery_type.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/merchant/operating_day.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';

class ChangeTypeModal extends ConsumerStatefulWidget {
  const ChangeTypeModal({
    super.key,
    required this.onDateChanged,
    required this.onTimeChanged,
    required this.initDate,
    required this.initDeliveryType,
    required this.initTime,
    required this.merchantOperatingDay,
    required this.merchant,
    required this.onTypeChanged,
  });
  final ValueChanged<DateTime> onDateChanged;
  final ValueChanged<TimeOfDay> onTimeChanged;
  final ValueChanged<DeliveryType> onTypeChanged;
  final DateTime initDate;
  final TimeOfDay initTime;
  final DeliveryType initDeliveryType;
  final MerchantWithCity merchant;
  final List<OperatingDay> merchantOperatingDay;
  @override
  ConsumerState<ChangeTypeModal> createState() => _ChangeTypeModalState();
}

class _ChangeTypeModalState extends ConsumerState<ChangeTypeModal>
    with ColorPalette, SingleTickerProviderStateMixin {
  final EasyDatePickerController _datePickerController =
      EasyDatePickerController();
  final DateFormat format = DateFormat('EEE, dd MMM');
  late final TabController controller = TabController(
    length: deliveryType.length,
    vsync: this,
    initialIndex: selectedType.id - 1,
  );
  late DateTime date = widget.initDate;
  late TimeOfDay time = widget.initTime;
  late TimeOfDay tempTime = widget.initTime;
  late DeliveryType selectedType = widget.initDeliveryType;
  final List<DeliveryType> deliveryType = [
    DeliveryType(
      id: 1,
      photoPath: "assets/images/food_delivery.png",
      title: "Food Delivery",
    ),
    DeliveryType(
      id: 2,
      photoPath: "assets/images/food_pick-up.png",
      title: "Food Pick-up",
    ),
  ];
  int showState = 0;
  List<DateTime> getDisabledDates() {
    List<DateTime> disabledDates = [];
    DateTime start = DateTime.now();
    DateTime end = start.add(Duration(days: 30)); // Adjust as needed
    final List<int> disabledDays = widget.merchantOperatingDay
        .where((e) => !e.enable)
        .map((e) => e.day)
        .toList();
    for (
      DateTime date = start;
      date.isBefore(end);
      date = date.add(Duration(days: 1))
    ) {
      if (disabledDays.contains(date.weekday)) {
        disabledDates.add(date);
      }
    }
    return disabledDates;
  }

  int getNextOperatingDay({DateTime? date}) {
    final now = date ?? DateTime.now();
    final currentDayOfWeek = now.weekday; // 1 (Monday) to 7 (Sunday)
    final List<OperatingDay> operatingDays = widget.merchantOperatingDay;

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

  Duration dateDiff() {
    final DateTime n = DateTime.now();
    final TimeOfDay t = TimeOfDay.now();

    return date.difference(n);
    // int dateDiffHrs = date.difference(n).inHours;
    //
    // if (dateDiffHrs > 0) {
    //   return dateDiffHrs * 60;
    // } else {
    //   int timeDiffMin = t.difference(tempTime).inMinutes;
    //
    //   return timeDiffMin;
    // }
    // return 0;
  }

  late final int orderTime = widget.merchant.determineOrderTime(
    ffStoreSchedule: null,
  );
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (orderTime > 0) {
        date = DateTime.now().add(getNextOperatingDay().days);
        setState(() {});
      }
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final bool sameDay = widget.initDate.isAfter(now);
    final bool sameTime = widget.initTime.isSameTime(TimeOfDay.now());

    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8.0),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 80,
                height: 5,
                decoration: BoxDecoration(
                  color: textField.darken(),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
            const Gap(10),
            TabBar(
              labelColor: orangePalette,
              indicatorColor: orangePalette,
              indicatorWeight: 4,
              indicatorSize: TabBarIndicatorSize.tab,
              controller: controller,
              unselectedLabelColor: ColorPalette.sgrey,
              dividerColor: Colors.transparent,
              onTap: (int index) async {
                if (index == 1) {
                  setState(() {
                    controller.index = 0;
                  });
                  await Fluttertoast.showToast(
                    msg: "Coming Soon",
                    toastLength: Toast.LENGTH_LONG,
                  );
                  return;
                }
                setState(() {
                  selectedType = deliveryType[index];
                });
                // widget.onTypeChanged(selectedType);
              },
              tabs: deliveryType.map((e) => Tab(text: e.title)).toList(),
            ),
            const Gap(10),
            AnimatedSwitcher(
              duration: 600.ms,
              child: showState == 0
                  ? Column(
                      children: [
                        titler(
                          title: "Delivery date",
                          icon: Icon(Icons.calendar_today_rounded),
                          val: format.format(date),
                          onPressed: () {
                            setState(() {
                              showState = 1;
                            });
                          },
                        ),
                        const Gap(10),
                        titler(
                          onPressed: () {
                            setState(() {
                              showState = 2;
                            });
                          },
                          title: dateDiff().inMinutes <= 5
                              ? "Order ${tempTime.isSameTime(TimeOfDay.now())
                                    ? "now "
                                    : date.isSameDay(now)
                                    ? "later "
                                    : ""} at"
                              : "Delivery time",
                          // title: tempTime
                          //         .toDateTime(date: date)
                          //         .toTimeOfDay()
                          //         .isAfter(TimeOfDay.now())
                          //     ? "Order ${TimeOfDay.now().toDateTime(date: now).difference(tempTime.toDateTime(date: date).toTimeOfDay()).inDays}"
                          //     : "Delivery time ${tempTime.toDateTime(date: date)}",
                          icon: Icon(Icons.access_time),
                          val: time.format(context),
                        ),
                      ],
                    )
                  : AnimatedContainer(
                      height: showState == 2 ? 260 : 220,
                      duration: 800.ms,
                      child: AnimatedSwitcher(
                        duration: 600.ms,
                        child: showState == 1
                            ? EasyDateTimeLinePicker(
                                controller: _datePickerController,
                                firstDate: widget.initDate,
                                lastDate: DateTime.now().add(30.days),
                                focusedDate: date,
                                currentDate: date,
                                disableStrategy: DisableStrategy.list(
                                  getDisabledDates(),
                                ),
                                onDateChange: (DateTime d) {
                                  //
                                  final selected = widget.merchantOperatingDay
                                      .where((e) => e.day == d.weekday)
                                      .first;

                                  if (selected.day == d.weekday &&
                                      !selected.enable) {
                                    Fluttertoast.showToast(
                                      msg: "Store is closed at this date",
                                    );
                                  } else {
                                    setState(() {
                                      date = d;
                                      showState = 0;
                                    });
                                  }
                                },
                              )
                            : Column(
                                children: [
                                  Expanded(
                                    child: CupertinoDatePicker(
                                      use24hFormat: false,
                                      mode: CupertinoDatePickerMode.time,
                                      onDateTimeChanged: (n) {
                                        final TimeOfDay start = settings!
                                            .setting
                                            .deliveryStartTime
                                            .toTimeOfDay;

                                        final TimeOfDay end = settings
                                            .setting
                                            .deliveryEndTime
                                            .toTimeOfDay;
                                        final currentSchedule = widget
                                            .merchantOperatingDay
                                            .where((e) => e.day == date.weekday)
                                            .first;
                                        if (currentSchedule.enable) {
                                          final TimeOfDay selectedTime = n
                                              .toTimeOfDay();
                                          if (date.isSameDay(DateTime.now())) {
                                            bool isRiderDeliveryAvailable =
                                                selectedTime.isWithinTimeRange(
                                                  startTime: start.toDateTime(
                                                    date: date,
                                                  ),
                                                  endTime: end.toDateTime(
                                                    date: date,
                                                  ),
                                                );
                                            if (isRiderDeliveryAvailable) {
                                              bool
                                              isStoreAvailable = selectedTime
                                                  .isWithinTimeRange(
                                                    startTime: currentSchedule
                                                        .startTime
                                                        .toDateTime(date: date),
                                                    endTime: currentSchedule
                                                        .endTime
                                                        .toDateTime(date: date),
                                                  );
                                              if (isStoreAvailable) {
                                                final datse = n
                                                    .toTimeOfDay()
                                                    .toDateTime(date: date);
                                                bool isNowDate = now.isSameDay(
                                                  datse,
                                                );

                                                if (isNowDate) {
                                                  final bool after = datse
                                                      .isBefore(
                                                        TimeOfDay.now()
                                                            .toDateTime(),
                                                      );

                                                  if (after) {
                                                    Fluttertoast.showToast(
                                                      msg:
                                                          "Time has already lapsed",
                                                    );
                                                    return;
                                                  }
                                                  setState(() {
                                                    tempTime = datse
                                                        .toTimeOfDay();
                                                  });
                                                } else {
                                                  //
                                                  setState(() {
                                                    tempTime = datse
                                                        .toTimeOfDay();
                                                  });
                                                }
                                              } else {
                                                Fluttertoast.showToast(
                                                  msg:
                                                      "Store is closed at this time",
                                                );
                                              }
                                            } else {
                                              Fluttertoast.showToast(
                                                msg: "No delivery at this time",
                                              );
                                            }
                                          } else {
                                            bool isStoreAvailable = selectedTime
                                                .isWithinTimeRange(
                                                  startTime: currentSchedule
                                                      .startTime
                                                      .toDateTime(date: date),
                                                  endTime: currentSchedule
                                                      .endTime
                                                      .toDateTime(date: date),
                                                );
                                            if (isStoreAvailable) {
                                              final datse = n
                                                  .toTimeOfDay()
                                                  .toDateTime(date: date);
                                              bool isNowDate = now.isSameDay(
                                                datse,
                                              );

                                              if (isNowDate) {
                                                final bool after = datse
                                                    .isBefore(
                                                      TimeOfDay.now()
                                                          .toDateTime(),
                                                    );

                                                if (after) {
                                                  Fluttertoast.showToast(
                                                    msg:
                                                        "Time has already lapsed",
                                                  );
                                                  return;
                                                }
                                                setState(() {
                                                  tempTime = datse
                                                      .toTimeOfDay();
                                                });
                                              } else {
                                                //
                                                setState(() {
                                                  tempTime = datse
                                                      .toTimeOfDay();
                                                });
                                              }
                                            } else {
                                              Fluttertoast.showToast(
                                                msg:
                                                    "Store is closed at this time",
                                              );
                                            }
                                          }
                                        } else {
                                          Fluttertoast.showToast(
                                            msg: "Store is closed at this date",
                                          );
                                          return;
                                        }

                                        // setState(() {
                                        //   tempTime = n.toTimeOfDay();
                                        // });
                                        // final TimeOfDay d = n.toTimeOfDay();
                                        // if (d.isWithinTimeRange(
                                        // startTime: settings!.setting
                                        //     .deliveryStartTime.toTimeOfDay
                                        //     .toDateTime(),
                                        //   endTime: settings.setting
                                        //       .deliveryEndTime.toTimeOfDay
                                        //       .toDateTime(),
                                        // )) {

                                        // } else {
                                        //   Fluttertoast.showToast(
                                        //     msg: "Diri puydi",
                                        //     toastLength: Toast.LENGTH_LONG,
                                        //   );
                                        // }
                                      },
                                    ),
                                  ),
                                  const Gap(5),
                                  MaterialButton(
                                    height: 50,
                                    color: orangePalette,
                                    onPressed: () {
                                      time = tempTime;
                                      showState = 0;
                                      if (mounted) setState(() {});
                                    },
                                    child: Center(
                                      child: Text(
                                        "Submit",
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.white,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // TextButton(
                                  //   onPressed: () {
                                  //     setState(() {
                                  // time = tempTime;
                                  // showState = 0;
                                  //     });
                                  //   },
                                  //   child: Text("Submit"),
                                  // )
                                ],
                              ),
                      ),
                    ),
            ),
            const Gap(20),
            if (showState == 0 || showState == 1) ...{
              MaterialButton(
                height: 50,
                color: orangePalette,
                onPressed: () {
                  widget.onDateChanged(date);
                  widget.onTimeChanged(time);
                  widget.onTypeChanged(selectedType);
                  Navigator.of(context).pop();
                },
                child: Center(
                  child: Text(
                    "Update",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            },
            // CupertinoDatePicker(onDateTimeChanged: (date) {}),
            const SafeArea(child: SizedBox()),
          ],
        ),
      ),
    );
  }

  Widget titler({
    required String title,
    required Widget icon,
    required String val,
    Function()? onPressed,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: grey,
        ),
      ),
      MaterialButton(
        onPressed: onPressed,
        elevation: 0,
        splashColor: grey.withOpacity(.1),
        padding: EdgeInsets.zero,
        color: Colors.transparent,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                icon,
                const Gap(10),
                Text(
                  val,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            Icon(Icons.chevron_right_outlined, color: Colors.black),
          ],
        ),
      ),
    ],
  );
}
