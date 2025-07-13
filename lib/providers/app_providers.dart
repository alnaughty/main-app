import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/models/app_remote_config.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/news.dart';
import 'package:nomnom/models/raw_category.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/providers/current_user_provider.dart';
import 'package:nomnom/providers/user_providers.dart';
import 'package:nomnom/services/api/app.dart';
import 'package:nomnom/services/api/news_api.dart';
import 'package:nomnom/services/api/store_api.dart';

final AppApi _api = AppApi();
final exploreCategoriesProvider = FutureProvider<List<RawCategory>>((
  ref,
) async {
  final List<RawCategory> res = [
    RawCategory(
      id: 1,
      name: "fast food",
      photoUrl:
          "https://back.nomnomdelivery.com/predefined_categories/20241120191026PSPUyk5wR8.jpeg",
    ),
  ];
  final List<RawCategory> cats = await _api.getPredefinedCategories();
  res.addAll(cats);
  return res;
});
final StoreApi _storeApi = StoreApi();
final navigationRestaurantFutureProvider =
    FutureProvider.family<List<MerchantWithCity>, int>((ref, serviceID) async {
      final currentLocation = ref.watch(currentLocationProvider);
      if (currentLocation == null) {
        return [];
      }
      final settings = await _api.areaSettings(city: currentLocation.city);
      if (settings != null) {
        ref.read(areaSettingsProvider.notifier).update((r) => settings);
      }
      final result = await _storeApi.search(
        city: currentLocation.city,
        serviceID: serviceID,
      );
      ref.read(navigationRestaurantProvider.notifier).update((r) => result);
      return result;
    });
final navigationRestaurantProvider = StateProvider<List<MerchantWithCity>>(
  (ref) => [],
);
final areaSettingsProvider = StateProvider<AreaSetting?>((ref) => null);
final addressChoiceProvider = StateProvider<List<UserAddress>?>((ref) => null);

final addressVisibilityProvider = StateProvider<bool>((ref) => false);
final cartLoadingProvider = StateProvider<bool>((ref) => false);
final newsFutureProvider = FutureProvider<List<NewsModel>>((ref) async {
  final u = ref.read(currentUserProvider);
  final NewsApi api = NewsApi();
  if (u == null) {
    return await api.publicSearch();
  }
  final address = ref.read(currentLocationProvider);
  // final currentCity = ref.read(currentCityProvider);
  if (address == null) {
    print("object");
    return [];
  }
  print("CITT ID: ${address.cityID}");
  final res = await api.search(address.cityID);
  print("NEWS: ${res.length}");
  return res;
});

final appRemoteConfigProvider = StateProvider<AppRemoteConfig>(
  (ref) => AppRemoteConfig.def,
);
