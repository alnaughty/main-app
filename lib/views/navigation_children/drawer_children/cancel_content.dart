import 'package:flutter/material.dart';
import 'package:gap/gap.dart';

class CancelContent extends StatefulWidget {
  const CancelContent(
      {super.key,
      required this.choices,
      required this.onChanged,
      required this.orderNum});
  final ValueChanged<Map<String, dynamic>> onChanged;
  final List<Map<String, dynamic>> choices;
  final String orderNum;
  @override
  State<CancelContent> createState() => _CancelContentState();
}

class _CancelContentState extends State<CancelContent> {
  int? selectedID;
  bool showField = false;
  String? reason;
  late final TextEditingController _ctrl;
  @override
  void initState() {
    _ctrl = TextEditingController();
    // TODO: implement initState
    super.initState();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      child: Column(
        children: [
          Text("Are you sure you want to cancel order #${widget.orderNum}?"),
          const Gap(10),
          Text("We would like to ask your reason from the following:"),
          const Gap(5),
          Material(
            color: Colors.transparent,
            elevation: 0,
            child: Column(
              children: [
                DropdownButtonHideUnderline(
                    child: DropdownButtonFormField<int>(
                        value: selectedID,
                        isExpanded: true,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          fontFamily: "Poppins",
                          color: Colors.black,
                        ),
                        hint: Text("Select a reason"),
                        validator: (text) =>
                            text == null ? "This field is required" : null,
                        items: widget.choices
                            .map((e) => DropdownMenuItem<int>(
                                  value: e['id'],
                                  child: Text(
                                    e['reason'],
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val == null) return;
                          if (val == 5) {
                            setState(() {
                              showField = true;
                              selectedID = val;
                            });
                          } else {
                            setState(() {
                              selectedID = val;
                              reason = widget.choices
                                      .where((e) => e['id'] == val)
                                      .firstOrNull?['reason'] ??
                                  "No reason";
                            });
                            widget.onChanged({
                              "id": val,
                              "reason": reason,
                            });
                          }
                        })),
                if (selectedID == 5) ...{
                  const Gap(5),
                  TextFormField(
                    onChanged: (text) {
                      setState(() {
                        reason = text;
                      });
                      widget.onChanged({
                        "id": selectedID,
                        "reason": reason,
                      });
                    },
                    style: TextStyle(
                      fontSize: 12,
                    ),
                    cursorHeight: 12,
                    controller: _ctrl,
                    validator: (text) => text == null || text.isEmpty
                        ? "This field is required"
                        : null,
                    keyboardType: TextInputType.multiline,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: "Please specify",
                    ),
                  )
                },
              ],
            ),
          )
        ],
      ),
    );
  }
}
