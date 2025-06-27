import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/cart/menu_options/selected_option.dart';
import 'package:nomnom/models/cart/menu_options/selected_sub_option.dart';
import 'package:nomnom/models/merchant/options/option.dart';
import 'package:nomnom/models/merchant/options/option_category.dart';
import 'package:nomnom/models/merchant/options/sub_option.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/option_display/sub_option_selection.dart';

// class OptionCategorySelector extends FormField<List<NeoOption>> {
//   // ignore: use_super_parameters
//   OptionCategorySelector({
//     required List<NeoOption> options,
//     required int requiredCount,
//     Key? key,
//     FormFieldSetter<List<NeoOption>>? onSaved,
//     FormFieldValidator<List<NeoOption>>? validator,
//   }) : super(
//             key: key,
//             initialValue: [],
//             onSaved: onSaved,
//             validator: validator ??
//                 (selectedOptions) {
//                   if (selectedOptions == null ||
//                       selectedOptions.length < requiredCount) {
//                     return "Please select at least $requiredCount option(s).";
//                   }
//                   return null;
//                 },
//             builder: (FormFieldState<List<NeoOption>> state) {
//               return Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Wrap(
//                     spacing: 8.0,
//                     children: options.map((option) {
//                       final isSelected = state.value!.contains(option);
//                       return FilterChip(
//                         label: Text(option.name),
//                         selected: isSelected,
//                         onSelected: (bool selected) {
//                           final newValue = List<NeoOption>.from(state.value!);
//                           if (selected) {
//                             newValue.add(option);
//                           } else {
//                             newValue.remove(option);
//                           }
//                           state.didChange(newValue);
//                         },
//                       );
//                     }).toList(),
//                   ),
//                   if (state.hasError)
//                     Padding(
//                       padding: const EdgeInsets.only(top: 8.0),
//                       child: Text(
//                         state.errorText ?? '',
//                         style: const TextStyle(color: Colors.red),
//                       ),
//                     ),
//                 ],
//               );
//             });
// }

// class OptionCategoryDisplay extends StatefulWidget {
//   const OptionCategoryDisplay(
//       {super.key,
//       required this.model,
//       required this.onSelect,
//       required this.placeholderImage});
//   final OptionCategory model;
//   final ValueChanged<SelectedOptionCat> onSelect;
//   final String placeholderImage;
//   @override
//   State<OptionCategoryDisplay> createState() => _OptionCategoryDisplayState();
// }

// class _OptionCategoryDisplayState extends State<OptionCategoryDisplay>
//     with ColorPalette {
//   NeoOption? forChoose;
//   late List<SelectedOption> selectedOptions = [];
//   @override
//   Widget build(BuildContext context) {
//     final double optionHeight = 180;
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         Padding(
//           padding: const EdgeInsets.symmetric(horizontal: 20),
//           child: Text.rich(
//             TextSpan(
//                 text: "Choose your ${widget.model.name}",
//                 style: TextStyle(
//                   color: Colors.grey.shade900,
//                   fontSize: 14,
//                   fontWeight: FontWeight.w700,
//                 ),
//                 children: [
//                   // if(widget.model.requiredOptionCount == 0)...{},
//                   TextSpan(
//                       text:
//                           " (${widget.model.requiredOptionCount == 0 ? "optional" : "${widget.model.requiredOptionCount} required"})",
//                       style: TextStyle(
//                           color: grey,
//                           fontWeight: FontWeight.w500,
//                           fontSize: 12))
//                 ]),
//           ),
//         ),
//         const Gap(10),
//         SizedBox(
//           height: optionHeight,
//           width: double.infinity,
//           child: ListView.separated(
//             padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
//             scrollDirection: Axis.horizontal,
//             itemBuilder: (_, i) {
//               final NeoOption opt = widget.model.options[i];
//               final bool isAdded =
//                   selectedOptions.map((e) => e.id).toList().contains(opt.id);
//               return GestureDetector(
//                 onTap: opt.availability == 1
//                     ? () {
//                         if (selectedOptions
//                             .map((e) => e.id)
//                             .toList()
//                             .contains(opt.id)) {
//                           selectedOptions.removeWhere((e) => e.id == opt.id);
//                         } else {
//                           if (widget.model.requiredOptionCount == 0) {
//                             selectedOptions.add(
//                               SelectedOption(
//                                 id: opt.id,
//                                 name: opt.name,
//                                 imageUrl: opt.image,
//                                 suboption: null,
//                                 price: opt.price,
//                               ),
//                             );
//                           } else {
//                             if (selectedOptions.length <
//                                 widget.model.requiredOptionCount) {
//                               selectedOptions.add(
//                                 SelectedOption(
//                                   id: opt.id,
//                                   name: opt.name,
//                                   imageUrl: opt.image,
//                                   suboption: null,
//                                   price: opt.price,
//                                 ),
//                               );
//                             }
//                           }
//                         }
//                         if (opt.subOptions.isEmpty) {
//                           widget.onSelect(
//                             SelectedOptionCat(
//                                 name: widget.model.name,
//                                 id: widget.model.id,
//                                 options: selectedOptions),
//                           );
//                         } else {
//                           forChoose = opt;
//                         }
//                         setState(() {});
//                         // setState(() {
//                         //   selectedOptions.add = opt;
//                         // });
//                         // if (opt.subOptions.isEmpty) {
//                         //   widget.onSelect(
//                         // SelectedOptionCat(
//                         //   name: widget.model.name,
//                         //   id: widget.model.id,
//                         //   options: [],
//                         // ),
//                         //   );
//                         // }
//                       }
//                     : null,
//                 child: SizedBox(
//                   width: optionHeight * .8,
//                   height: optionHeight,
//                   child: LayoutBuilder(builder: (context, c) {
//                     return Column(
//                       children: [
// SizedBox(
//   height: c.maxHeight * .8,
//   width: c.maxWidth,
//   child: Stack(
//     children: [
//       Container(
//         height: c.maxHeight * .8,
//         width: c.maxWidth,
//         decoration: BoxDecoration(
//           borderRadius: BorderRadius.circular(20),
//           border: Border.all(
//             color: isAdded ? orangePalette : textField,
//             width: 3,
//           ),
//         ),
//         child: ClipRRect(
//           borderRadius: BorderRadius.circular(17),
//           child: CachedNetworkImage(
//             imageUrl:
//                 opt.image.contains("placeholder") ||
//                         opt.image.contains("no_image")
//                     ? widget.placeholderImage
//                     : opt.image,
//             fit: BoxFit.cover,
//           ),
//         ),
//       ),
//       if (opt.availability != 1) ...{
//         Positioned.fill(
//             child: Container(
//           decoration: BoxDecoration(
//             color: Colors.black.withOpacity(.5),
//             borderRadius: BorderRadius.circular(20),
//           ),
//         ))
//       }
//     ],
//   ),
// ),
//                         Expanded(
//                           child: Center(
//                             child: Column(
//                               children: [
// Text(
//   opt.name.capitalize(),
//   textAlign: TextAlign.center,
//   maxLines: 1,
//   overflow: TextOverflow.ellipsis,
//   style: TextStyle(
//     fontWeight: FontWeight.w500,
//     fontSize: 12,
//     height: 1,
//   ),
// ),
// Text(
//   "(+ ${opt.price.toStringAsFixed(2)})",
//   style: TextStyle(
//     fontSize: 12,
//     fontWeight: FontWeight.w500,
//   ),
// )
//                               ],
//                             ),
//                           ),
//                         )
//                       ],
//                     );
//                   }),
//                 ),
//               );
//             },
//             separatorBuilder: (_, i) => const Gap(10),
//             itemCount: widget.model.options.length,
//           ),
//         ),
//         if (forChoose != null && forChoose!.subOptions.isEmpty) ...{
//           OptionDisplay(
//             model: forChoose!,
//             onSelect: (selectedSub) {
//               final f = selectedOptions
//                   .where((e) => e.id == forChoose!.id)
//                   .firstOrNull;
//
//               if (f != null) {
//                 final n = f.copyWith(suboption: selectedSub);
//                 selectedOptions.removeWhere((e) => e.id == f.id);
//                 selectedOptions.add(n);
//                 widget.onSelect(SelectedOptionCat(
//                   name: widget.model.name,
//                   id: widget.model.id,
//                   options: selectedOptions,
//                 ));
//               }
//               setState(() {});
//             },
//           ),
//         },
//       ],
//     );
//   }
// }
class OptionCategoryDisplay extends FormField<List<SelectedOption>> {
  // ignore: use_super_parameters
  OptionCategoryDisplay({
    Key? key,
    required OptionCategory model,
    required String placeholderImage,
    required int requiredCount,
    required List<NeoOption> optionChoices,
    ValueChanged<List<SelectedOption>>? onChanged,
    FormFieldValidator<List<SelectedOption>>? validator,
    required double markup,
  }) : super(
         key: key,
         initialValue: [],
         validator: (selectedOptions) {
           if (selectedOptions == null ||
               selectedOptions.length < requiredCount) {
             return "${model.name.capitalize()} requires $requiredCount option${requiredCount > 1 ? "s" : ""}, please select more.";
           }
           for (var option in selectedOptions) {
             final src = optionChoices.where((e) => e.id == option.id).first;
             if (src.subOptions.isNotEmpty && option.suboption == null) {
               return "${option.name} requires at least one sub-option to be selected.";
             }
             // if ((option.price == null || option.price == 0) &&
             //     option.suboption == null) {
             //   return "${option.name} requires at least one sub-option to be selected.";
             // }
             // if (option.suboption &&
             //     (option.subOptions?.isEmpty ?? true)) {
             // }
           }
           return null;
         },
         builder: (FormFieldState<List<SelectedOption>> state) {
           return _OptionCategoryDisplay(
             markup: markup,
             model: model,
             placeholderImage: placeholderImage,
             selectedOptions: state.value!,
             onSelected: (updatedSelectedOptions) {
               state.didChange(updatedSelectedOptions);
               if (onChanged != null) {
                 onChanged(updatedSelectedOptions);
               }
             },
             errorText: state.errorText,
           );
         },
       );
}

class _OptionCategoryDisplay extends StatefulWidget {
  final OptionCategory model;
  final String placeholderImage;
  final List<SelectedOption> selectedOptions;
  final ValueChanged<List<SelectedOption>> onSelected;
  final String? errorText;
  final double markup;

  const _OptionCategoryDisplay({
    required this.model,
    required this.placeholderImage,
    required this.selectedOptions,
    required this.onSelected,
    required this.markup,
    this.errorText,
  });

  @override
  State<_OptionCategoryDisplay> createState() => _OptionCategoryDisplayState();
}

class _OptionCategoryDisplayState extends State<_OptionCategoryDisplay>
    with ColorPalette {
  late List<SelectedOption> selectedOptions;

  @override
  void initState() {
    super.initState();
    selectedOptions = List<SelectedOption>.from(widget.selectedOptions);
  }

  String selectedSubOptionPriceDisplay(NeoOption opt, double markup) {
    if (opt.subOptions.isEmpty) {
      return '+${(opt.price * (1 + markup)).ceilToDouble().toAmount()}';
    }
    final SelectedOption? s = selectedOptions
        .where((e) => e.id == opt.id)
        .firstOrNull;
    if (s == null) return 'Please select';
    if (s.suboption == null) {
      return 'Please select';
    } else {
      if (s.suboption!.price == 0) {
        return 'No additional charge';
      }
      return '+${(s.suboption!.price * (1 + markup)).ceilToDouble().toAmount()}(${s.suboption!.name})';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double optionHeight = 125;
    widget.model.options.sort((a, b) => a.price.compareTo(b.price));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text.rich(
            TextSpan(
              text: "Choose your ${widget.model.name}",
              style: TextStyle(
                color: Colors.grey.shade900,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              children: [
                TextSpan(
                  text:
                      " (${widget.model.requiredOptionCount == 0 ? "optional" : "${widget.model.requiredOptionCount} required"})",
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Gap(10),
        SizedBox(
          height: optionHeight,
          width: double.infinity,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
            scrollDirection: Axis.horizontal,
            itemBuilder: (_, i) {
              final NeoOption opt = widget.model.options[i];
              final bool isAdded = selectedOptions.any((e) => e.id == opt.id);
              return Column(
                children: [
                  GestureDetector(
                    onTap: opt.availability == 1
                        ? () async {
                            if (isAdded) {
                              if (opt.subOptions.isEmpty) {
                                selectedOptions.removeWhere(
                                  (e) => e.id == opt.id,
                                );
                              } else {
                                await showModalBottomSheet(
                                  context: context,
                                  barrierColor: Colors.black54,
                                  barrierLabel: "",
                                  isDismissible: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (context) => SubOptionSelection(
                                    groupname: opt.groupName ?? "N/A",
                                    choices: opt.subOptions,
                                    onSelect: (SubOption sub) {
                                      selectedOptions.removeWhere(
                                        (e) => e.id == opt.id,
                                      );
                                      selectedOptions.add(
                                        SelectedOption(
                                          id: opt.id,
                                          name: opt.name,
                                          imageUrl: opt.image,
                                          suboption: SelectedSubOption(
                                            id: sub.id,
                                            name: sub.name,
                                            price: sub.price,
                                          ),
                                          price: opt.price,
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }
                            } else {
                              if (widget.model.requiredOptionCount == 0) {
                                if (opt.subOptions.isNotEmpty) {
                                  await showModalBottomSheet(
                                    context: context,
                                    barrierColor: Colors.black54,
                                    barrierLabel: "",
                                    isDismissible: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (context) => SubOptionSelection(
                                      groupname: opt.groupName ?? "N/A",
                                      choices: opt.subOptions,
                                      onSelect: (SubOption sub) {
                                        selectedOptions.add(
                                          SelectedOption(
                                            id: opt.id,
                                            name: opt.name,
                                            imageUrl: opt.image,
                                            suboption: SelectedSubOption(
                                              id: sub.id,
                                              name: sub.name,
                                              price: sub.price,
                                            ),
                                            price: opt.price,
                                          ),
                                        );
                                      },
                                    ),
                                  );
                                } else {
                                  // No sub-options, add directly
                                  selectedOptions.add(
                                    SelectedOption(
                                      id: opt.id,
                                      name: opt.name,
                                      imageUrl: opt.image,
                                      suboption: null, // No sub-option selected
                                      price: opt.price,
                                    ),
                                  );
                                }
                              }
                              {
                                // Check if current selection count is less than the required limit
                                if (selectedOptions.length <
                                    widget.model.requiredOptionCount) {
                                  if (opt.subOptions.isNotEmpty) {
                                    await showModalBottomSheet(
                                      context: context,
                                      barrierColor: Colors.black54,
                                      barrierLabel: "",
                                      isDismissible: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (context) => SubOptionSelection(
                                        groupname: opt.groupName ?? "N/A",
                                        choices: opt.subOptions,
                                        onSelect: (SubOption sub) {
                                          selectedOptions.add(
                                            SelectedOption(
                                              id: opt.id,
                                              name: opt.name,
                                              imageUrl: opt.image,
                                              suboption: SelectedSubOption(
                                                id: sub.id,
                                                name: sub.name,
                                                price: sub.price,
                                              ),
                                              price: opt.price,
                                            ),
                                          );
                                        },
                                      ),
                                    );
                                  } else {
                                    // No sub-options, add directly
                                    selectedOptions.add(
                                      SelectedOption(
                                        id: opt.id,
                                        name: opt.name,
                                        imageUrl: opt.image,
                                        suboption: null,
                                        price: opt.price,
                                      ),
                                    );
                                  }
                                } else {
                                  print("SWAP");
                                  SelectedOption newOption;
                                  if (opt.subOptions.isNotEmpty) {
                                    // If the new option has sub-options, show the sheet first
                                    // and then perform the swap with the selected sub-option.
                                    // This requires a slightly different flow or capturing the result.

                                    // For simplicity, I'll make the swap happen *after* sub-option selection.
                                    // If the user cancels the sub-option sheet, no swap occurs.
                                    await showModalBottomSheet(
                                      // ignore: use_build_context_synchronously
                                      context: context,
                                      barrierColor: Colors.black54,
                                      barrierLabel: "",
                                      isDismissible: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (context) => SubOptionSelection(
                                        groupname: opt.groupName ?? "N/A",
                                        choices: opt.subOptions,
                                        onSelect: (SubOption sub) {
                                          newOption = SelectedOption(
                                            id: opt.id,
                                            name: opt.name,
                                            imageUrl: opt.image,
                                            suboption: SelectedSubOption(
                                              id: sub.id,
                                              name: sub.name,
                                              price: sub.price,
                                            ),
                                            price: opt.price,
                                          );
                                          // Perform the swap AFTER sub-option is selected
                                          if (selectedOptions.isNotEmpty) {
                                            selectedOptions[0] =
                                                newOption; // Replace the first element
                                          } else {
                                            // This case should ideally not happen if length == requiredOptionCount > 0
                                            selectedOptions.add(newOption);
                                          }
                                          // // Optional: Inform user about the swap
                                          // ScaffoldMessenger.of(
                                          //   context,
                                          // ).showSnackBar(
                                          //   const SnackBar(
                                          //     content: Text('Option replaced.'),
                                          //   ),
                                          // );
                                        },
                                      ),
                                    );
                                  } else {
                                    newOption = SelectedOption(
                                      id: opt.id,
                                      name: opt.name,
                                      imageUrl: opt.image,
                                      suboption: null,
                                      price: opt.price,
                                    );

                                    // Perform the swap directly
                                    if (selectedOptions.isNotEmpty) {
                                      selectedOptions[0] =
                                          newOption; // Replace the first element
                                    } else {
                                      // This case should ideally not happen if length == requiredOptionCount > 0
                                      selectedOptions.add(newOption);
                                    }
                                  }

                                  // Limit reached: Do nothing or inform the user
                                  // You might want to show a SnackBar here:
                                  // ScaffoldMessenger.of(context).showSnackBar(
                                  //   const SnackBar(content: Text('Cannot add more options. Limit reached.')),
                                  // );

                                  // Alternatively, if selecting a new option after reaching limit means
                                  // replacing existing ones, you'd add logic here to clear/replace.
                                  // For now, it simply prevents adding more.
                                }
                              }

                              //   if (widget.model.requiredOptionCount == 0 ||
                              //       selectedOptions.length <
                              //           widget.model.requiredOptionCount) {
                              //     if (opt.subOptions.isNotEmpty) {
                              // await showModalBottomSheet(
                              //   context: context,
                              //   barrierColor: Colors.black54,
                              //   barrierLabel: "",
                              //   isDismissible: true,
                              //   backgroundColor: Colors.transparent,
                              //   builder: (context) => SubOptionSelection(
                              //     groupname: opt.groupName ?? "N/A",
                              //     choices: opt.subOptions,
                              //     onSelect: (SubOption sub) {
                              //       selectedOptions.add(
                              //         SelectedOption(
                              //           id: opt.id,
                              //           name: opt.name,
                              //           imageUrl: opt.image,
                              //           suboption: SelectedSubOption(
                              //             id: sub.id,
                              //             name: sub.name,
                              //             price: sub.price,
                              //           ),
                              //           price: opt.price,
                              //         ),
                              //       );
                              //     },
                              //   ),
                              // );
                              //     } else {
                              //       //

                              //       selectedOptions.add(
                              //         SelectedOption(
                              //           id: opt.id,
                              //           name: opt.name,
                              //           imageUrl: opt.image,
                              //           suboption: null,
                              //           price: opt.price,
                              //         ),
                              //       );
                              //     }
                              //   } else {
                              //     selectedOptions.clear();
                              //     selectedOptions.add(
                              //       SelectedOption(
                              //         id: opt.id,
                              //         name: opt.name,
                              //         imageUrl: opt.image,
                              //         suboption: null,
                              //         price: opt.price,
                              //       ),
                              //     );
                              //   }
                              // }
                              // if (isAdded) {
                              //
                              //   selectedOptions.removeWhere(
                              //     (e) => e.id == opt.id,
                              //   );
                              // } else {
                              //   if (widget.model.requiredOptionCount == 0 ||
                              //       selectedOptions.length <
                              //           widget.model.requiredOptionCount) {
                              //
                              //     if (opt.subOptions.isNotEmpty) {
                              //       await showModalBottomSheet(
                              //         context: context,
                              //         barrierColor: Colors.black54,
                              //         barrierLabel: "",
                              //         isDismissible: true,
                              //         backgroundColor: Colors.transparent,
                              //         builder: (context) => SubOptionSelection(
                              //           groupname: opt.groupName ?? "N/A",
                              //           choices: opt.subOptions,
                              //           onSelect: (SubOption sub) {
                              //             selectedOptions.add(
                              //               SelectedOption(
                              //                 id: opt.id,
                              //                 name: opt.name,
                              //                 imageUrl: opt.image,
                              //                 suboption: SelectedSubOption(
                              //                   id: sub.id,
                              //                   name: sub.name,
                              //                   price: sub.price,
                              //                 ),
                              //                 price: opt.price,
                              //               ),
                              //             );
                              //           },
                              //         ),
                              //       );
                              //     } else {
                              //       //
                              //
                              //       selectedOptions.add(
                              //         SelectedOption(
                              //           id: opt.id,
                              //           name: opt.name,
                              //           imageUrl: opt.image,
                              //           suboption: null,
                              //           price: opt.price,
                              //         ),
                              //       );
                              //     }
                              //   } else {
                              //     selectedOptions.clear();
                              //     selectedOptions.add(
                              //       SelectedOption(
                              //         id: opt.id,
                              //         name: opt.name,
                              //         imageUrl: opt.image,
                              //         suboption: null,
                              //         price: opt.price,
                              //       ),
                              //     );
                              //
                              //   }
                              // }
                            }
                            if (mounted) setState(() {});

                            widget.onSelected(selectedOptions);
                          }
                        : null,
                    child: SizedBox(
                      width: optionHeight * 0.8,
                      height: optionHeight,
                      child: LayoutBuilder(
                        builder: (context, c) {
                          return Column(
                            children: [
                              SizedBox(
                                height: c.maxHeight * .8,
                                width: c.maxWidth,
                                child: Stack(
                                  children: [
                                    Container(
                                      height: c.maxHeight * .8,
                                      width: c.maxWidth,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: isAdded
                                              ? orangePalette
                                              : textField,
                                          width: 3,
                                        ),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(17),
                                        child: CachedNetworkImage(
                                          imageUrl:
                                              opt.image.contains(
                                                    "placeholder",
                                                  ) ||
                                                  opt.image.contains("no_image")
                                              ? widget.placeholderImage
                                              : opt.image,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    if (opt.availability != 1) ...{
                                      Positioned.fill(
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: Colors.black.withOpacity(.5),
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                          ),
                                        ),
                                      ),
                                    },
                                  ],
                                ),
                              ),
                              const Spacer(),
                              Text(
                                opt.name.capitalize(),
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 13,
                                  height: 1,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                selectedSubOptionPriceDisplay(
                                  opt,
                                  widget.markup,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: '',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: grey.darken(),
                                  height: 1,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                      // child: Stack(
                      //   children: [
                      //     Container(
                      //       height: optionHeight * 0.8,
                      //       width: optionHeight * 0.8,
                      //       decoration: BoxDecoration(
                      //         borderRadius: BorderRadius.circular(20),
                      //         border: Border.all(
                      //           color:
                      //               isAdded ? Colors.orange : Colors.grey.shade300,
                      //           width: 3,
                      //         ),
                      //       ),
                      //       child: Column(
                      //         children: [
                      //           ClipRRect(
                      //             borderRadius: BorderRadius.circular(17),
                      //             child: Image.network(
                      //               opt.image.contains("placeholder") ||
                      //                       opt.image.contains("no_image")
                      //                   ? widget.placeholderImage
                      //                   : opt.image,
                      //               fit: BoxFit.cover,
                      //             ),
                      //           ),
                      //         ],
                      //       ),
                      //     ),
                      //     if (opt.availability != 1)
                      //       Positioned.fill(
                      //         child: Container(
                      //           color: Colors.black.withOpacity(0.5),
                      //         ),
                      //       ),
                      //   ],
                      // ),
                    ),
                  ),
                ],
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemCount: widget.model.options.length,
          ),
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 8.0, left: 20),
            child: Text(
              widget.errorText!,
              style: TextStyle(
                color: red,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }
}
