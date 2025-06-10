import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/views/navigation_children/drawer_children/faqs_and_support.dart';
import 'package:url_launcher/url_launcher_string.dart';

// ignore: must_be_immutable
class AboutPage extends StatelessWidget with ColorPalette {
  AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        shadowColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: Colors.white,
        title: Text("About"),
        centerTitle: true,
        titleTextStyle: TextStyle(
            fontFamily: "Poppins",
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Gap(40),
                  Center(
                    child: Image.asset(
                      "assets/images/alt-logo.png",
                      height: 120,
                    ),
                  ),
                  const Gap(35),
                  Text(
                    "Nom Nom Delivery Services",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Gap(20),
                  Text.rich(
                    TextSpan(
                      text: "Welcome to",
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      children: [
                        TextSpan(
                          text: " Nom Nom",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                          text: ", your go-to delivery app!",
                        ),
                      ],
                    ),
                  ),
                  Text(
                    """\nCraving something delicious? With Nom Nom, you can explore a wide variety of restaurants, menus, and cuisines right at your fingertips. Enjoy the convenience of easy ordering, real-time tracking, and flexible payment options, all designed to save you time and effort.
                    \nWe’re not just about food! In the future, Nom Nom will also deliver groceries, medicines, documents, and much more—bringing convenience to every part of your day.
\nWhether you're ordering for yourself or someone special, Nom Nom ensures fast, reliable service and rewards you with Nom Nom Coins that can be redeemed for discounts.
\nMake your life easier and more satisfying with Nom Nom – because everything you need is just a tap away!""",
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.justify,
                  ),
                  // const Gap(15),
                  // Text(
                  //   "Download now and start enjoying the Nom Nom experience today!",
                  //   style: TextStyle(
                  //     fontSize: 15,
                  //     fontWeight: FontWeight.w600,
                  //   ),
                  // ),
                ],
              ),
            ),
          ),
          // const Gap(10),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                children: [
                  MaterialButton(
                    color: orangePalette,
                    height: 55,
                    elevation: 0,
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        PageRouteBuilder(pageBuilder: (context, a1, a2) {
                          const begin = Offset(-1.0, 0.0);
                          const end = Offset.zero;
                          final tween = Tween(begin: begin, end: end);
                          final offsetAnimation = a1.drive(tween);
                          return SlideTransition(
                            position: offsetAnimation,
                            child: FAQsAndSupportPage(),
                          );
                        }),
                      );
                    },
                    child: Center(
                      child: Text(
                        "Help & Support",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const Gap(10),
                  TextButton(
                    onPressed: () async {
                      await launchUrlString(
                          "https://www.nomnomdelivery.com/terms-conditions");
                    },
                    child: Text(
                      "Terms & Condition",
                      style: TextStyle(
                        color: orangePalette,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
