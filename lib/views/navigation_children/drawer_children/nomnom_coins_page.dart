import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/coin_api.dart';
import 'package:nomnom/services/app_service/notification.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/drawer_children/share_coin_sheet.dart';

class NomnomCoinsPage extends ConsumerStatefulWidget {
  const NomnomCoinsPage({super.key});

  @override
  ConsumerState<NomnomCoinsPage> createState() => _NomnomCoinsPageState();
}

class _NomnomCoinsPageState extends ConsumerState<NomnomCoinsPage> {
  final loadingProvider = StateProvider<bool>((ref) => false);
  final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
  final CoinApi _api = CoinApi();
  final NotificationConfig _notif = NotificationConfig();
  Future<List<String>> getReceiverTokens(id) async {
    return await _firestore.getTokens(id);
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading = ref.watch(loadingProvider);
    final Size size = MediaQuery.of(context).size;
    final user = ref.watch(currentUserProvider);
    final coinVal = ref.watch(clientPointProvider);
    final settings = ref.watch(areaSettingsProvider);
    return PopScope(
      canPop: !isLoading,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: Scaffold(
                body: Column(
                  children: [
                    Stack(
                      children: [
                        Positioned.fill(
                          child: Container(
                            color: ColorPalette.orange,
                            child: Image.asset(
                              "assets/images/vector_background.png",
                              fit: BoxFit.fitWidth,
                              color: Colors.white.withOpacity(.5),
                            ),
                          ),
                        ),
                        PreferredSize(
                          preferredSize: Size.fromHeight(55),
                          child: AppBar(
                            iconTheme: IconThemeData(color: Colors.white),
                            backgroundColor: Colors.transparent,
                            elevation: 0,
                            title: Text("Nom Nom coins"),
                            titleTextStyle: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                fontFamily: "Poppins"),
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                        child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Gap(10),
                          Center(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Image.asset(
                                  "assets/images/motor.png",
                                  width: size.width * .4,
                                ),
                                const Gap(10),
                                Text(
                                  "Nom Nom Coins",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 22,
                                    color: ColorPalette.orange,
                                  ),
                                )
                              ],
                            ),
                          ),
                          const Gap(40),
                          Row(
                            children: [
                              Text(
                                "Valid until ${DateFormat("EEE, dd MMM yyyy").format(coinVal.validity)}",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              // const Gap(10),
                              // Tooltip(
                              //   message:
                              //       "Your Nom Nom coins is only valid only until this date",
                              //   // richMessage: TextSpan(text: "TEST TEXT"),
                              //   child: Icon(
                              //     Icons.info,
                              //     color: ColorPalette.orange,
                              //   ),
                              // )
                            ],
                          ),
                          const Gap(10),
                          Divider(
                            color: ColorPalette.sgrey,
                            thickness: .5,
                          ),
                          const Gap(15),
                          titler(
                            title: "${coinVal.points.floor()} Nom Nom coins",
                            subtitle: "Accumulated",
                          ),
                          const Gap(15),
                          titler(
                            title: "${coinVal.orders.floor()} ",
                            subtitle: "Orders made",
                          ),
                          const Gap(15),
                          titler(
                            title: "${coinVal.referrals.floor()} ",
                            subtitle: "Referrals",
                          ),
                        ],
                      ),
                    )),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "You earn Nom Nom coins for every delivered order. The coins you earn will vary per order.",
                              textAlign: TextAlign.start,
                            ),
                            if (settings != null) ...{
                              const Gap(15),
                              Text(
                                "The earn rate is ${settings.setting.coinsEarnRate}% of the total order amount.",
                                textAlign: TextAlign.start,
                              ),
                            },
                            const Gap(20),
                            MaterialButton(
                              color: ColorPalette.orange,
                              onPressed: () async {
                                await showModalBottomSheet(
                                  context: context,
                                  isDismissible: true,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  barrierLabel: "",
                                  barrierColor: Colors.black38,
                                  builder: (context) => ShareCoinSheet(
                                    onShare: (email, amount) async {
                                      Navigator.of(context).pop();
                                      ref
                                          .read(loadingProvider.notifier)
                                          .update((r) => true);
                                      final int id = await _api.shareCoins(
                                        email: email,
                                        amount: amount,
                                      );

                                      if (id >= 0) {
                                        Fluttertoast.showToast(
                                          msg:
                                              "${amount.floor()} coin(s) shared!",
                                          toastLength: Toast.LENGTH_LONG,
                                        );
                                        final List<String> fcmTokens =
                                            await getReceiverTokens(id);
                                        if (fcmTokens.isNotEmpty) {
                                          await _notif.sendPushMessage(
                                            registrationTokens: fcmTokens,
                                            title: "Nom Nom Coins",
                                            body:
                                                "You received ${amount.floor()} coin(s) from ${user?.fullname.capitalizeWords() ?? "Nom Nom User"}",
                                          );
                                        }
                                      } else {
                                        Fluttertoast.showToast(
                                          msg:
                                              "Couldnt find user with an email $email",
                                          toastLength: Toast.LENGTH_LONG,
                                        );
                                      }
                                      ref
                                          .read(loadingProvider.notifier)
                                          .update((r) => false);
                                    },
                                  ),
                                );
                              },
                              elevation: 0,
                              height: 55,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(6)),
                              child: Center(
                                child: Text(
                                  "Share your Nom Nom coins",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isLoading) ...{
            Positioned.fill(
              child: Material(
                color: Colors.black.withAlpha((255 * .5).toInt()),
                elevation: 0,
                child: CustomLoader(),
              ),
            )
          }
        ],
      ),
    );
  }

  Widget titler({
    required String title,
    required String subtitle,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.black,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: ColorPalette.sgrey,
              fontWeight: FontWeight.w500,
            ),
          )
        ],
      );
}
