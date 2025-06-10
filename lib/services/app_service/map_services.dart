import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nomnom/models/location/whitelist_location_model.dart';

class MapServices {
  static WhitelistLocationModel? getWhitelist(
      LatLng location, final List<WhitelistLocationModel> whitelist) {
    // final whitelist = ref.read(whiteListStateProvider);
    if (whitelist.isEmpty) return null;
    for (final model in whitelist) {
      if (_isPointInPolygon(location, model.coordinates)) {
        return model;
      }
    }
    return null;
  }

  static WhitelistLocationModel? get(
      LatLng location, final List<WhitelistLocationModel> whitelist) {
    // final whitelist = ref.read(whiteListStateProvider);
    if (whitelist.isEmpty) return null;
    for (final model in whitelist) {
      if (_isPointInPolygon(location, model.coordinates)) {
        return model;
      }
    }
    return null;
  }

  static bool _isPointInPolygon(LatLng point, List<LatLng> polygon) {
    int intersectCount = 0;
    for (int j = 0; j < polygon.length - 1; j++) {
      final p1 = polygon[j];
      final p2 = polygon[j + 1];
      if (_rayCastIntersect(point, p1, p2)) {
        intersectCount++;
      }
    }
    return (intersectCount % 2 == 1); // odd = inside
  }

  static bool _rayCastIntersect(LatLng point, LatLng vertA, LatLng vertB) {
    final double aY = vertA.latitude;
    final double bY = vertB.latitude;
    final double aX = vertA.longitude;
    final double bX = vertB.longitude;
    final double pY = point.latitude;
    final double pX = point.longitude;

    if ((aY > pY && bY > pY) || (aY < pY && bY < pY) || (aX < pX && bX < pX)) {
      return false;
    }

    double m = (bY - aY) / (bX - aX);
    double x = (pY - aY) / m + aX;

    return x > pX;
  }
}
