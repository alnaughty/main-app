import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';

class ConfirmShareDialog extends StatelessWidget {
  const ConfirmShareDialog(
      {super.key,
      required this.onConfirm,
      required this.email,
      required this.amount});
  final Function() onConfirm;
  final String email;
  final int amount;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: Center(
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
          margin: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              children: [
                Text(
                  "Confirm",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Gap(16),
                Text.rich(
                  TextSpan(
                      text: "Are you sure you want to send ",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                      children: [
                        TextSpan(
                          text: "$amount Nom Nom coin(s)",
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ColorPalette.orange,
                          ),
                        ),
                        TextSpan(
                          text: " to ",
                        ),
                        TextSpan(
                          text: email,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ColorPalette.orange,
                          ),
                        ),
                        TextSpan(
                          text: "?",
                        ),
                        TextSpan(
                          text:
                              "\n\nPlease remember that this action is final and cannot be undone.",
                        ),
                      ]),
                  textAlign: TextAlign.center,
                ),
                const Gap(25),
                Row(
                  children: [
                    Expanded(
                      child: MaterialButton(
                        color: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            color: ColorPalette.orange,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        elevation: 0,
                        height: 50,
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: Center(
                          child: Text(
                            "Cancel",
                            style: TextStyle(
                              color: ColorPalette.orange,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Gap(15),
                    Expanded(
                      child: MaterialButton(
                        elevation: 0,
                        height: 50,
                        color: ColorPalette.orange,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(
                            color: ColorPalette.orange,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          onConfirm();
                        },
                        child: Center(
                          child: Text(
                            "Confirm",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    )
                  ],
                )
                // Text(
                //   "Are you sure you want to send $amount Nom Nom coin(s) to $email? Please remember that this action is final and cannot be undone.",
                // )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
