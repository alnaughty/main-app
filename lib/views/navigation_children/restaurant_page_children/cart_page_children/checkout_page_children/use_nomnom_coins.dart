import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/quantity_field.dart';
import 'package:nomnom/models/firebase_coin.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/user_providers.dart';

class UseNomnomCoins extends ConsumerStatefulWidget {
  const UseNomnomCoins({
    super.key,
    required this.pointsCallback,
    required this.total,
  });
  final ValueChanged<int> pointsCallback;
  final double total;
  @override
  ConsumerState<UseNomnomCoins> createState() => _UseNomnomCoinsState();
}

class _UseNomnomCoinsState extends ConsumerState<UseNomnomCoins>
    with ColorPalette {
  final TextEditingController _controller = TextEditingController();
  bool isEnabled = false;

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final points = ref.read(clientPointProvider);
      setState(() {
        usedPoint = points.points;
      });
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    _controller.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  double usedPoint = 0;

  @override
  Widget build(BuildContext context) {
    final AreaSetting? areaSettings = ref.watch(areaSettingsProvider);
    final FirebaseCoin points = ref.watch(clientPointProvider);
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          if (isEnabled) ...{
            InkWell(
              onTap: () async {
                await showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  barrierLabel: "",
                  isScrollControlled: true,
                  isDismissible: true,
                  barrierColor: Colors.black38,
                  builder: (context) => QuantityField(
                    label: "Add Coins",
                    initialValue: usedPoint.toInt(),
                    callback: (int v) {
                      setState(() {
                        usedPoint = v.toDouble();
                      });
                      widget.pointsCallback(v);
                    },
                    validator: (text) {
                      final int? val = int.tryParse(text ?? "");
                      if (text == null || text.isEmpty) {
                        return "Field is required";
                      } else if (val == null) {
                        return 'Not a valid amount number';
                      } else if (val > points.points.toInt().floor() ||
                          val > widget.total) {
                        return "Limit exceed";
                      }
                      return null;
                    },
                    limit: points.points.toInt().floor(),
                  ),
                );
              },
              child: Container(
                // height: 50,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: grey, width: .5),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      usedPoint.toInt().toString(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      "Nom Nom Coins",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // TextField(
            //   controller: _controller,
            //   keyboardType: TextInputType.number,
            //   style: TextStyle(
            //     fontSize: 12,
            //   ),
            //   cursorHeight: 13,
            // ),
            const Gap(10),
          },
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Use Nom Nom coins?",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "${usedPoint.floor().toAmount()} will be deducted from your total",
                      style: TextStyle(
                        fontSize: 12,
                        color: grey,
                        fontFamily: "",
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(15),
              GestureDetector(
                onTap: () {
                  setState(() {
                    isEnabled = !isEnabled;
                  });
                  if (isEnabled) {
                    if (points.points > widget.total) {
                      usedPoint =
                          points.points - (points.points - widget.total);
                      widget.pointsCallback(usedPoint.floor());

                      return;
                    } else {
                      usedPoint = points.points;
                      widget.pointsCallback(points.points.floor());
                    }
                  } else {
                    widget.pointsCallback(0);
                  }
                  // setState(() {
                  //   if (nomnomPointsUsed == 0) {
                  //     if (points < 5) {
                  //       Fluttertoast.showToast(msg: "Cannot use points yet");
                  //       return;
                  //     }
                  //     nomnomPointsUsed = points;
                  //   } else {
                  //     nomnomPointsUsed = 0.0;
                  //   }
                  // });
                },
                child: Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: !isEnabled ? textField : orangePalette,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        !isEnabled
                            ? "${points.points.floor()} coin${points.points.floor() > 1 ? "s" : ""}"
                            : "${(points.points.floor() - usedPoint.floor())} coin${(points.points.floor() - usedPoint.floor()) > 1 ? "s" : ""}",
                        style: TextStyle(
                          fontSize: 16,
                          height: 1,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isEnabled) ...{
                        Text(
                          "Remaining",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      },
                    ],
                  ),
                  // child: Text.rich(
                  //   TextSpan(
                  //       text: "${usedPoint.floor()}",
                  // style: TextStyle(
                  //   fontSize: 16,
                  //   color: Colors.white,
                  //   fontWeight: FontWeight.w600,
                  // ),
                  //       children: [
                  //         if (points.floor() != usedPoint.floor()) ...{
                  //           TextSpan(
                  //             text: " /${points.floor()} ",
                  //             style: TextStyle(
                  //               fontSize: 10,
                  //               fontWeight: FontWeight.w700,
                  //             ),
                  //           )
                  //         },
                  //         TextSpan(text: "")
                  //       ]),
                  // ),
                  // child: Text(
                  //   "${usedPoint.floor()}pts",
                  // style: TextStyle(
                  //   fontSize: 16,
                  //   color: Colors.white,
                  //   fontWeight: FontWeight.w600,
                  // ),
                  // ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
