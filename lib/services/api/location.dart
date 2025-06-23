import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/network.dart';

class LocationApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  static String? accessToken = _cacher.getUserToken();
  final Map<String, String> headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer $accessToken",
  };
  Future<CityLocationModel?> getCityByName(String name) async {
    try {
      final response = await http.get(
        "${endpoint}location/city/by-name?city=$name".toUri,
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        return CityLocationModel.fromJson(data['city']);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<List<CityBrgyLocationModel>> getBrgys(int cityID) async {
    try {
      final response = await http.get(
        "${endpoint}location/city/barangays?city=$cityID&sort_by=name/asc"
            .toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List val = data as List;
        return val
            .where((e) => e['is_whitelists'])
            .map((e) => CityBrgyLocationModel.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }
}

class CityBrgyLocationModel {
  final int id;
  final String name, text;
  const CityBrgyLocationModel({
    required this.id,
    required this.name,
    required this.text,
  });
  factory CityBrgyLocationModel.fromJson(Map<String, dynamic> json) {
    return CityBrgyLocationModel(
      id: json['id'],
      name: json['name'].toString().pascalToNormal(),
      text: json['text'],
    );
  }
  Map<String, dynamic> toJson() => {"text": text, "id": id, "name": name};

  @override
  String toString() => "${toJson()}";
}

class CityLocationModel {
  final int id, stateID;
  final String name;
  final List<int> mergeOn;
  const CityLocationModel({
    required this.id,
    required this.name,
    required this.stateID,
    required this.mergeOn,
  });
  factory CityLocationModel.fromJson(Map<String, dynamic> json) =>
      CityLocationModel(
        mergeOn: json['merge_on'] == null
            ? [int.parse(json['id'].toString())]
            : json['merge_on']
                  .toString()
                  .replaceAll(
                    RegExp(r'[\[\]\s]'),
                    '',
                  ) // Removes [, ], and spaces
                  .split(',')
                  .where((e) => e.isNotEmpty) // Avoid empty strings
                  .map((e) => int.parse(e))
                  .toList(),
        name: json['name'].toString().pascalToNormal(),
        id: json['id'],
        stateID: json['map_state_id'],
      );
  Map<String, dynamic> toJson() => {
    "state_id": stateID,
    "id": id,
    "name": name,
  };

  @override
  String toString() => "${toJson()}";
}
