import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/cart_button.dart';
import 'package:nomnom/app/widgets/custom_carousel.dart';
import 'package:nomnom/app/widgets/debounced_textfield.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/search_menu_page.dart';

class NoUserHomePage extends ConsumerStatefulWidget {
  const NoUserHomePage({super.key, required this.onIndexChange});
  final ValueChanged<int> onIndexChange;
  @override
  ConsumerState<NoUserHomePage> createState() => _NoUserHomePageState();
}

class _NoUserHomePageState extends ConsumerState<NoUserHomePage>
    with ColorPalette {
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  String? currentCity;
  Future<void> initLocation() async {
    await _locationPermission.onGrantedCallback(
      addressCallback: (city) {
        setState(() {
          currentCity = city.city;
        });
        ref.read(currentLocationProvider.notifier).update((state) => city);
        ref.read(defaultAddressIdProvider.notifier).update((r) => city.id);
        _firebase.listenToActiveRiders(cityName: city.city).listen((ondata) {
          ref
              .read(currentActiveRidersStateProvider.notifier)
              .update((r) => ondata);
        });
      },
    );
  }

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await initLocation();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              // padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: orangePalette,
                // image: const DecorationImage(
                //   fit: BoxFit.cover,
                //   image: AssetImage(
                //     "assets/images/vector_background.png",
                //   ),
                // ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      "assets/images/vector_background.png",
                      color: Colors.white.withOpacity(.5),
                      fit: BoxFit.cover,
                    ),
                  ),
                  Column(
                    children: [
                      PreferredSize(
                        preferredSize: Size.fromHeight(56),
                        child: AppBar(
                          automaticallyImplyLeading: false,
                          iconTheme: IconThemeData(color: Colors.white),
                          backgroundColor: Colors.transparent,
                          elevation: 0,
                          title: Row(
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (currentCity == null) ...{
                                    Text(
                                      "Select location",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      "No location, please select or add",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w500,
                                        color: Colors.white,
                                      ),
                                    ),
                                  } else ...{
                                    Text(
                                      "Current Location",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: size.width * .35,
                                      ),
                                      child: Text(
                                        currentCity!.capitalizeWords(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  },
                                ],
                              ),
                            ],
                          ),
                          centerTitle: false,
                          actions: [
                            CartButton(
                              badgeColor: red,
                              mainColor: Colors.black,
                              textColor: Colors.white,
                            ),
                            const Gap(10),
                          ],
                        ),
                      ),
                      const Gap(10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: DebouncedTextField(
                          textColor: Colors.white,
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.white.withOpacity(1),
                          ),
                          hintText: "Search for stores/menu",
                          onDebouncedChange: (text) {
                            if (text.isEmpty) return;

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => SearchMenuPage(
                                  keyword: text,
                                  classification: null,
                                  type: -1,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const Gap(15),
                    ],
                  ),
                ],
              ),
            ),
            const Gap(25),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 0),
              child: Column(
                children: [
                  CustomCarousel(),
                  const Gap(5),
                  // LoginButton(
                  //   paddingPercentage: 0,
                  // ),
                  // const Gap(20),
                  GestureDetector(
                    onTap: () {
                      widget.onIndexChange(1);
                      // context.push(
                      //   '/navigation-page/restaurant-listing-page/1/$appbarTag',
                      // );
                    },
                    child: SizedBox(
                      width: double.infinity,
                      height: 150,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 20,
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: orangePalette,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "nom nom",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          height: 1,
                                        ),
                                      ),
                                      Text(
                                        "Food Delivery",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 22,
                                          height: 1,
                                        ),
                                      ),
                                      Text(
                                        "We deliver your cravings",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Text(
                                    "Please login",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            bottom: 10,
                            child: Image.asset(
                              "assets/images/food_delivery.png",
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Gap(5),
                  GestureDetector(
                    onTap: () {
                      widget.onIndexChange(2);
                      // Fluttertoast.showToast(msg: "Coming Soon");
                      // context.push(
                      //   '/navigation-page/restaurant-listing-page/2/$appbarTag',
                      // );
                    },
                    child: SizedBox(
                      width: double.infinity,
                      height: 150,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 20,
                            bottom: 0,
                            left: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: orangePalette,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    "nom nom",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      height: 1,
                                    ),
                                  ),
                                  Text(
                                    "Pabili",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 22,
                                      height: 1,
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(
                                    "Coming Soon",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: Image.asset(
                              "assets/images/pabili.png",
                              height: 120,
                              fit: BoxFit.fitHeight,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
