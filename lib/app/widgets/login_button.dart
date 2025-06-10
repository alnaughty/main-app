import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:nomnom/app/mixins/color_palette.dart';

class LoginButton extends StatelessWidget {
  const LoginButton({super.key, this.paddingPercentage = .1});
  final double paddingPercentage;
  @override
  Widget build(BuildContext context) {
    final Size sz = MediaQuery.of(context).size;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: sz.width * paddingPercentage),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            "Please Login",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            "To access full feature, please login to your Nom Nom account.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black38,
            ),
          ),
          const Gap(25),
          MaterialButton(
            elevation: 0,
            height: 50,
            color: ColorPalette.orange,
            onPressed: () {
              context.pushReplacement('/main-login-page');
            },
            child: Center(
              child: Text(
                "Go to Login Page",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
