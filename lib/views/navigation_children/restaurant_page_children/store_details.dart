import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/models/feedback/store_feedback.dart';
import 'package:nomnom/models/merchant/categorized_menu.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/merchant/promo.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details_content_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details_menu_display.dart';

class GlobalKeySections {
  final int index;
  final GlobalKey key;
  final String name;
  const GlobalKeySections({
    required this.index,
    required this.key,
    required this.name,
  });
}

class StoreDetailsPage extends ConsumerStatefulWidget {
  const StoreDetailsPage({super.key, required this.model, this.deliveryDate});
  final MerchantWithCity model;
  final DateTime? deliveryDate;
  @override
  ConsumerState<StoreDetailsPage> createState() => _StoreDetailsPageState();
}

class _StoreDetailsPageState extends ConsumerState<StoreDetailsPage>
    with TickerProviderStateMixin {
  List<Tab> menutabs = [];
  List<MenuItem> uncategorizedMenu = [];
  List<CategorizedMenu> categorizedMenu = [];
  final List<GlobalKeySections> _sections = [];
  static final StoreApi _api = StoreApi();

  late final ratingProvider = FutureProvider<StoreFeedback>((ref) async {
    final u = ref.read(currentUserProvider);
    final result = await _api.getRatingsAndFeedback(
      widget.model.id,
      isPublic: u == null,
    );
    return result;
  });
  late final promoProvider = FutureProvider<List<PromoModel>>((ref) async {
    final u = ref.read(currentUserProvider);
    return await _api.getOngoingPromo(
      ids: [widget.model.id],
      isPublic: u == null,
    );
  });
  late final dataProvider = FutureProvider<MenuResult>((ref) async {
    // if()
    final u = ref.read(currentUserProvider);
    final result = await _api.getMenu(widget.model.id, isPublic: u == null);
    // result.popularItems.removeWhere((e) => e.type == 3);
    generateTabsAndSections(result);

    // setState(() {
    //   controller = TabController(length: menutabs.length, vsync: this);
    // });
    // controller.addListener(_onTabChanged);
    return result;
  });
  generateTabsAndSections(MenuResult result) {
    setState(() {
      menutabs.clear();
      _sections.clear();
    });
    if (result.popularItems.isNotEmpty) {
      menutabs.add(Tab(text: "Popular"));
      // _sections.addAll({"Popular": GlobalKey()});
      _sections.add(
        GlobalKeySections(index: 0, key: GlobalKey(), name: "Popular"),
      );
    }
    result.categorizedMenu.sort((a, b) => a.name.compareTo(b.name));
    if (result.categorizedMenu.isNotEmpty) {
      int index = result.popularItems.isEmpty ? 0 : 1;
      // for(int i = initIndex; i<res)
      for (CategorizedMenu cats in result.categorizedMenu) {
        if (cats.name.toLowerCase() == "uncategorized") {
          // return;

          setState(() {
            uncategorizedMenu.addAll(cats.items);
          });
          // result.categorizedMenu.remove(cats);
        } else {
          final GlobalKey nKey = GlobalKey();
          // _sections.addAll({cats.name.capitalizeWords(): GlobalKey()});
          _sections.add(
            GlobalKeySections(
              index: index,
              key: nKey,
              name: cats.name.capitalizeWords(),
            ),
          );
          menutabs.add(Tab(text: cats.name.capitalizeWords()));
          categorizedMenu.add(cats);
          index += 1;
          setState(() {});
        }
        // for(MenuItem item in cats.items){
        // }
      }
    }
  }

  // // final dataProvider = FutureProvider<MerchantDetails>((ref) {});
  late final TabController _controller = TabController(length: 2, vsync: this);
  @override
  Widget build(BuildContext context) {
    final res = ref.watch(dataProvider);
    final Size size = MediaQuery.of(context).size;
    return res.when(
      data: (data) {
        late final List<Widget> contents = [
          StoreDetailsMenuPage(
            categorizedMenu: categorizedMenu,
            uncategoriedItems: uncategorizedMenu,
            preorderDateTime: widget.deliveryDate,
            onRefresh: () {
              // categorizedMenu.clear();
              // uncategorizedMenu.clear();
              // generateTabsAndSections(res.value!);
            },
            model: widget.model,
            tabs: menutabs,
            sections: _sections,
            changePage: () {
              _controller.animateTo(1);
            },
            dataProvider: dataProvider,
          ),
          StoreDetailsContentPage(
            changePage: () {
              _controller.animateTo(0);
            },
            promoProvider: promoProvider,
            model: widget.model,
            rateProvider: ratingProvider,
          ),
        ];
        return TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          controller: _controller,
          children: contents,
        );
      },
      error: (e, s) => Container(),
      loading: () => Material(
        color: Colors.transparent,
        elevation: 0,
        child: Container(
          color: Colors.white,
          width: size.width,
          height: size.height,
          child: Center(
            child: CustomLoader(
              color: Colors.black.withOpacity(.5),
              label: "Loading details",
            ),
          ),
        ),
      ),
    );
  }
}
