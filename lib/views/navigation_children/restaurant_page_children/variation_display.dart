import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/item_variation.dart';
import 'package:nomnom/models/merchant/menu_variation.dart';

class VariationDisplay extends FormField<MenuVariation?> {
  // ignore: use_super_parameters
  VariationDisplay({
    Key? key,
    required String placeholderImage,
    required ItemVariation model,
    required List<MenuVariation> optionChoices,
    required ValueChanged<MenuVariation?> onChanged,
    required double markup,
  }) : super(
         key: key,
         initialValue: null,
         validator: (selected) {
           if (selected == null) {
             return "${model.name.capitalize()} is required";
           }
           return null;
         },
         builder: (FormFieldState<MenuVariation?> state) {
           return _VariationDisplay(
             model: model,
             errorText: state.errorText,
             onSelected: (onSelected) {
               state.didChange(onSelected);
               onChanged(onSelected);
             },
             selected: state.value,
             placeholderImage: placeholderImage,
             markup: markup,
           );
         },
       );
}

class _VariationDisplay extends StatefulWidget {
  _VariationDisplay({
    required this.model,
    required this.errorText,
    required this.onSelected,
    required this.placeholderImage,
    required this.markup,
    required this.selected,
  });
  final ItemVariation model;
  MenuVariation? selected;
  final String placeholderImage;
  final ValueChanged<MenuVariation?> onSelected;
  final String? errorText;
  final double markup;

  @override
  State<_VariationDisplay> createState() => _VariationDisplayState();
}

class _VariationDisplayState extends State<_VariationDisplay>
    with ColorPalette {
  late final List<MenuVariation> _displayData = List.from(
    widget.model.variations,
  );
  @override
  Widget build(BuildContext context) {
    final double optionHeight = 130;
    _displayData.sort((a, b) => a.price.compareTo(b.price));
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
                  text: " (1 required)",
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
              final MenuVariation opt = _displayData[i];
              final bool isAdded = widget.selected?.id == opt.id;
              return Tooltip(
                message: opt.name,
                child: GestureDetector(
                  onTap: opt.isActive
                      ? () {
                          if (widget.selected?.id == opt.id) {
                            widget.onSelected(null);
                          } else {
                            widget.onSelected(opt);
                          }
                          // widget.selectedOptions = opt;
                          if (mounted) setState(() {});
                        }
                      : null,
                  child: Column(
                    children: [
                      SizedBox(
                        width: optionHeight * 0.8,
                        height: optionHeight,
                        child: LayoutBuilder(
                          builder: (context, c) {
                            return Column(
                              children: [
                                SizedBox(
                                  height: c.maxHeight * .75,
                                  width: c.maxWidth,
                                  child: Stack(
                                    children: [
                                      Container(
                                        height: c.maxHeight * .75,
                                        width: c.maxWidth,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          border: Border.all(
                                            color: isAdded
                                                ? orangePalette
                                                : textField,
                                            width: 3,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            17,
                                          ),
                                          child: CachedNetworkImage(
                                            imageUrl:
                                                opt.photoUrl.contains(
                                                      "placeholder",
                                                    ) ||
                                                    opt.photoUrl.contains(
                                                      "no_image",
                                                    )
                                                ? widget.placeholderImage
                                                : opt.photoUrl,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      if (!opt.isActive) ...{
                                        Positioned.fill(
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(
                                                .5,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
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
                                    // height: 1,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  (opt.price * (1 + widget.markup))
                                      .ceil()
                                      .toAmount(),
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
                      ),
                    ],
                  ),
                ),
              );
            },
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemCount: _displayData.length,
          ),
        ),
        // SizedBox(
        //   child: ListView.separated(
        //     padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
        //     scrollDirection: Axis.horizontal,
        //     itemBuilder: (_, i) {
        //       final MenuVariation opt = widget.model.variations[i];

        //       return Column(
        //         children: [
        //           GestureDetector(
        //             child: SizedBox(
        //               width: optionHeight * 0.8,
        //               height: optionHeight,
        //               child: LayoutBuilder(
        //                 builder: (context, c) {
        //                   return Column(
        //                     children: [
        //                       SizedBox(
        //                         height: c.maxHeight * .8,
        //                         width: c.maxWidth,
        //                         child: Stack(
        //                           children: [
        //                             Container(
        //                               height: c.maxHeight * .8,
        //                               width: c.maxWidth,
        //                               decoration: BoxDecoration(
        //                                 borderRadius: BorderRadius.circular(20),
        //                                 border: Border.all(
        //                                   color: isAdded
        //                                       ? orangePalette
        //                                       : textField,
        //                                   width: 3,
        //                                 ),
        //                               ),
        //                               child: ClipRRect(
        //                                 borderRadius: BorderRadius.circular(17),
        //                                 child: CachedNetworkImage(
        //                                   imageUrl: opt.image.contains(
        //                                               "placeholder") ||
        //                                           opt.image.contains("no_image")
        //                                       ? widget.placeholderImage
        //                                       : opt.image,
        //                                   fit: BoxFit.cover,
        //                                 ),
        //                               ),
        //                             ),
        //                             if (opt.availability != 1) ...{
        //                               Positioned.fill(
        //                                   child: Container(
        //                                 decoration: BoxDecoration(
        //                                   color: Colors.black.withOpacity(.5),
        //                                   borderRadius:
        //                                       BorderRadius.circular(20),
        //                                 ),
        //                               ))
        //                             }
        //                           ],
        //                         ),
        //                       ),
        // const Spacer(),
        // Text(
        //   opt.name.capitalize(),
        //   textAlign: TextAlign.center,
        //   maxLines: 1,
        //   overflow: TextOverflow.ellipsis,
        //   style: TextStyle(
        //     fontWeight: FontWeight.w500,
        //     fontSize: 13,
        //     height: 1,
        //   ),
        // ),
        // const Spacer(),
        // Text(
        //   selectedSubOptionPriceDisplay(opt),
        //   maxLines: 1,
        //   overflow: TextOverflow.ellipsis,
        //   style: TextStyle(
        //     fontFamily: '',
        //     fontSize: 11,
        //     fontWeight: FontWeight.w500,
        //     color: grey.darken(),
        //     height: 1,
        //   ),
        // ),
        //                     ],
        //                   );
        //                 },
        //               ),
        //               // child: Stack(
        //               //   children: [
        //               //     Container(
        //               //       height: optionHeight * 0.8,
        //               //       width: optionHeight * 0.8,
        //               //       decoration: BoxDecoration(
        //               //         borderRadius: BorderRadius.circular(20),
        //               //         border: Border.all(
        //               //           color:
        //               //               isAdded ? Colors.orange : Colors.grey.shade300,
        //               //           width: 3,
        //               //         ),
        //               //       ),
        //               //       child: Column(
        //               //         children: [
        //               //           ClipRRect(
        //               //             borderRadius: BorderRadius.circular(17),
        //               //             child: Image.network(
        //               //               opt.image.contains("placeholder") ||
        //               //                       opt.image.contains("no_image")
        //               //                   ? widget.placeholderImage
        //               //                   : opt.image,
        //               //               fit: BoxFit.cover,
        //               //             ),
        //               //           ),
        //               //         ],
        //               //       ),
        //               //     ),
        //               //     if (opt.availability != 1)
        //               //       Positioned.fill(
        //               //         child: Container(
        //               //           color: Colors.black.withOpacity(0.5),
        //               //         ),
        //               //       ),
        //               //   ],
        //               // ),
        //             ),
        //           ),
        //         ],
        //       );
        //     },
        //     separatorBuilder: (_, __) => const SizedBox(width: 10),
        //     itemCount: widget.model.options.length,
        //   ),
        // ),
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
