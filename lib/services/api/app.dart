import 'dart:convert';
import 'dart:io';

import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/location/whitelist_location_model.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/raw_category.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/network.dart';
import 'package:http/http.dart';

class AppApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  static final String? _accessToken = _cacher.getUserToken();
  final Map<String, String> headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer $_accessToken",
  };

  Future<AreaSetting?> areaSettings({required String city}) async {
    try {
      city = city.toLowerCase().replaceAll("city", "").trim();
      final String url = "${endpoint}parameter/get-settings-city?city=$city";
      final response = await get(url.toUri, headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final res = AreaSetting.fromJson(data);
        return res;
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }

  Future<List<WhitelistLocationModel>> getWhiteList() async {
    try {
      final response = await get(
        "${endpoint}whitelist/search?status=1".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final result = data['data'] as List;

        return result
            .map((e) => WhitelistLocationModel.fromJson(e['map_barangay']))
            .toList();
      }
      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<RawCategory>> getPredefinedCategories() async {
    try {
      final response = await get(
        "${endpoint}category/main-categories?sort_by=name/asc".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final result = data['data'] as List;
        return result.map((e) => RawCategory.fromJson(e)).toList();
      }
      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<MerchantWithCity>> searchByClass(int classID) async {
    try {
      final respo = await get(
        "${endpoint}category/stores-main-categories?classification_id=$classID"
            .toUri,
        headers: headers,
      );
      if (respo.statusCode == 200) {
        final data = json.decode(respo.body);
        final List res = data['data'];

        return res
            .where(
              (e) =>
                  e['deleted_at'] == null &&
                  (e['map_state'] != null && validateMapState(e['map_state'])),
            )
            .map((e) => MerchantWithCity.fromJson(e))
            .toList();
      }
      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<MerchantWithCity>> fastfood(String city) async {
    try {
      final respo = await get(
        "${endpoint}category/fastfoods?city=$city".toUri,
        headers: headers,
      );
      if (respo.statusCode == 200) {
        final data = json.decode(respo.body);
        final List res = data['data'];
        return res
            .where(
              (e) =>
                  e['deleted_at'] == null &&
                  (e['map_state'] != null && validateMapState(e['map_state'])),
            )
            .map((e) => MerchantWithCity.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  bool validateMapState(Map<String, dynamic> mapState) =>
      mapState.containsKey('id') &&
      mapState['id'] != null &&
      mapState['id'].toString().isNotEmpty &&
      mapState.containsKey('name') &&
      mapState['name'] != null &&
      mapState['name'].toString().isNotEmpty;
}
