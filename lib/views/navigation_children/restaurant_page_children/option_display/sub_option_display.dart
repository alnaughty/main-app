import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/cart/menu_options/selected_sub_option.dart';
import 'package:nomnom/models/merchant/options/option.dart';

class OptionDisplay extends StatefulWidget {
  const OptionDisplay({super.key, required this.model, required this.onSelect});
  final NeoOption model;
  final ValueChanged<SelectedSubOption> onSelect;
  @override
  State<OptionDisplay> createState() => _OptionDisplayState();
}

class _OptionDisplayState extends State<OptionDisplay> with ColorPalette {
  int? selectedID;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text(
            "Choose your ${widget.model.groupName}:",
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          const Gap(10),
          Expanded(
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: widget.model.subOptions
                  .map(
                    (e) => GestureDetector(
                      onTap: e.availability != 1
                          ? null
                          : () {
                              setState(() {
                                selectedID = e.id;
                              });
                              widget.onSelect(
                                SelectedSubOption(
                                  id: e.id,
                                  name: e.name,
                                  price: e.price,
                                ),
                              );
                            },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 15, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: e.availability != 1
                              ? darkGrey.withOpacity(.5)
                              : selectedID == e.id
                                  ? orangePalette
                                  : textField,
                        ),
                        child: Text(
                          e.name.capitalizeWords(),
                          style: TextStyle(
                            color: selectedID == e.id ? Colors.white : darkGrey,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          )
        ],
      ),
    );
  }
}
