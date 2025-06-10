import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/services/api/auth.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:restart_app/restart_app.dart';

class DeleteAccountDialog extends StatefulWidget {
  const DeleteAccountDialog({super.key});
  // final Function() onDelete;

  @override
  State<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<DeleteAccountDialog>
    with ColorPalette {
  final TextEditingController _controller = TextEditingController();
  final GlobalKey<FormState> _kForm = GlobalKey<FormState>();
  final DataCacher _cacher = DataCacher.instance;
  final AuthApi _api = AuthApi();
  bool isLoading = false;
  @override
  void dispose() {
    _controller.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return PopScope(
      canPop: !isLoading,
      child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Scaffold(
          // elevation: 0,
          backgroundColor: Colors.transparent,
          body: Center(
            child: Container(
              width: double.infinity,
              margin: EdgeInsets.symmetric(horizontal: size.width * .07),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(10)),
              child: SingleChildScrollView(
                child: !isLoading
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: double.infinity,
                            child: Column(
                              children: [
                                Text(
                                  "Are you sure?",
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const Gap(10),
                                Text(
                                  "Once you confirm, all of your account data will be permanently deleted.",
                                  style: TextStyle(
                                    fontSize: 12,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const Gap(20),
                          Text.rich(
                            TextSpan(
                              text: "Type ",
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                              children: [
                                TextSpan(
                                  text: "DELETE",
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: orangePalette,
                                  ),
                                ),
                                TextSpan(text: " to confirm")
                              ],
                            ),
                          ),
                          const Gap(10),
                          Form(
                            key: _kForm,
                            child: TextFormField(
                              style: TextStyle(
                                fontSize: 14,
                              ),
                              controller: _controller,
                              validator: (text) => text == null || text.isEmpty
                                  ? "Field is required"
                                  : text.toLowerCase() != "delete"
                                      ? "You must type delete to proceed"
                                      : null,
                            ),
                          ),
                          const Gap(25),
                          Row(
                            children: [
                              Expanded(
                                child: MaterialButton(
                                  elevation: 0,
                                  height: 50,
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                  },
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                      side: BorderSide(color: orangePalette)),
                                  child: Center(
                                    child: Text(
                                      "Cancel",
                                      style: TextStyle(
                                        color: orangePalette,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const Gap(20),
                              Expanded(
                                child: MaterialButton(
                                  elevation: 0,
                                  height: 50,
                                  color: orangePalette,
                                  onPressed: () async {
                                    bool delete =
                                        _kForm.currentState!.validate();
                                    if (delete) {
                                      setState(() {
                                        isLoading = true;
                                      });
                                      final bool isDeleted =
                                          await _api.deleteAccount();
                                      if (isDeleted) {
                                        await _cacher.logout();
                                        setState(() {
                                          isLoading = false;
                                        });
                                        await Restart.restartApp();
                                      }

                                      // call account deletion api
                                    }
                                  },
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6)),
                                  child: Center(
                                    child: Text(
                                      "Delete",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        ],
                      )
                    : Column(
                        children: [
                          Text(
                            "Deleting account",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          // const Gap(10),
                          Text(
                            "We are sorry to see you go.",
                            style: TextStyle(
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const Gap(10),
                          Image.asset(
                            "assets/images/rider.png",
                            height: 100,
                          ),
                          const Gap(10),
                          Text(
                            "Please wait while we process your request",
                            style: TextStyle(
                              fontSize: 12,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const Gap(15),
                          Text(
                            "Do not close this screen to proceed the process, exiting this screen might result to failure.",
                            style: TextStyle(
                              fontSize: 12,
                              color: red,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
