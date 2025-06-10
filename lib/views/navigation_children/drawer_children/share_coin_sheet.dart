import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/views/navigation_children/drawer_children/confirm_share_dialog.dart';

class ShareCoinSheet extends ConsumerStatefulWidget {
  const ShareCoinSheet({super.key, required this.onShare});
  final Function(String, int) onShare;
  @override
  ConsumerState<ShareCoinSheet> createState() => _ShareCoinSheetState();
}

class _ShareCoinSheetState extends ConsumerState<ShareCoinSheet> {
  late final TextEditingController _email;
  late final TextEditingController _amount;
  final GlobalKey<FormState> _kForm = GlobalKey();
  @override
  void initState() {
    _email = TextEditingController();
    _amount = TextEditingController();
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    _email.dispose();
    _amount.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  Widget formBuilder(
    TextEditingController controller, {
    bool isNumber = false,
    required String label,
    String? subtitle,
    required String hint,
    required FormFieldValidator validator,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          if (subtitle != null) ...{
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
            ),
          },
        ],
      ),
      const Gap(10),
      TextFormField(
        cursorHeight: 14,
        style: TextStyle(fontSize: 14),
        validator: validator,
        keyboardType: isNumber
            ? TextInputType.number
            : TextInputType.emailAddress,
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(fontSize: 14, color: ColorPalette.sgrey),
        ),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final coinVal = ref.watch(clientPointProvider);
    final settings = ref.watch(areaSettingsProvider);
    final Size size = MediaQuery.of(context).size;

    final double max = settings?.setting.maximumShareableCoins ?? -1;
    final double min = settings?.setting.minimumShareableCoins ?? -1;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      height: 5,
                      width: size.width * .15,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: ColorPalette.sgrey.withAlpha((255 * .5).toInt()),
                      ),
                    ),
                    const Gap(15),
                    Text(
                      "Share Nom Nom Coins",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(15),
              Form(
                key: _kForm,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    formBuilder(
                      _email,
                      label: "Recepient's email address",
                      hint: "@email.com",
                      validator: (text) {
                        if (text == null || text.isEmpty) {
                          return "This field is required";
                        }
                        return null;
                      },
                    ),
                    const Gap(15),
                    formBuilder(
                      _amount,
                      label: "Nom Nom Coins",
                      subtitle: "${coinVal.points.floor()} coins available",
                      hint: "Nom Nom Coins",
                      isNumber: true,
                      validator: (text) {
                        final int? num = int.tryParse(text);
                        if (text == null || text.isEmpty) {
                          return "This field is required";
                        } else if (num == null) {
                          return "Field must be a valid number";
                        } else if (!(num >= min && num <= max)) {
                          return "Amount must be in range of ${min.floor()} & ${max.floor()}";
                        } else if (!(num >= 1 &&
                            num <= coinVal.points.floor())) {
                          return "Amount must not exceed your coin(s)";
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              LayoutBuilder(
                builder: (context, c) => SizedBox(
                  width: c.maxWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Gap(15),
                      Text(
                        "Minimum shareable coin(s) : ${min.floor()}",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Gap(5),
                      Text(
                        "Maximum shareable coin(s) : ${max.floor()}",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Gap(15),
              MaterialButton(
                color: ColorPalette.orange,
                disabledColor: ColorPalette.sgrey,
                onPressed: ((max == -1 && min == -1) || max < min)
                    ? null
                    : () async {
                        if (_kForm.currentState!.validate()) {
                          await showGeneralDialog(
                            context: context,
                            barrierColor: Colors.black.withAlpha(
                              (255 * .5).toInt(),
                            ),
                            barrierDismissible: true,
                            barrierLabel: "",
                            pageBuilder: (context, a1, a2) =>
                                ConfirmShareDialog(
                                  amount: int.parse(_amount.text),
                                  email: _email.text,
                                  onConfirm: () {
                                    widget.onShare(
                                      _email.text,
                                      int.parse(_amount.text),
                                    );
                                  },
                                ),
                            transitionBuilder: (context, a1, a2, child) =>
                                FadeTransition(
                                  opacity: a1,
                                  child: ScaleTransition(
                                    scale: a1,
                                    child: child,
                                  ),
                                ),
                          );
                          //
                        }
                      },
                height: 50,
                elevation: 0,
                child: Center(
                  child: Text(
                    "Share your Nom Nom coins",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
