import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/extensions/list_ext.dart';
import 'package:nomnom/app/extensions/num.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/cart_button.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/app/widgets/quantity_button.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/cart/menu_options/selected_option.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/merchant/menu_item_details.dart';
import 'package:nomnom/models/merchant/menu_variation.dart';
import 'package:nomnom/models/merchant/options/option_category.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/meal_inclusion_page.dart'
    hide Gap;
import 'package:nomnom/views/navigation_children/restaurant_page_children/option_display/option_category_display.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/variation_display.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/visit_shop.dart';

class MenuDetails extends ConsumerStatefulWidget {
  const MenuDetails({super.key, required this.item, this.preorderDateTime});
  final MenuItem item;
  final DateTime? preorderDateTime;
  @override
  ConsumerState<MenuDetails> createState() => _MenuDetailsState();
}

class _MenuDetailsState extends ConsumerState<MenuDetails> with ColorPalette {
  final TextEditingController _specialInstruction = TextEditingController();
  // double titleOpacity = 0;
  static final StoreApi _api = StoreApi();
  final GlobalKey<FormState> _kForm = GlobalKey<FormState>();
  final GlobalKey<FormState> _kFormVariation = GlobalKey<FormState>();
  MenuVariation? selectedVariant;

  late final detailsProvider = FutureProvider<MenuItemDetails?>((ref) async {
    final u = ref.read(currentUserProvider);
    final res = await _api.getMenuDetails(widget.item.id, isPublic: u == null);
    if (res == null) {
      Navigator.of(context).pop();
      return null;
    }
    final initList = [];
    for (int i = 0; i < res.optionCategories.length; i++) {
      initList.add(
        SelectedOptionCat(
          name: res.optionCategories[i].name,
          id: res.optionCategories[i].id,
          options: [],
        ),
      );
    }
    _selectedOptions = List.from(initList);
    setState(() {});
    // _selectedOptions = [
    //   ...res.optionCategories.map((e) => SelectedOptionCat(name: name, id: id, option: option))
    // ];
    return res;
  });
  bool checkOptionChoicesValid() {
    final details = ref.watch(detailsProvider);

    if (details.hasValue) {
      final detailsData = details.value;

      if (detailsData != null) {
        for (int i = 0; i < detailsData.optionCategories.length; i++) {
          final category = detailsData.optionCategories[i];
          final selectedOptions = _selectedOptions[i].options;

          // Skip validation if no options are required
          if (category.requiredOptionCount == 0) {
            continue;
          }

          // Return false immediately if the count doesn't match
          if (category.requiredOptionCount != selectedOptions.length) {
            Fluttertoast.showToast(
              msg:
                  "${category.name} requires ${category.requiredOptionCount}, selected ${selectedOptions.length}",
            );
            // print(
            //     "Validation failed for category $i: required ${category.requiredOptionCount}, selected ${selectedOptions.length}");
            return false;
          }
        }
        // All categories are valid

        return true;
      }
    }

    // Return false if details are invalid

    return false;
  }

  final CartApi _cartApi = CartApi();
  int quantity = 1;
  List<SelectedOptionCat> _selectedOptions = [];
  Widget titler({
    Widget? icon,
    required String title,
    required String subtitle,
    CrossAxisAlignment alignment = CrossAxisAlignment.start,
  }) => LayoutBuilder(
    builder: (context, c) {
      return Column(
        crossAxisAlignment: alignment,
        children: [
          Row(
            mainAxisAlignment: alignment == CrossAxisAlignment.start
                ? MainAxisAlignment.start
                : alignment == CrossAxisAlignment.center
                ? MainAxisAlignment.center
                : MainAxisAlignment.end,
            children: [
              icon ?? Container(),
              if (icon != null) ...{const Gap(5)},
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: c.maxWidth * .8),
                child: Tooltip(
                  message: title,
                  child: Text(
                    title.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.black.withOpacity(.5),
            ),
          ),
        ],
      );
    },
  );
  bool isLoading = false;

  @override
  void dispose() {
    _specialInstruction.dispose();
    // TODO: implement dispose
    super.dispose();
  }

  double calculateSubtotal(double markupRate, List<MenuVariation> variants) {
    double subtotal = 0;
    for (SelectedOptionCat cat in _selectedOptions) {
      if (cat.options.isNotEmpty) {
        for (SelectedOption opt in cat.options) {
          subtotal +=
              ((opt.suboption?.price ?? opt.price ?? 0) * (1 + markupRate))
                  .ceilToDouble();
        }
      }
    }
    double? variantPrice;
    if (selectedVariant == null && variants.isNotEmpty) {
      variantPrice = variants.map((e) => e.price).toList().reduce(min);
    } else {
      variantPrice = selectedVariant?.price;
    }
    final double markedUpPrice =
        ((variantPrice ?? widget.item.price) * (1 + markupRate)).ceilToDouble();
    return ((subtotal + markedUpPrice) * quantity).ceilToDouble();
  }

  CartItem? existingCartItem() {
    final List<CartModel> cart = ref.read(currentUserCartProvider);
    final CartModel? merchant = cart
        .where((e) => e.merchant.id == widget.item.merchantId)
        .firstOrNull;
    if (merchant == null) {
      return null;
    }
    final CartItem? item = merchant.items.where((e) {
      final bool sameID = e.menuId == widget.item.id;
      final bool sameVariant = e.selectedVariant?.id == selectedVariant?.id;
      final bool sameOptions = e.options.isSameWith(_selectedOptions);
      return sameID && sameVariant && sameOptions;
    }).firstOrNull;

    return item;
  }

  Future<void> updateQuantity(CartItem item) async {
    final newQuantity = item.quantity + quantity;
    await _cartApi.updateQuantity(item.cartID, newQuantity);
  }

  Future<void> addToCart({
    required double markUpRate,
    required List<MenuVariation> variants,
    required List<OptionCategory> optionCatChoices,
  }) async {
    final CartItem? existing = existingCartItem();
    if (existing != null) {
      if ((existing.quantity + quantity) > widget.item.quantityLimit) {
        Fluttertoast.showToast(
          msg: "Quantity limit reached",
          gravity: ToastGravity.CENTER,
        );
        return;
      }
      setState(() {
        isLoading = true;
      });
      await updateQuantity(existing);
      // ref.invalidate(futureCartProvider);
      setState(() {
        isLoading = false;
      });
      if (widget.item.quantityLimit == quantity) {
        Fluttertoast.showToast(msg: "Maximum quantity limit reached.");
        return;
      }
      //update quantity
    } else {
      if (_kFormVariation.currentState != null) {
        final bool isValid =
            (_kFormVariation.currentState?.validate() ?? true) &&
            (_kForm.currentState?.validate() ?? true);
        if (!isValid) {
          return;
        }
      } else {
        final bool isValid = _kForm.currentState?.validate() ?? true;
        if (!isValid) {
          return;
        }
      }
      late double subtotal = calculateSubtotal(markUpRate, variants);
      setState(() {
        isLoading = true;
      });
      final bool added = await _cartApi.add(
        markupRate: markUpRate,
        menuItemID: widget.item.id,
        instruction: _specialInstruction.text,
        quantity: quantity,
        subtotal: subtotal,
        optionSelection: _selectedOptions, // add-ons
        orderType: 1,
        variationId: selectedVariant?.id,
      );
      if (added) {
        _specialInstruction.clear();
        // ref.invalidate(futureCartProvider);
        Navigator.of(context).pop();
      }
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final markUpRate = settings == null
        ? .03
        : settings.setting.markupRate / 100;
    final details = ref.watch(detailsProvider);
    final bool hasImage =
        !widget.item.photoUrl.contains("placeholder") ||
        !widget.item.photoUrl.contains("no_image");
    return PopScope(
      canPop: !isLoading,
      child: Stack(
        children: [
          Positioned.fill(
            child: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverAppBar(
                          elevation: 0,
                          pinned: true,
                          expandedHeight: hasImage ? 300 : null,
                          flexibleSpace: hasImage
                              ? FlexibleSpaceBar(
                                  background: Hero(
                                    tag: widget.item.photoUrl,
                                    child: CachedNetworkImage(
                                      imageUrl: selectedVariant == null
                                          ? widget.item.photoUrl
                                          : selectedVariant!.photoUrl.contains(
                                              "placeholder",
                                            )
                                          ? widget.item.photoUrl
                                          : selectedVariant!.photoUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                )
                              : null,
                          surfaceTintColor: Colors.white,
                          title: !hasImage ? Text("Menu Details") : null,
                          titleTextStyle: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                          actions: [
                            CartButton(
                              badgeColor: red,
                              mainColor: Colors.black,
                              textColor: Colors.white,
                            ),
                            const Gap(10),
                          ],
                        ),
                        SliverList.list(
                          children: [
                            details.when(
                              data: (data) {
                                if (data == null) return Container();

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Gap(20),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text.rich(
                                            TextSpan(
                                              text: widget.item.name
                                                  .capitalizeWords()
                                                  .trimLeft(),
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              children: [
                                                if (selectedVariant !=
                                                    null) ...{
                                                  TextSpan(
                                                    text:
                                                        " - ${selectedVariant!.name}",
                                                    style: TextStyle(
                                                      // fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                },
                                              ],
                                            ),
                                          ),
                                          // Text(
                                          // widget.item.name
                                          //     .capitalizeWords()
                                          //     .trimLeft(),

                                          // style: TextStyle(
                                          //   fontSize: 18,
                                          //   fontWeight: FontWeight.w500,
                                          // ),
                                          // ),
                                          if (widget
                                              .item
                                              .description
                                              .isNotEmpty) ...{
                                            Text(
                                              widget.item.description
                                                  .capitalize(),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFFABABAB),
                                              ),
                                            ),
                                          },
                                          const Gap(10),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      padding: const EdgeInsets.all(15),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        color: textField.withOpacity(.5),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: titler(
                                              title:
                                                  widget.item.preparationDays ==
                                                      0
                                                  ? "${widget.item.preparationTime} min"
                                                  : "${widget.item.preparationDays} day${widget.item.preparationDays > 1 ? "s" : ""}",
                                              icon: Icon(
                                                Icons.access_time_outlined,
                                                color: darkGrey,
                                                size: 15,
                                              ),
                                              subtitle: "Prep. Time",
                                            ),
                                          ),
                                          Expanded(
                                            child: titler(
                                              title: data.category.name,
                                              // title: widget.item.preparationDays <= 0
                                              //     ? "< a day"
                                              //     : "${widget.item.preparationDays} day${widget.item.preparationDays > 1 ? "s" : ""}",
                                              alignment:
                                                  CrossAxisAlignment.center,
                                              icon: Icon(
                                                Icons.category,
                                                color: darkGrey,
                                                size: 15,
                                              ),
                                              subtitle: "Category",
                                            ),
                                          ),
                                          Expanded(
                                            child: titler(
                                              alignment: CrossAxisAlignment.end,
                                              title:
                                                  "${widget.item.quantityLimit}",
                                              icon: Icon(
                                                Icons.countertops,
                                                color: darkGrey,
                                                size: 15,
                                              ),
                                              subtitle: "Limit per order",
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (data.typedMenuItem.isNotEmpty) ...{
                                      const Gap(15),
                                      MealInclusionView(
                                        items: data.typedMenuItem,
                                        placeholderImage:
                                            data.merchant.photoUrl,
                                      ),
                                    },
                                    if (data.itemVariation != null &&
                                        data
                                            .itemVariation!
                                            .variations
                                            .isNotEmpty) ...{
                                      const Gap(15),
                                      Form(
                                        key: _kFormVariation,
                                        child: VariationDisplay(
                                          model: data.itemVariation!,
                                          optionChoices:
                                              data.itemVariation!.variations,
                                          onChanged: (MenuVariation? value) {
                                            setState(() {
                                              selectedVariant = value;
                                            });
                                          },
                                          markup: markUpRate,
                                          placeholderImage:
                                              data.merchant.photoUrl,
                                        ),
                                      ),
                                      // Container(
                                      //   width: double.maxFinite,
                                      //   decoration: BoxDecoration(
                                      //     color: ColorPalette.orange
                                      //         .hasOpacity(.2),
                                      //     borderRadius:
                                      //         BorderRadius.circular(6),
                                      //     border: Border.all(
                                      //       color: ColorPalette.sgrey
                                      //           .hasOpacity(.5),
                                      //     ),
                                      //   ),
                                      //   margin: const EdgeInsets.symmetric(
                                      //       horizontal: 20),
                                      //   padding: const EdgeInsets.symmetric(
                                      //       horizontal: 20, vertical: 20),
                                      //   child: Column(
                                      //     crossAxisAlignment:
                                      //         CrossAxisAlignment.start,
                                      //     children: [
                                      //       Row(
                                      //         mainAxisAlignment:
                                      //             MainAxisAlignment
                                      //                 .spaceBetween,
                                      //         children: [
                                      //           Text(
                                      //             "Choose your ${data.itemVariation!.name}",
                                      //             style: TextStyle(
                                      //               fontWeight: FontWeight.w500,
                                      //             ),
                                      //           ),
                                      //           Container(
                                      //             padding: const EdgeInsets
                                      //                 .symmetric(
                                      //                 horizontal: 10,
                                      //                 vertical: 7),
                                      //             decoration: BoxDecoration(
                                      //               color: ColorPalette.orange,
                                      //               borderRadius:
                                      //                   BorderRadius.circular(
                                      //                       20),
                                      //             ),
                                      //             child: Text(
                                      //               "Required",
                                      //               style: TextStyle(
                                      //                   fontSize: 10,
                                      //                   fontWeight:
                                      //                       FontWeight.w500,
                                      //                   color: Colors.white),
                                      //             ),
                                      //           )
                                      //         ],
                                      //       ),
                                      //       const Gap(10),
                                      //       Column(
                                      //         spacing: 10,
                                      //         children: data
                                      //             .itemVariation!.variations
                                      //             .map(
                                      //               (e) => Row(
                                      //                 children: [
                                      //                   Expanded(
                                      //                     child:
                                      //                         CustomRadioButton(
                                      //                       currentState:
                                      //                           selectedVariant
                                      //                                   ?.id ==
                                      //                               e.id,
                                      //                       callback: (v) {
                                      //                         selectedVariant =
                                      //                             e;
                                      //                         setState(() {});
                                      //                       },
                                      //                       label: e.name
                                      //                           .capitalizeWords(),
                                      //                     ),
                                      //                   ),
                                      //                   Text(
                                      //                     (e.price *
                                      //                             (1 +
                                      //                                 (markUpRate)))
                                      //                         .ceil()
                                      //                         .toAmount(),
                                      //                   )
                                      //                 ],
                                      //               ),
                                      //             )
                                      //             .toList(),
                                      //       )
                                      //     ],
                                      //   ),
                                      // ),
                                    },
                                    if (data.optionCategories.isNotEmpty) ...{
                                      const Gap(15),
                                      Form(
                                        key: _kForm,
                                        child: ListView.separated(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 0,
                                            vertical: 0,
                                          ),
                                          shrinkWrap: true,
                                          physics:
                                              const NeverScrollableScrollPhysics(),
                                          itemBuilder: (_, i) {
                                            final OptionCategory cat =
                                                data.optionCategories[i];
                                            return OptionCategoryDisplay(
                                              markup: markUpRate,
                                              optionChoices: cat.options,
                                              requiredCount:
                                                  cat.requiredOptionCount,
                                              placeholderImage:
                                                  data.merchant.photoUrl,
                                              model: cat,
                                              onChanged: (va) {
                                                setState(() {
                                                  _selectedOptions[i] =
                                                      SelectedOptionCat(
                                                        name: cat.name,
                                                        id: cat.id,
                                                        options: va,
                                                      );
                                                });
                                                _kForm.currentState!.validate();
                                              },
                                            );
                                          },
                                          separatorBuilder: (_, i) =>
                                              const Gap(15),
                                          itemCount: data.optionCategories
                                              .where(
                                                (e) => e.options.isNotEmpty,
                                              )
                                              .length,
                                        ),
                                      ),
                                    },
                                    const Gap(10),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            "Special Instructions",
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const Gap(10),
                                          TextField(
                                            cursorHeight: 14,
                                            controller: _specialInstruction,
                                            maxLines: 3,
                                            keyboardType:
                                                TextInputType.multiline,
                                            decoration: InputDecoration(
                                              hintText: "e.g. no mayo",
                                              hintStyle: TextStyle(
                                                fontSize: 13,
                                                color: grey,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Gap(15),
                                    VisitShop(store: data.merchant),
                                    const Gap(10),
                                  ],
                                );
                              },
                              error: (error, s) => Container(),
                              loading: () => SizedBox(
                                height: 300,
                                child: CustomLoader(color: darkGrey),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  details.when(
                    data: (data) {
                      if (data == null) {
                        return Container();
                      }
                      return SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            children: [
                              const Gap(10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Subtotal:",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  Text(
                                    calculateSubtotal(
                                      markUpRate,
                                      data.itemVariation?.variations ?? [],
                                    ).toAmount(),
                                    style: TextStyle(
                                      fontFamily: "",
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(5),
                              Row(
                                children: [
                                  QuantityButton(
                                    withBox: true,
                                    limit: widget.item.quantityLimit,
                                    value: quantity,
                                    callback: (int i) {
                                      setState(() {
                                        quantity = i;
                                      });
                                    },
                                  ),
                                  const Gap(10),
                                  Expanded(
                                    child: details.when(
                                      data: (data) {
                                        // return Container();
                                        return MaterialButton(
                                          elevation: 0,
                                          height: 50,
                                          disabledColor: Colors.grey,
                                          onPressed:
                                              data == null || !data.isAvailable
                                              ? null
                                              : () async {
                                                  // final CartItem? exist =
                                                  //     existingCartItem();
                                                  // if (exist != null &&
                                                  //     exist.quantityLimit >=
                                                  //         quantity) {

                                                  //   return;
                                                  // }
                                                  final u = ref.read(
                                                    currentUserProvider,
                                                  );
                                                  if (u == null) {
                                                    await Fluttertoast.showToast(
                                                      msg:
                                                          "Please login to your Nom Nom account.",
                                                    );
                                                    context.go(
                                                      "/main-login-page",
                                                    );
                                                    return;
                                                  }
                                                  await addToCart(
                                                    markUpRate: markUpRate,
                                                    variants:
                                                        data
                                                            .itemVariation
                                                            ?.variations ??
                                                        [],
                                                    optionCatChoices:
                                                        data.optionCategories,
                                                  );
                                                  // data.optionCategories
                                                  // ADD method
                                                  // data.itemVariation?.variations??[];
                                                  return;
                                                },
                                          color: orangePalette,
                                          child: Center(
                                            child: data!.isAvailable
                                                ? Column(
                                                    children: [
                                                      Text(
                                                        "Add to bag",
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                      // if (widget
                                                      //         .preorderDateTime !=
                                                      //     null) ...{
                                                      //   Text(
                                                      //     "Preorder for ${DateFormat(widget.preorderDateTime!.isSameDay(DateTime.now()) ? 'hh:mm aa' : "EEE MMM dd").format(widget.preorderDateTime!)}",
                                                      //     style: TextStyle(
                                                      //       color: Colors.white
                                                      //           .withOpacity(
                                                      //             .5,
                                                      //           ),
                                                      //       fontSize: 12,
                                                      //     ),
                                                      //   ),
                                                      // },
                                                    ],
                                                  )
                                                : Text(
                                                    "Item not available",
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                          ),
                                        );
                                      },
                                      error: (error, s) => Container(),
                                      loading: () => Container(),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    error: (e, s) => Container(),
                    loading: () => Container(),
                  ),
                ],
              ),
            ),
          ),
          if (isLoading) ...{
            Positioned.fill(
              child: Material(
                color: Colors.black.withOpacity(.5),
                child: Center(
                  child: CustomLoader(
                    label: "Adding to cart, please wait",
                    // color: ,
                  ),
                ),
              ),
            ),
          },
        ],
      ),
    );
  }
}
