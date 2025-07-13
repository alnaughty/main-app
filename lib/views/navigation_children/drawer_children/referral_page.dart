import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/settings/settings.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/drawer_children/nomnom_coins_page.dart';
import 'package:url_launcher/url_launcher_string.dart';

class ReferralPage extends ConsumerStatefulWidget {
  const ReferralPage({super.key});

  @override
  ConsumerState<ReferralPage> createState() => _ReferralPageState();
}

class _ReferralPageState extends ConsumerState<ReferralPage> {
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    final UserModel? currentUser = ref.watch(currentUserProvider);
    final coinVal = ref.watch(clientPointProvider);
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    return Scaffold(
      backgroundColor: Color(0xFFF8F8F8),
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
                  title: Text("Referral"),
                  titleTextStyle: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    fontFamily: "Poppins",
                  ),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Gap(20),
                  Image.asset(
                    "assets/images/referal.png",
                    width: size.width * .7,
                  ),
                  const Gap(10),
                  Text(
                    "Refer your friends",
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 22,
                    ),
                  ),
                  const Gap(10),
                  Text(
                    "Share the Nom Nom experience with your friends and family and earn coins!",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                    ),
                  ),
                  if (currentUser != null) ...{
                    const Gap(20),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 55,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: ColorPalette.orange,
                                width: 1,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                currentUser.referralCode,
                                style: TextStyle(
                                  color: ColorPalette.orange,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Gap(10),
                        MaterialButton(
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: currentUser.referralCode),
                            );
                            await Fluttertoast.showToast(
                              msg:
                                  "${currentUser.referralCode} copied to clipboard",
                            );
                          },
                          color: ColorPalette.orange,
                          height: 55,
                          elevation: 0,
                          child: Center(
                            child: Text(
                              "Copy",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    // ignore: equal_elements_in_set
                    const Gap(20),
                    // if(settings != null)...{

                    // },
                    // ,
                    Text(
                      "Refer your friends and have them signup and make an order to earn ${(settings?.setting.referralEarnedCoins ?? 0).toStringAsFixed(2)} Nom Nom coins!",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                      ),
                    ),
                  },
                  const Gap(20),
                  GestureDetector(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => NomnomCoinsPage(),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Valid until ${DateFormat("EEE, dd MMM yyyy").format(coinVal.validity)}",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Gap(10),
                          Divider(color: ColorPalette.sgrey, thickness: .5),
                          const Gap(15),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              titler(
                                title: "${coinVal.points.floor()} coins",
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
                        ],
                      ),
                    ),
                  ),
                  const Gap(20),
                  SafeArea(
                    top: false,
                    child: TextButton(
                      onPressed: () async {
                        await launchUrlString(
                          "https://www.nomnomdelivery.com/terms-conditions",
                        );
                      },
                      child: Text(
                        "Terms & Condition",
                        style: TextStyle(
                          color: ColorPalette.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget titler({required String title, required String subtitle}) => Column(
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
      ),
    ],
  );
}
