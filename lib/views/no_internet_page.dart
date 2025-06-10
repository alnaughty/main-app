import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:nomnom/app/mixins/color_palette.dart';

class NoInternetPage extends StatelessWidget {
  const NoInternetPage({super.key});

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            // padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ColorPalette.orange,
              // image: const DecorationImage(
              //   fit: BoxFit.cover,
              //   image: AssetImage(
              //     "assets/images/vector_background.png",
              //   ),
              // ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    "assets/images/vector_background.png",
                    color: Colors.white.withOpacity(.5),
                    fit: BoxFit.cover,
                  ),
                ),
                Column(
                  children: [
                    PreferredSize(
                      preferredSize: Size.fromHeight(56),
                      child: AppBar(
                        automaticallyImplyLeading: false,
                        iconTheme: IconThemeData(
                          color: Colors.white,
                        ),
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        // title: Text("No/Slow internet connection"),
                        titleTextStyle: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                          fontFamily: "Poppins",
                          fontWeight: FontWeight.w600,
                        ),
                        centerTitle: true,
                      ),
                    ),
                    const Gap(10),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Gap(30),
                  Center(
                    child: Column(
                      children: [
                        Image.asset(
                          "assets/images/no-internet.jpg",
                          height: size.height * .25,
                          fit: BoxFit.fitHeight,
                        ).animate().fade(),
                        const Gap(20),
                        Text(
                          "Ooops!",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w600,
                          ),
                        ).animate().fade(duration: 200.ms).scale()
                      ],
                    ),
                  ),
                  const Gap(35),
                  Text.rich(
                    TextSpan(
                      text: "It looks like your ",
                      style: TextStyle(
                        fontSize: 14,
                      ),
                      children: [
                        TextSpan(
                          text: "internet connection is slow or unavailable",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(
                            text:
                                ". Please check your network settings or try reconnecting to a stable connection.")
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  // Text(
                  //   "It looks like your internet connection is slow or unavailable",
                  //   style: TextStyle(
                  //     fontSize: 14,
                  //   ),
                  //   textAlign: TextAlign.center,
                  // ),
                  const Gap(25),
                  Text(
                    "If your internet connection is stable or restored,",
                    style: TextStyle(
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const Gap(15),
                  MaterialButton(
                    color: ColorPalette.orange,
                    elevation: 0,
                    height: 50,
                    onPressed: () {
                      context.pushReplacement("/");
                    },
                    child: Center(
                      child: Text(
                        "Restart the app",
                        style: TextStyle(
                          color: Colors.white,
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
}
