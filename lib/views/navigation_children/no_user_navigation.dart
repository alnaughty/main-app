import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/app/mixins/color_palette.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/store_api.dart';
import 'package:nomnom/services/app_service/location_permission.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/views/navigation_children/drawer_children/orders_page.dart';
import 'package:nomnom/views/navigation_children/pabili/pabili_main.dart';
import 'package:nomnom/views/no_user_navigation/no_user_home.dart';
import 'package:nomnom/views/no_user_navigation/no_user_restaurant_page.dart';

class NoUserNavigationPage extends ConsumerStatefulWidget {
  const NoUserNavigationPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _NoUserNavigationPageState();
}

class _NoUserNavigationPageState extends ConsumerState<NoUserNavigationPage>
    with ColorPalette {
  late final NomnomLocationPermission _locationPermission =
      NomnomLocationPermission.instance;
  static final FirebaseFirestoreSupport _firebase = FirebaseFirestoreSupport();
  static final StoreApi _api = StoreApi();
  final stores = FutureProvider<List<MerchantWithCity>>((ref) {
    return [];
  });

  Future<void> initialLocation() async {
    await _locationPermission.onGrantedCallback(addressCallback: (city) {
      ref.read(currentLocationProvider.notifier).update(
            (state) => city,
          );
      ref.read(defaultAddressIdProvider.notifier).update((r) => city.id);
      _firebase.listenToActiveRiders(cityName: city.city).listen((ondata) {
        ref
            .read(currentActiveRidersStateProvider.notifier)
            .update((r) => ondata);
      });
    });
  }

  late final List<Widget> _contents = [
    NoUserHomePage(
      onIndexChange: (i) async {
        setState(() {
          currentIndex = i;
        });
        await _contrller.animateToPage(i,
            duration: 600.ms, curve: Curves.linearToEaseOut);
      },
    ),
    NoUserRestaurantPage(),
    PabiliMain(),
    OrdersPage(
      returnable: false,
      changeNav: (int i) async {
        setState(() {
          currentIndex = i;
        });
        await _contrller.animateToPage(i,
            duration: 600.ms, curve: Curves.linearToEaseOut);
      },
    ),
  ];
  int currentIndex = 0;
  late final PageController _contrller =
      PageController(initialPage: currentIndex);

  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await initialLocation();
    });
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView.builder(
        physics: const NeverScrollableScrollPhysics(),
        controller: _contrller,
        itemBuilder: (_, i) => _contents[i],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        selectedItemColor: orangePalette,
        showUnselectedLabels: true,
        showSelectedLabels: true,
        selectedLabelStyle: TextStyle(
          color: orangePalette,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        unselectedLabelStyle: TextStyle(
          color: Color(0xFF110000).withOpacity(.3),
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        unselectedItemColor: Color(0xFF110000).withOpacity(.3),
        onTap: (e) async {
          setState(() {
            currentIndex = e;
          });
          await _contrller.animateToPage(e,
              duration: 600.ms, curve: Curves.linearToEaseOut);
        },
        currentIndex: currentIndex,
        items: [
          BottomNavigationBarItem(
              icon: ImageIcon(
                AssetImage("assets/icons/home2.png"),
              ),
              label: "Home"),
          BottomNavigationBarItem(
              icon: ImageIcon(
                AssetImage("assets/icons/food.png"),
              ),
              label: "Food"),
          BottomNavigationBarItem(
              icon: ImageIcon(
                AssetImage("assets/icons/bag.png"),
              ),
              label: "Pabili"),
          BottomNavigationBarItem(
              icon: ImageIcon(
                AssetImage("assets/icons/orders.png"),
              ),
              label: "Orders"),
        ],
      ),
    );
  }
}
