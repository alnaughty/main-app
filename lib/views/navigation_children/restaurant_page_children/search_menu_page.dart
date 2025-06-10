import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/debounced_textfield.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/app.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/models/raw_category.dart' as rc;
import 'package:nomnom/views/navigation_children/restaurant_page_children/build_search_by_menu.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/build_search_by_store.dart';

class SearchMenuPage extends ConsumerStatefulWidget {
  const SearchMenuPage({
    super.key,
    required this.classification,
    required this.type, // 0 = class, 1= store only, 2=item only
    required this.keyword,
    this.merchantID,
  });
  final rc.RawCategory? classification;
  final int type;
  final String? keyword;
  final int? merchantID;
  @override
  ConsumerState<SearchMenuPage> createState() => _SearchMenuPageState();
}

class _SearchMenuPageState extends ConsumerState<SearchMenuPage>
    with ColorPalette {
  late final _keywordProvider = StateProvider<String>(
    (ref) => widget.keyword ?? "",
  );
  static final StoreApi _api = StoreApi();
  static final AppApi _appApi = AppApi();
  // late String keyword = widget.keyword ?? "";
  // late final T
  // List<Merchant> _merchantDisplay = [];
  late final dataProvider = FutureProvider<List<MenuItem>>((ref) async {
    if (widget.type == 2 ||
        (widget.type == 3 && widget.keyword != null) ||
        widget.type == -1) {
      final key = ref.watch(_keywordProvider);
      if (widget.type == -1) {
        return await _api.publicSearchMenu(keyword: key);
      }
      return await _api.searchMenu(keyword: key, merchantID: widget.merchantID);
    }
    return [];
  });
  late final storeProvider = FutureProvider<List<MerchantWithCity>>((
    ref,
  ) async {
    if (widget.type == -1) {
      final key = ref.watch(_keywordProvider);
      return await _api.publicSearch(serviceID: 0, keyword: key);
    }
    final currentLocation = ref.watch(currentLocationProvider);
    if (currentLocation == null) {
      await Fluttertoast.showToast(
        msg: "Please enable your location permission",
      );
      Navigator.of(context).pop();
      return [];
    }
    if (widget.classification != null && widget.type == 1) {
      if (widget.classification!.id == 1) {
        return await _appApi.fastfood(
          currentLocation.city.toLowerCase().replaceAll("city", ""),
        );
      } else {
        return await _appApi.searchByClass(widget.classification!.id);
      }
    }
    // if (widget.classification != null && widget.type == 1) {
    //   if (widget.classification!.id == 1) {
    //     //fast food api
    // if (currentLocation == null) {
    //   return [];
    // }

    // return await _appApi.fastfood(
    //     currentLocation.city.toLowerCase().replaceAll("city", ""));
    //   } else {
    //
    //     // class api
    //     return await _appApi.searchByClass(widget.classification!.id);
    //   }
    // } else if (widget.type == 2) {
    //   return [];
    // }

    return await _api.search(
      keyword: ref.watch(_keywordProvider),
      city: currentLocation.city.toLowerCase().replaceAll("city", ""),
      serviceID: 0,
    );
  });
  // listenKeywordChange() {
  //   ref.listen(_keywordProvider, (prev, next) {
  //     if (prev != next) {
  //
  //
  //     }
  //   });
  // }

  @override
  void initState() {
    // TODO: implement initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // listenKeywordChange();
      // ref
      //     .read(_keywordProvider.notifier)
      //     .update((r) => widget.keyword?.capitalize() ?? "");
    });
    super.initState();
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
  }

  String title() {
    if (widget.classification == null && widget.type == 2) {
      return "Menu";
    } else if (widget.classification != null) {
      return widget.classification!.name.capitalize();
    } else if (widget.type == 3) {
      return "";
    } else {
      return "Restaurants";
    }
  }

  bool showTextfield() {
    return widget.keyword != null &&
        widget.classification == null &&
        widget.type != 0;
  }

  @override
  Widget build(BuildContext context) {
    final keyword = ref.watch(_keywordProvider);
    final menu = ref.watch(dataProvider);
    final store = ref.watch(storeProvider);
    // final menu = ref.watch(dataProvider);
    final Size size = MediaQuery.sizeOf(context);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: ColorPalette.sscaffoldColor,
        appBar: AppBar(
          backgroundColor: ColorPalette.sscaffoldColor,
          surfaceTintColor: ColorPalette.sscaffoldColor,
          title: Text(
            "Search ${title()}",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: DebouncedTextField(
                onDebouncedChange: (text) {
                  ref.read(_keywordProvider.notifier).update((r) => text);
                  ref.invalidate(storeProvider);
                },
                hintText: "Search",
                labelText: "Search",
                initText: keyword,
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          child: Column(
            children: [
              if (widget.type != 1) ...{
                // Text("MENU"),
                menu.when(
                  data: (data) {
                    if (data.isEmpty) {
                      if (widget.type == 1 || widget.type == 3) {
                        return SizedBox(
                          height: size.height * .4,
                          child: Center(child: Text("No menu found")),
                        );
                      }
                      return Container();
                    }
                    return BuildSearchByMenu(
                      dataProvider: dataProvider,
                      isWholePage: true,
                    );
                  },
                  error: (_, s) => Container(),
                  loading: () =>
                      Center(child: CircularProgressIndicator.adaptive()),
                ),
              },
              if (widget.type != 2) ...{
                store.when(
                  data: (data) {
                    if (data.isEmpty) {
                      if (widget.type == 1 || widget.type == 3) {
                        return SizedBox(
                          height: size.height * .4,
                          child: Center(child: Text("No restaurant found")),
                        );
                      }
                      return Container();
                    }
                    return BuildSearchByStore(
                      dataProvider: storeProvider,
                      isWholePage: true,
                    );
                  },
                  error: (_, s) => Container(),
                  loading: () =>
                      Center(child: CircularProgressIndicator.adaptive()),
                ),
              },
            ],
          ),
        ),
        // body: store.when(
        //   data: (data) {
        //     if (data.isEmpty) {
        //       if (widget.type == 1 || widget.type == 3) {
        //         return Center(
        //           child: Text("No restaurant found"),
        //         );
        //       }
        //       return Container();
        //     }
        //     return BuildSearchByStore(
        //         dataProvider: storeProvider, isWholePage: true);
        //   },
        //   error: (_, s) => Container(),
        //   loading: () => Center(
        //     child: CircularProgressIndicator.adaptive(),
        //   ),
        // ),
        // body: SingleChildScrollView(
        //   padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        //   child: Column(
        //     children: [
        //       if (showTextfield()) ...{

        //         const Gap(15),
        //       },

        //       // menu.when(
        //       //   data: (data) {
        //       //     if (data.isEmpty) {
        //       //       if (widget.type == 2 || widget.type == 3) {
        //       //         return SizedBox(
        //       //           width: double.infinity,
        //       //           height:
        //       //               (size.height - 60) * (showTextfield() ? .5 : .9),
        //       //           child: Center(
        //       //             child: Text("No menu found"),
        //       //           ),
        //       //         );
        //       //       }
        //       //       return Container();
        //       //     }
        // return BuildSearchByMenu(
        //     dataProvider: dataProvider, isWholePage: true);
        //       //   },
        //       //   error: (_, s) => Container(),
        //       //   loading: () => SizedBox(
        //       //     child: Container(
        //       //       width: double.infinity,
        //       //       height: 300,
        //       //       child: Center(
        //       //         child: CircularProgressIndicator.adaptive(),
        //       //       ),
        //       //     ),
        //       //   ),
        //       // ),
        //       // if (widget.searchType == 0 || widget.searchType == 1) ...{
        //       //   Column(
        //       //     crossAxisAlignment: CrossAxisAlignment.start,
        //       //     children: [
        //       //       if (widget.searchType == 0) ...{
        //       //         Text(
        //       //           "Store found found for '$keyword'",
        //       //           style: TextStyle(
        //       //             fontWeight: FontWeight.w500,
        //       //           ),
        //       //         ),
        //       //         const Gap(10),
        //       //       },
        //       // BuildSearchByStore(
        //       //     dataProvider: storeProvider,
        //       //     isWholePage: widget.searchType == 1)
        //       //     ],
        //       //   )
        //       // },
        //       // Text("data")
        //       // if (widget.searchType == 0 || widget.searchType == 2) ...{
        //       //   Column(
        //       //     crossAxisAlignment: CrossAxisAlignment.start,
        //       //     children: [
        //       //       if (widget.searchType == 0) ...{
        //       //         Text(
        //       //           "Menu found for '$keyword'",
        //       //           style: TextStyle(
        //       //             fontWeight: FontWeight.w500,
        //       //           ),
        //       //         ),
        //       //         const Gap(10)
        //       //       },
        //       //       BuildSearchByMenu(
        //       //         dataProvider: dataProvider,
        //       //         isWholePage: widget.searchType == 2,
        //       //       )
        //       //     ],
        //       //   )
        //       // }
        //     ],
        //   ),
        // ),
      ),
    );
  }
}
