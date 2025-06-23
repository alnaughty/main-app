import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/firebase_coin.dart';
import 'package:nomnom/models/firebase_rider_schedule.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/services/api/cart_api.dart';
import 'package:nomnom/services/api/location.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';

final currentCityFutureProvider = FutureProvider.family<void, String>((
  ref,
  n,
) async {
  final curr = ref.read(currentCityProvider);
  ref.keepAlive();
  if (curr != null) {
    final double percentage = n.toLowerCase().similarityPercentage(
      curr.name.toLowerCase(),
    );
    if (percentage <= 30) {
      //
      final res = await _api.getCityByName(n.toLowerCase());
      ref.read(currentCityProvider.notifier).update((r) => res);
    } else {
      return;
    }
  }
  final res = await _api.getCityByName(n.toLowerCase());
  ref.read(currentCityProvider.notifier).update((r) => res);
  return;
});
final currentCityProvider = StateProvider<CityLocationModel?>((ref) => null);

final FirebaseFirestoreSupport _supp = FirebaseFirestoreSupport();
final LocationApi _api = LocationApi();
final currentLocationProvider = StateProvider<UserAddress?>((ref) {
  return null;
});
final StateProvider<int?> defaultAddressIdProvider = StateProvider<int?>(
  (ref) => null,
);
// final selectedLocationProvider = StateProvider<UserAddress?>((ref) => null);
final currentActiveRiders =
    FutureProvider.autoDispose<List<FireActiveSchedule>>((ref) async {
      final address = ref.read(currentLocationProvider);
      if (address == null) {
        // Fluttertoast.showToast(msg: "Please enable your location");
        throw "Address not set";
      }
      // String val;
      final res = await _api.getCityByName(address.city.toLowerCase());
      print("rider result : ${res!.id}");
      // final val = await _api.getCityByName(address.city.toLowerCase());
      // if (val == null) {
      //   return [];
      // }
      ref.read(currentCityProvider.notifier).update((r) => res);
      final result = await _supp.getActiveRiders(cityID: res.id);

      print("RIDER RESULT : $result");

      ref.read(currentActiveRidersStateProvider.notifier).update((r) => result);
      return result;
    });
final currentActiveRidersStateProvider =
    StateProvider<List<FireActiveSchedule>>((ref) => []);

// final OrderApi _orderApi = OrderApi();
// final AuthApi _authApi = AuthApi();
// final futureCartProvider = FutureProvider<void>((ref) async {
//   final CartApi cartApi = CartApi();
//   final result = await cartApi.get();
//   ref.read(currentUserCartProvider.notifier).update(result);
//   return;
// });

// final clientPointProvider = StateProvider<double>((ref) => 0.0);
final clientPointProvider = StateProvider<FirebaseCoin>(
  (ref) => FirebaseCoin(),
);

final currentUserCartProvider =
    StateNotifierProvider<CurrentUserCartNotifier, List<CartModel>>(
      (ref) => CurrentUserCartNotifier([]),
    );

class CurrentUserCartNotifier extends StateNotifier<List<CartModel>> {
  CurrentUserCartNotifier(super.state);
  void update(List<CartModel> m) {
    state = m;
  }

  reset() {
    state = [];
  }
}
