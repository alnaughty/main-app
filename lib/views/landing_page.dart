import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/drawer_children/faqs_and_support.dart';

class LandingPage extends ConsumerStatefulWidget {
  const LandingPage({super.key});

  @override
  ConsumerState<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends ConsumerState<LandingPage> {
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    ref.watch(currentActiveRiders);
    if (Platform.isAndroid) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    final cart = ref.watch(currentUserCartProvider);
    return Scaffold(
      body: SizedBox(
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              // child: NomNomVideoPlayer(),
              child: Image.asset(
                "assets/images/splash_gif.gif",
                fit: BoxFit.cover,
              ),
            ),
            // Positioned.fill(
            //     child: Container(
            //   color: Colors.black.withOpacity(.3),
            // )),
            Positioned(
              top: 80,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Image.asset(
                      "assets/images/logo.png",
                      height: 65,
                    ),
                    const Gap(10),
                    Text(
                      "We Deliver your cravings".capitalizeWords(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Colors.white),
                    )
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                // child: GestureDetector(
                //   onTap: () {
                //     context.go("/no-user-navigation-page");
                //   },
                //   child: Container(
                //     padding:
                //         const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                //     decoration: BoxDecoration(
                //       color: Colors.white,
                //       borderRadius: BorderRadius.circular(6),
                //     ),
                //     child: Text(
                //       "Skip",
                //     ),
                //   ),
                // ),
                child: TextButton(
                  onPressed: () {
                    context.go("/no-user-navigation-page");
                  },
                  style: ButtonStyle(
                    foregroundColor: WidgetStatePropertyAll(
                      ColorPalette.orange,
                    ),
                  ),
                  child: Text("Skip"),
                ),
              ),
            ),
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
                  child: Column(
                    children: [
                      MaterialButton(
                        height: 50,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6)),
                        color: Colors.white,
                        onPressed: () {
                          context.go('/main-login-page');
                          // context.go("/no-user-navigation-page");
                          // Navigator.pushReplacement(
                          //   context,
                          //   MaterialPageRoute(
                          //     builder: (context) => NoUserNavigationPage(),
                          //   ),
                          // );
                        },
                        child: Center(
                          child: Text(
                            "Get Started",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      // const Gap(10),
                      // MaterialButton(
                      //   onPressed: () {},
                      //   color: Colors.transparent,
                      //   elevation: 0,
                      //   height: 50,
                      //   shape: RoundedRectangleBorder(
                      //       borderRadius: BorderRadius.circular(6),
                      //       side: BorderSide(
                      //         color: Colors.white,
                      //       )),
                      //   child: Center(
                      //     child: Text(
                      //       "Sign up",
                      //       style: TextStyle(
                      //           color: Colors.white,
                      //           fontWeight: FontWeight.w500),
                      //     ),
                      //   ),
                      // ),
                      // const Gap(10),
                      TextButton(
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
                          child: Text(
                            "© Nomnom 2024 - Help & Support",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ))
                      // Text("© Nomnom 2024 - Help & Support")
                    ],
                  ),
                ),
              ),
            )
            // Positioned.fill(
            //   child: Column(
            //     children: [
            //       Container()
            //     ],
            //   ),
            // )
          ],
        ),
      ),
    );
  }
}
