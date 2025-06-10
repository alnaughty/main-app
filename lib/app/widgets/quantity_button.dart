import 'package:flutter/material.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/debouncer.dart';
import 'package:nomnom/app/widgets/quantity_field.dart';

// ignore: must_be_immutable
class QuantityButton extends StatefulWidget {
  const QuantityButton(
      {super.key,
      this.onDelete,
      required this.callback,
      required this.value,
      this.limit,
      this.withBox = false,
      this.fontSize = 26});
  final int value;
  final int? limit;
  final double fontSize;
  final Function()? onDelete;
  final bool withBox;
  final ValueChanged<int> callback;
  @override
  State<QuantityButton> createState() => _QuantityButtonState();
}

class _QuantityButtonState extends State<QuantityButton> with ColorPalette {
  final Debouncer _debouncer = Debouncer(delay: Duration(milliseconds: 300));
  late int value = widget.value;

  add() {
    if (widget.limit == null) {
      setState(() {
        value += 1;
      });
    } else {
      if (value < widget.limit!) {
        value += 1;
      }
    }
    setState(() {});
    _debouncer.updateValue(value);
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _debouncer.onValueChanged = (value) {
        widget.callback(value);
        print(
            "Quantity updated to: $value"); // Replace with API call or other logic
      };
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Container(
      decoration: BoxDecoration(
          border: Border.all(
            color: Colors.black.withOpacity(.5),
          ),
          borderRadius: BorderRadius.circular(5)),
      child: Row(
        children: [
          InkWell(
            onTap: value == 1
                ? widget.onDelete
                : () {
                    setState(() {
                      if (value > 1) {
                        value -= 1;
                      }
                    });
                    _debouncer.updateValue(value);
                  },
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(
                  widget.onDelete != null && value == 1
                      ? Icons.delete_outline_outlined
                      : Icons.remove,
                  size: widget.fontSize == 26 ? null : widget.fontSize),
            ),
          ),
          // IconButton(
          // onPressed: value == 1
          //     ? null
          //     : () {
          //         setState(() {
          //           if (value > 1) {
          //             value -= 1;
          //           }
          //         });
          //         _debouncer.updateValue(value);
          //       },
          // icon: Icon(Icons.remove,
          //     size: widget.fontSize == 26 ? null : widget.fontSize),
          // ),
          InkWell(
            onTap: () async {
              // final TextEditingController
              await showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                barrierLabel: "",
                isScrollControlled: true,
                isDismissible: true,
                barrierColor: Colors.black38,
                builder: (context) => QuantityField(
                  initialValue: value,
                  callback: (int v) {
                    setState(() {
                      value = v;
                    });
                    widget.callback(v);
                  },
                  limit: widget.limit,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                value.toString(),
                style: TextStyle(
                    fontSize: widget.fontSize, fontWeight: FontWeight.w500),
              ),
            ),
          ),
          InkWell(
            onTap: widget.limit == null
                ? add
                : value < widget.limit!
                    ? add
                    : null,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(Icons.add,
                  size: widget.fontSize == 26 ? null : widget.fontSize),
            ),
          ),
          // IconButton(
          // onPressed: widget.limit == null
          //     ? add
          //     : value < widget.limit!
          //         ? add
          //         : null,
          // icon: Icon(Icons.add,
          //     size: widget.fontSize == 26 ? null : widget.fontSize),
          // ),
        ],
      ),
    );
  }
}
