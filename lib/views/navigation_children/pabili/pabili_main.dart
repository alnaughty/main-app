import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';

class PabiliMain extends StatefulWidget {
  const PabiliMain({super.key});

  @override
  State<PabiliMain> createState() => _PabiliMainState();
}

class _PabiliMainState extends State<PabiliMain> with ColorPalette {
  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      body: Column(
        children: [
          Material(
            color: Colors.transparent,
            elevation: 0,
            child: Container(
              width: double.infinity,
              // padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: orangePalette,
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
                          centerTitle: true,
                          title: Text("Pabili"),
                          titleTextStyle: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    "assets/images/rider.png",
                    height: size.height * .1,
                  ),
                  const Gap(15),
                  Text(
                    "Coming soon",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
