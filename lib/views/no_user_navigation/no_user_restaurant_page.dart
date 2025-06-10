import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/app/widgets/cart_button.dart';
import 'package:nomnom/app/widgets/debounced_textfield.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/search_menu_page.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/store_card.dart';

class NoUserRestaurantPage extends ConsumerStatefulWidget {
  const NoUserRestaurantPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _NoUserRestaurantPageState();
}

class _NoUserRestaurantPageState extends ConsumerState<NoUserRestaurantPage>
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

  static final StoreApi _api = StoreApi();

  final dataProvider = FutureProvider<List<MerchantWithCity>>((ref) async {
    final res = await _api.publicSearch(serviceID: 0);
    return res;
  });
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
    final res = ref.watch(dataProvider);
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
            res.when(
              data: (data) {
                if (data.isEmpty) {
                  return SizedBox(
                    height: size.height - 120,
                    child: Center(child: Text("No Restaurant found")),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "All restaurants",
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const Gap(10),
                      Column(
                        spacing: 15,
                        children: data.map((e) => StoreCard(store: e)).toList(),
                      ),
                    ],
                  ),
                );
              },
              error: (error, s) => Container(),
              loading: () => SizedBox(
                height: size.height - 120,
                child: Center(child: CircularProgressIndicator.adaptive()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
