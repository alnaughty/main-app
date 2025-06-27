import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/color_ext.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/cart_button.dart';
import 'package:nomnom/app/widgets/custom_loader.dart';
import 'package:nomnom/app/widgets/debounced_textfield.dart';
import 'package:nomnom/app/widgets/refresh_widget.dart';
import 'package:nomnom/models/merchant/categorized_menu.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/merchant/merchant_details.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/providers/app_providers.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/option_display/menu_card.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/popular_card.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/search_menu_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_details.dart';

class StoreDetailsMenuPage extends ConsumerStatefulWidget {
  const StoreDetailsMenuPage({
    super.key,
    required this.model,
    required this.changePage,
    required this.onRefresh,
    required this.dataProvider,
    this.preorderDateTime,
    required this.uncategoriedItems,
    required this.sections,
    required this.categorizedMenu,
    required this.tabs,
  });
  final MerchantWithCity model;
  final VoidCallback changePage;
  final FutureProvider<MenuResult> dataProvider;
  final List<Tab> tabs;
  final List<CategorizedMenu> categorizedMenu;
  final List<MenuItem> uncategoriedItems;
  final DateTime? preorderDateTime;
  final Function() onRefresh;
  final List<GlobalKeySections> sections;
  @override
  ConsumerState<StoreDetailsMenuPage> createState() =>
      _StoreDetailsMenuPageState();
}

class _StoreDetailsMenuPageState extends ConsumerState<StoreDetailsMenuPage>
    with ColorPalette, SingleTickerProviderStateMixin {
  // bool showTitle = false;
  double titleOpacity = 0;
  late final TimeOfDay endTime =
      widget.model.currentSchedule.endTime.toTimeOfDay;

  late List<Tab> tabs = widget.tabs;
  late final ScrollController _scrollController;
  late final detailsProvider = FutureProvider<MerchantDetails>((ref) async {
    final u = ref.read(currentUserProvider);
    final result = await widget.model.details(isPublic: u == null);
    return result;
  });
  late final List<GlobalKeySections> _sections = widget.sections;
  late TabController controller = TabController(
    length: tabs.length,
    vsync: this,
  );
  _scrolllistener() {
    double offset = _scrollController.offset;
    titleOpacity = (offset > 217) ? 1.0 : (offset / 217).clamp(0.0, 1.0);
    List<GlobalKeySections> visibleKeys = [];
    for (GlobalKeySections section in _sections) {
      final RenderObject? renderObject = section.key.currentContext
          ?.findRenderObject();
      if (renderObject != null) {
        final RenderBox renderBox = renderObject as RenderBox;
        final Offset position = renderBox.localToGlobal(Offset.zero);
        final Size size = renderBox.size;

        // Adjust visibility check based on your specific needs
        // For example, you could check if the widget is fully visible, partially visible, or completely offscreen.
        final isTargetVisible =
            position.dy >= 0 &&
            position.dy + size.height <= MediaQuery.of(context).size.height;
        if (isTargetVisible) {
          visibleKeys.add(section);
        }
      }
    }
    if (visibleKeys.isNotEmpty) {
      controller.animateTo(visibleKeys.first.index);
    }
    setState(() {});
  }

  @override
  void initState() {
    _scrollController = ScrollController();
    _scrollController.addListener(_scrolllistener);
    super.initState();
  }

  bool _computeStoreOpenStatus({
    required String? overrideStatus,
    required Map schedule,
    required DateTime now,
  }) {
    // Handle override first
    if (overrideStatus == "open") return true;
    if (overrideStatus == "closed") return false;
    // Check if explicitly closed (fallback)
    if (schedule['isClosed'] == true) return false;

    final String openTimeStr = schedule['open'] ?? "00:00:00";
    final String closeTimeStr = schedule['close'] ?? "00:00:00";
    final String? dateStr = schedule['date'];

    if (dateStr == null) return false; // no valid date

    try {
      final DateTime date = DateTime.parse(dateStr);

      // Parse open and close time based on the given date
      final openParts = openTimeStr
          .split(':')
          .map(int.parse)
          .toList(); // [08,00,00]
      final closeParts = closeTimeStr.split(':').map(int.parse).toList();

      final open = DateTime(
        date.year,
        date.month,
        date.day,
        openParts[0],
        openParts[1],
      );
      final close = DateTime(
        date.year,
        date.month,
        date.day,
        closeParts[0],
        closeParts[1],
      );

      return now.isAfter(open) && now.isBefore(close);
    } catch (e) {
      return false;
    }
  }

  DateTime _parseTime(String time) {
    final parts = time.split(":");
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_scrolllistener);
    _scrollController.dispose();
    super.dispose();
  }

  // void _onTabChanged() {
  //   if (controller.indexIsChanging) {
  //     // Get the key for the section and scroll to it
  // final sectionKey = _sections[tabs[controller.index].text]!;
  // Scrollable.ensureVisible(
  //   sectionKey.currentContext!,
  //   duration: Duration(milliseconds: 300),
  //   curve: Curves.easeInOut,
  // );
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    final menuResult = ref.watch(widget.dataProvider);
    final Size size = MediaQuery.of(context).size;
    final double appBarExpandedSize = 300;
    final AreaSetting? settings = ref.watch(areaSettingsProvider);
    final markUpRate = settings == null
        ? .03
        : settings.setting.markupRate / 100;
    // final details = ref.watch(detailsProvider);
    return Scaffold(
      backgroundColor: Colors.white,
      body: RefreshWidget(
        onRefresh: () {
          // ref.invalidate(widget.dataProvider);
          // widget.onRefresh();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: _scrollController,
          slivers: [
            SliverAppBar(
              shadowColor: Colors.transparent,
              surfaceTintColor: Colors.transparent,
              pinned: true,
              actions: [
                CartButton(
                  badgeColor: red,
                  isFilled: false,
                  mainColor: Colors.black,
                  textColor: Colors.white,
                ),
                const Gap(10),
              ],
              centerTitle: false,
              title: Opacity(
                opacity: titleOpacity,
                child: Text(
                  widget.model.name.capitalizeWords(),
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
                ),
              ),
              elevation: 1,
              collapsedHeight: 56,
              expandedHeight: appBarExpandedSize,
              flexibleSpace: FlexibleSpaceBar(
                stretchModes: [
                  StretchMode.zoomBackground,
                  StretchMode.blurBackground,
                ],
                background: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: LayoutBuilder(
                    builder: (context, c) {
                      return Stack(
                        alignment: AlignmentDirectional.topCenter,
                        children: [
                          Hero(
                            tag: widget.model.id,
                            child: CachedNetworkImage(
                              imageUrl: widget.model.coverPhotoUrl,
                              fit: BoxFit.cover,
                              height: c.maxHeight * 0.55,
                              width: size.width,
                            ),
                          ),
                          Positioned(
                            bottom: 10,
                            left: 0,
                            right: 0,
                            child: Container(
                              height: c.maxHeight * .5,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Hero(
                                    tag: widget.model.photoUrl,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: CachedNetworkImage(
                                        imageUrl: widget.model.photoUrl,
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const Gap(15),
                                  Expanded(
                                    child: LayoutBuilder(
                                      builder: (context, cc) {
                                        return Container(
                                          padding: const EdgeInsets.only(
                                            top: 35,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Hero(
                                                      tag: widget.model.name,
                                                      child: Material(
                                                        color:
                                                            Colors.transparent,
                                                        elevation: 0,
                                                        child: Text(
                                                          widget.model.name,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize:
                                                                Theme.of(
                                                                      context,
                                                                    )
                                                                    .textTheme
                                                                    .titleMedium!
                                                                    .fontSize!,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  const Gap(10),
                                                  GestureDetector(
                                                    onTap: widget.changePage,
                                                    child: Icon(
                                                      Icons.chevron_right,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              Hero(
                                                tag: widget
                                                    .model
                                                    .displayAddressString,
                                                child: Material(
                                                  color: Colors.transparent,
                                                  elevation: 0,
                                                  child: Text(
                                                    widget
                                                        .model
                                                        .displayAddressString,
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.black
                                                          .withOpacity(.5),
                                                      // fontWeight: FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              StreamBuilder(
                                                stream: FirebaseFirestore
                                                    .instance
                                                    .collection(
                                                      'store-schedule',
                                                    )
                                                    .doc(
                                                      widget.model.id
                                                          .toString(),
                                                    )
                                                    .snapshots(),
                                                builder: (context, snapshot) {
                                                  if (!snapshot.hasData ||
                                                      !snapshot.data!.exists) {
                                                    return Row(
                                                      children: [
                                                        const CircularProgressIndicator.adaptive(),
                                                        const SizedBox(
                                                          width: 5,
                                                        ),
                                                        Text(
                                                          "Fetching Schedule",
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: Colors.black
                                                                .withOpacity(
                                                                  0.5,
                                                                ),
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  }

                                                  final rawData =
                                                      snapshot.data!.data()
                                                          as Map<
                                                            String,
                                                            dynamic
                                                          >;
                                                  final schedule =
                                                      rawData['current_schedule']
                                                          as Map<
                                                            String,
                                                            dynamic
                                                          >? ??
                                                      {};
                                                  final overrideStatus =
                                                      rawData['override_status']
                                                          as String?;

                                                  final now = DateTime.now();
                                                  final isOpen =
                                                      _computeStoreOpenStatus(
                                                        overrideStatus:
                                                            overrideStatus,
                                                        schedule: schedule,
                                                        now: now,
                                                      );

                                                  final label = isOpen
                                                      ? "Open"
                                                      : "Closed";

                                                  final Color badgeColor =
                                                      isOpen
                                                      ? Colors.green
                                                      : Colors.red;

                                                  final String untilTime =
                                                      overrideStatus != null
                                                      ? '--.-'
                                                      : isOpen
                                                      ? schedule['close']
                                                            .toString()
                                                            .toTimeOfDay
                                                            .format(context)
                                                      : schedule['open']
                                                            .toString()
                                                            .toTimeOfDay
                                                            .format(context);

                                                  return Row(
                                                    children: [
                                                      Container(
                                                        decoration: BoxDecoration(
                                                          color: badgeColor,
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                5,
                                                              ),
                                                        ),
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 10,
                                                              vertical: 5,
                                                            ),
                                                        child: Text(
                                                          label,
                                                          style:
                                                              const TextStyle(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                                color: Colors
                                                                    .white,
                                                              ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      Text(
                                                        "Until $untilTime",
                                                        style: TextStyle(
                                                          fontSize: 12,
                                                          color: Colors.black
                                                              .withOpacity(.5),
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  );
                                                },
                                              ),
                                              // details.when(
                                              //   skipLoadingOnRefresh: false,
                                              //   skipLoadingOnReload: false,
                                              //   data: (data) {
                                              //     return Material(
                                              //       color: Colors.transparent,
                                              //       elevation: 0,
                                              //       child:
                                              //   },
                                              //   error: (error, s) =>
                                              //       Text(error.toString()),
                                              // loading: () => Row(
                                              //   children: [
                                              //     CircularProgressIndicator.adaptive(),
                                              //     const Gap(5),
                                              //     Text(
                                              //       "Fetching Schedule",
                                              //       style: TextStyle(
                                              //         fontSize: 12,
                                              //         color: Colors.black
                                              //             .withOpacity(.5),
                                              //         fontWeight:
                                              //             FontWeight.w500,
                                              //       ),
                                              //     ),
                                              //   ],
                                              // ),
                                              // ),
                                              // Material(
                                              //   color: Colors.transparent,
                                              //   elevation: 0,
                                              //   child: Hero(
                                              //     tag: widget
                                              //         .model.currentSchedule.id,
                                              //     child: Row(
                                              //       children: [
                                              //         Container(
                                              //           decoration: BoxDecoration(
                                              //               color: widget
                                              //                       .model
                                              //                       .currentSchedule
                                              //                       .isOpen
                                              //                   ? green
                                              //                   : red,
                                              //               borderRadius:
                                              //                   BorderRadius
                                              //                       .circular(5)),
                                              //           padding: const EdgeInsets
                                              //               .symmetric(
                                              //             horizontal: 10,
                                              //             vertical: 5,
                                              //           ),
                                              //           child: Text(
                                              //             widget
                                              //                     .model
                                              //                     .currentSchedule
                                              //                     .isOpen
                                              //                 ? "Open"
                                              //                 : "Close",
                                              //             style: TextStyle(
                                              //                 fontSize: 12,
                                              //                 fontWeight:
                                              //                     FontWeight.w500,
                                              //                 color: Colors.white),
                                              //           ),
                                              //         ),
                                              //         const Gap(10),
                                              //         Text(
                                              //           "Until ${endTime.format(context)}",
                                              //           style: TextStyle(
                                              //               fontSize: 12,
                                              //               color: Colors.black
                                              //                   .withOpacity(.5),
                                              //               fontWeight:
                                              //                   FontWeight.w500),
                                              //         )
                                              //       ],
                                              //     ),
                                              //   ),
                                              // ),
                                              SizedBox(height: 56),
                                            ],
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              backgroundColor: scaffoldColor,
              bottom: menuResult.when(
                data: (data) {
                  print("MENU DATA : ${data}");
                  return PreferredSize(
                    preferredSize: Size.fromHeight(56),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border(
                          top: BorderSide(color: grey.withOpacity(.5)),
                        ),
                      ),
                      child: TabBar(
                        onTap: (int index) {
                          final sectionKey = _sections[index].key;
                          Scrollable.ensureVisible(
                            sectionKey.currentContext!,
                            duration: Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        },
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        isScrollable: true,
                        unselectedLabelColor: Colors.black,
                        labelColor: orangePalette,
                        indicatorColor: orangePalette,
                        indicatorSize: TabBarIndicatorSize.tab,
                        tabAlignment: TabAlignment.start,
                        indicatorWeight: 4,
                        tabs: tabs,
                        controller: controller,
                        dividerColor: const Color.fromRGBO(0, 0, 0, 0),
                      ),
                    ),
                  );
                },
                error: (e, s) => null,
                loading: () => PreferredSize(
                  preferredSize: Size.fromHeight(56),
                  child: Center(
                    child: CustomLoader(
                      color: darkGrey,
                      label: "Fetching data",
                    ),
                  ),
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildListDelegate([
                menuResult.when(
                  data: (data) {
                    if (data.categorizedMenu.isEmpty &&
                        data.popularItems.isEmpty) {
                      return Container();
                    }
                    List<MenuItem> uncategorizedMenu =
                        List.from(data.categorizedMenu)
                            .where((e) => e.name == "uncategorized")
                            .firstOrNull
                            ?.items ??
                        [];
                    List<CategorizedMenu> categorizedMenu = List.from(
                      data.categorizedMenu
                          .where((e) => e.name.toLowerCase() != "uncategorized")
                          .toList(),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Gap(15),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: DebouncedTextField(
                            textColor: Colors.grey.shade800,
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.grey.shade800.hasOpacity(1),
                            ),
                            hintText:
                                "Search for ${widget.model.name.capitalize()}'s menu",
                            onDebouncedChange: (text) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SearchMenuPage(
                                    keyword: text,
                                    classification: null,
                                    type: 2,
                                    merchantID: widget.model.id,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (data.popularItems.isNotEmpty) ...{
                          const Gap(15),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  key: _sections.first.key,
                                  children: [
                                    Icon(Icons.whatshot, color: orangePalette),
                                    const Gap(10),
                                    Text(
                                      "Popular now",
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ],
                                ),
                                const Gap(10),
                                SizedBox(
                                  height: 235,
                                  width: double.infinity,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemBuilder: (_, i) {
                                      final MenuItem item =
                                          data.popularItems[i];
                                      return PopularCard(
                                        placeholderImage: widget.model.photoUrl,
                                        preorderDateTime:
                                            widget.preorderDateTime,
                                        item: item,
                                        width: 160,
                                      );
                                    },
                                    separatorBuilder: (_, i) => const Gap(10),
                                    itemCount: data.popularItems.length,
                                  ),
                                ),
                                const Gap(10),
                              ],
                            ),
                          ),
                          Divider(color: grey.lighten(.25), thickness: 5),
                        },
                        ListView.separated(
                          shrinkWrap: true,
                          padding: EdgeInsets.only(
                            top: data.popularItems.isEmpty ? 15 : 0,
                            bottom: 10,
                          ),
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (_, i) {
                            final int sectionIndex = data.popularItems.isEmpty
                                ? i
                                : i + 1;
                            final CategorizedMenu e = widget.categorizedMenu[i];
                            e.items.sort((a, b) => a.name.compareTo(b.name));
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 20,
                                    vertical: 10,
                                  ),
                                  child: Text(
                                    key: _sections[sectionIndex].key,
                                    e.name.capitalizeWords(),
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                const Gap(15),
                                // const Gap(10),
                                ListView.separated(
                                  padding: EdgeInsets.symmetric(horizontal: 20),
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemBuilder: (_, index) {
                                    final MenuItem item = e.items[index];
                                    return MenuCard(
                                      item: item,
                                      preorderDateTime: widget.preorderDateTime,
                                      markupRate: markUpRate,
                                    );
                                    // return GestureDetector(
                                    //   onTap: () async {
                                    //     await Navigator.push(
                                    //         context,
                                    //         MaterialPageRoute(
                                    //             builder: (_) => MenuDetails(
                                    //                 preorderDateTime:
                                    //                     widget.preorderDateTime,
                                    //                 item: item)));
                                    //   },
                                    //   child: Container(
                                    //     color: scaffoldColor,
                                    //     height: 110,
                                    //     width: double.infinity,
                                    //     child: Row(
                                    //       children: [
                                    //         Expanded(
                                    //           child: SizedBox(
                                    //             height: 110,
                                    //             child: Column(
                                    //               mainAxisAlignment:
                                    //                   MainAxisAlignment.start,
                                    //               crossAxisAlignment:
                                    //                   CrossAxisAlignment.start,
                                    //               children: [
                                    //                 Text(
                                    //                   item.name
                                    //                       .capitalizeWords(),
                                    //                   maxLines: 2,
                                    //                   overflow:
                                    //                       TextOverflow.ellipsis,
                                    //                   style: TextStyle(
                                    //                     color: Colors.black
                                    //                         .withOpacity(1),
                                    //                     fontWeight:
                                    //                         FontWeight.w600,
                                    //                   ),
                                    //                 ),
                                    //                 Text.rich(
                                    //                   TextSpan(
                                    //                       text: (item.price *
                                    //                               (1 +
                                    //                                   (markUpRate)))
                                    //                           .ceil()
                                    //                           .toAmount(),
                                    //                       style: TextStyle(
                                    //                           fontFamily: "",
                                    //                           color:
                                    //                               Colors.black,
                                    //                           fontWeight:
                                    //                               FontWeight
                                    //                                   .w500),
                                    //                       children: [
                                    //                         if (item.orderType >
                                    //                             1) ...{
                                    //                           TextSpan(
                                    //                               text:
                                    //                                   " ${item.orderType == 2 ? "Pre-order Only" : ""}",
                                    //                               style:
                                    //                                   TextStyle(
                                    //                                 color:
                                    //                                     orangePalette,
                                    //                                 fontWeight:
                                    //                                     FontWeight
                                    //                                         .w600,
                                    //                               ))
                                    //                         },
                                    //                       ]),
                                    //                 ),
                                    //               ],
                                    //             ),
                                    //           ),
                                    //         ),
                                    //         if (item.photoUrl.isNotEmpty &&
                                    //             !item.photoUrl.contains(
                                    //                 "placeholder")) ...{
                                    //           const Gap(10),
                                    //           Hero(
                                    //             tag: item.photoUrl,
                                    //             child: ClipRRect(
                                    //               borderRadius:
                                    //                   BorderRadius.circular(10),
                                    //               child: SizedBox(
                                    //                 width: 110,
                                    //                 height: 110,
                                    //                 child: Stack(
                                    //                   children: [
                                    //                     Positioned.fill(
                                    //                       child:
                                    //                           CachedNetworkImage(
                                    //                         imageUrl:
                                    //                             item.photoUrl,
                                    //                         fit: BoxFit.cover,
                                    //                         width: 110,
                                    //                         height: 110,
                                    //                       ),
                                    //                     ),
                                    //                     if (!item
                                    //                         .isAvailable) ...{
                                    //                       Positioned.fill(
                                    //                           child: Container(
                                    //                         color: Colors.black
                                    //                             .withOpacity(
                                    //                                 .1),
                                    //                         child: Center(
                                    //                           child: Container(
                                    //                             padding: const EdgeInsets
                                    //                                 .symmetric(
                                    //                                 horizontal:
                                    //                                     10,
                                    //                                 vertical:
                                    //                                     5),
                                    //                             decoration:
                                    //                                 BoxDecoration(
                                    //                               color: grey
                                    //                                   .darken()
                                    //                                   .withOpacity(
                                    //                                       .7),
                                    //                               borderRadius:
                                    //                                   BorderRadius
                                    //                                       .circular(
                                    //                                           20),
                                    //                             ),
                                    //                             child: Text(
                                    //                               "Not Available",
                                    //                               textAlign:
                                    //                                   TextAlign
                                    //                                       .center,
                                    //                               style: TextStyle(
                                    //                                   fontSize:
                                    //                                       9,
                                    //                                   fontWeight:
                                    //                                       FontWeight
                                    //                                           .w600,
                                    //                                   color: Colors
                                    //                                       .white),
                                    //                             ),
                                    //                           ),
                                    //                         ),
                                    //                       ))
                                    //                     }
                                    //                   ],
                                    //                 ),
                                    //               ),
                                    //             ),
                                    //           ),
                                    //         }
                                    //       ],
                                    //     ),
                                    //   ),
                                    // );
                                  },
                                  separatorBuilder: (_, x) =>
                                      Divider(color: grey.withOpacity(.5)),
                                  itemCount: e.items.length,
                                ),
                              ],
                            );
                          },
                          separatorBuilder: (_, i) =>
                              Divider(color: grey.lighten(.25), thickness: 5),
                          itemCount: widget.categorizedMenu.length,
                        ),
                        if (uncategorizedMenu.isNotEmpty) ...{
                          Divider(color: grey.lighten(.25), thickness: 5),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                child: Text(
                                  "Others",
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black,
                                  ),
                                ),
                              ),
                              const Gap(15),
                              ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 0,
                                ),
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemBuilder: (_, i) {
                                  final MenuItem item =
                                      widget.uncategoriedItems[i];
                                  return MenuCard(
                                    item: item,
                                    preorderDateTime: widget.preorderDateTime,
                                    markupRate: markUpRate,
                                  );
                                },
                                separatorBuilder: (_, i) =>
                                    Divider(color: grey.withOpacity(.3)),
                                itemCount: widget.uncategoriedItems.length,
                              ),
                            ],
                          ),
                        },
                      ],
                    );
                  },
                  error: (e, s) => Container(),
                  loading: () => SizedBox(
                    height: size.height - 400,
                    width: size.width,
                    child: Center(
                      child: CustomLoader(label: "Fetching menu", color: grey),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
