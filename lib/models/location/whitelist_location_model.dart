import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/services/api/location.dart';

class WhitelistLocationModel {
  final int id;
  final int mapCityId;
  final String gid3;
  final String name;
  final List<LatLng> coordinates;

  WhitelistLocationModel({
    required this.id,
    required this.mapCityId,
    required this.gid3,
    required this.name,
    required this.coordinates,
  });
  factory WhitelistLocationModel.fromJson(Map<String, dynamic> json) {
    final geometry = json['geometry'];
    List<LatLng> extractedCoords = [];

    if (geometry != null && geometry['coordinates'] != null) {
      final List coordinates = geometry['coordinates'];
      extractedCoords = coordinates.first.first.map<LatLng>((point) {
        return LatLng(point[1], point[0]); // GeoJSON format is [lng, lat]
      }).toList();
    }
    return WhitelistLocationModel(
      id: json['id'],
      mapCityId: json['map_city_id'] ?? 0,
      gid3: json['gid_3'],
      name: json['name'].toString().pascalToNormal(),
      coordinates: extractedCoords,
    );
  }
  CityBrgyLocationModel toBrgyModel() => CityBrgyLocationModel(
      id: id, name: name.pascalToNormal(), text: name.pascalToNormal());

  // static List<double> _extractFlattenedCoordinates(Map<String, dynamic> json) {
  //   return [];
  //   // final Map? geometry = json['map_barangay']['geometry'] as Map?;
  //   // if (geometry == null) return [];
  //   // final List coordinates = geometry['coordinates'] as List;

  //   // // Get the last polygon
  //   // final List lastPolygon = coordinates.last.first;

  //   // return lastPolygon.expand<double>((point) => point.cast<double>()).toList();
  // }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'map_city_id': mapCityId,
      'gid_3': gid3,
      'name': name,
      'geometry': {
        'type': 'MultiPolygon',
        'coordinates': coordinates,
      },
    };
  }

  @override
  String toString() => "${toJson()}";
}
