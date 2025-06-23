import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/merchant/categorized_promo.dart';
import 'package:nomnom/models/merchant/promo.dart';
import 'package:nomnom/models/user/rider_firestore.dart';

// extension LISTPARSER on List<double>{
//   List<>
// }
extension PARSER on List<PromoModel> {
  String mapPromoTypeToString(int promoType) {
    switch (promoType) {
      case 1:
        return "Free Delivery";
      case 2:
        return "Order Discount";
      case 3:
        return "Total Order Discount";
      default:
        return "Unknown Type";
    }
  }

  List<CategorizedPromoModel> categorize() {
    final Map<int, List<PromoModel>> groupedPromos = {};
    // Group promos by promoType
    for (var promo in this) {
      if (!groupedPromos.containsKey(promo.promoType)) {
        groupedPromos[promo.promoType] = [];
      }
      groupedPromos[promo.promoType]!.add(promo);
    }
    return groupedPromos.entries.map((entry) {
      final promoType = entry.key;
      return CategorizedPromoModel(
        promoType: promoType,
        promoTypeString: mapPromoTypeToString(promoType),
        promos: entry.value,
      );
    }).toList();
  }
}

extension TAKER on List<RiderFirestore> {
  // Radius of Earth in kilometers
  static const double _radius = 6371.0; // In kilometers
  double _haversine(double lat1, double lon1, double lat2, double lon2) {
    var dLat = _toRadians(lat2 - lat1);
    var dLon = _toRadians(lon2 - lon1);

    var a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    var c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return _radius * c; // Distance in kilometers
  }

  double _toRadians(double degree) {
    return degree * (pi / 180.0);
  }

  List<RiderOpinion> getTop3({required GeoPoint storePoint}) {
    // Calculate the distance for each rider and sort them
    var sortedRiders = map((rider) {
      var distance = _haversine(
        storePoint.latitude,
        storePoint.longitude,
        rider.coordinates.latitude,
        rider.coordinates.longitude,
      );
      // {'rider': rider, 'distance': distance}
      return RiderOpinion(distance: distance, riderId: rider.riderId);
    }).toList();
    // Sort riders by distance
    sortedRiders.sort((a, b) => a.distance.compareTo(b.distance));

    // Take the top 3 nearest riders
    final List<RiderOpinion> top3Riders = sortedRiders.map((e) => e).toList();

    return top3Riders;
  }
}

extension CHECKER on List<SelectedOptionCat> {
  bool isSameWith(List<SelectedOptionCat> list) {
    if (length != list.length) return false;
    for (int i = 0; i < list.length; i++) {
      bool isSameID = this[i].id == list[i].id;
      if (!isSameID || (this[i].options.length != list[i].options.length)) {
        return false;
      }
      for (int j = 0; j < this[i].options.length; j++) {
        if (this[i].options[j].id != list[i].options[j].id) return false;
        if (this[i].options[j].suboption?.id !=
            list[i].options[j].suboption?.id) {
          return false;
        }
      }

      // if (this[i] != list[i]) return false;
    }
    return true;
  }
}
