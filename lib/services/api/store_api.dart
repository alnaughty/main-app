import 'dart:convert';
import 'dart:io';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/feedback/store_feedback.dart';
import 'package:nomnom/models/merchant/categorized_menu.dart';
import 'package:nomnom/models/merchant/menu_item.dart';
import 'package:nomnom/models/merchant/menu_item_details.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/merchant/merchant_details.dart';
import 'package:nomnom/models/merchant/promo.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/network.dart';
import 'package:http/http.dart';

class StoreApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  static final String? _accessToken = _cacher.getUserToken();
  final Map<String, String> headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer $_accessToken",
  };

  Future<MerchantDetails> publicDetails(int id) async {
    try {
      final response = await get(
        "${endpoint}merchant/$id/public/details".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        return MerchantDetails.fromMap(data['result']);
      }
      throw "Store not found";
    } catch (e, s) {
      throw e.toString();
    }
  }

  Future<List<MerchantWithCity>> publicSearch({
    required int serviceID,
    String? keyword,
    String? city,
  }) async {
    try {
      String url = "${endpoint}merchant/public/search?sort_by=id/desc";
      if (city != null) {
        url += "&city=${city.toLowerCase().replaceAll("city", "")}";
      }
      if (keyword != null) {
        url += "&keyword=$keyword";
      }

      final response = await get(url.toUri, headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List res = data as List;

        return res
            .where((e) => validateMapState(e['map_state']))
            .map((e) => MerchantWithCity.fromJson(e))
            .toList();
      }

      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<MerchantWithCity>> search({
    String? keyword,
    String? city,
    required int serviceID,
  }) async {
    try {
      String url = "${endpoint}merchant/search?sort_by=id/desc";

      if (city != null) {
        url += "&city=${city.toLowerCase().replaceAll("city", "")}";
      }
      if (keyword != null) {
        url += "&keyword=$keyword";
      }

      final response = await get(url.toUri, headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List res = data as List;

        return res
            .where(
              (e) =>
                  e['deleted_at'] == null && validateMapState(e['map_state']),
            )
            .map((e) => MerchantWithCity.fromJson(e))
            .toList();
      }
      return [];
    } catch (e, s) {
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
  Future<StoreFeedback> getRatingsAndFeedback(
    int id, {
    isPublic = false,
  }) async {
    try {
      return await get(
        "${endpoint}merchant/$id/${isPublic ? "public/" : ""}rating-and-feedbacks"
            .toUri,
        headers: headers,
      ).then((response) {
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final res = StoreFeedback.fromJson(data);

          return res;
        }

        return StoreFeedback(averageRating: 0, count: 0, feedbacks: []);
      });
    } catch (e, s) {
      return StoreFeedback(averageRating: 0, count: 0, feedbacks: []);
    }
  }

  Future<MerchantDetails> getDetails(int id, {bool isPublic = false}) async {
    try {
      final response = await get(
        "${endpoint}merchant/$id/${isPublic ? "public/" : ""}details".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        return MerchantDetails.fromMap(data['result']);
      }
      throw "Store not found";
    } catch (e, s) {
      throw e.toString();
    }
  }

  Future<MenuItemDetails?> getPublicMenuDetails(int id) async {
    try {
      final response = await get(
        "${endpoint}menuitems/$id/public/details".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        return MenuItemDetails.fromJson(data['result']);
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }

  Future<MenuItemDetails?> getMenuDetails(
    int id, {
    bool isPublic = false,
  }) async {
    try {
      final response = await get(
        "${endpoint}menuitems/$id/${isPublic ? "public/" : ""}details".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        return MenuItemDetails.fromJson(data['result']);
      }
      return null;
    } catch (e, s) {
      print("ERROR : $e $s");
      return null;
    }
  }

  Future<bool> checkPromo({
    required List<int> cartIds,
    required String promoCode,
  }) async {
    try {
      final response = await post(
        "${endpoint}promo/check-code".toUri,
        headers: headers,
        body: {"cart_ids": cartIds.join(','), "promo_code": promoCode},
      );
      final data = jsonDecode(response.body);
      if (data['error_key'] != null) {
        Fluttertoast.showToast(
          msg: data['error_key'].toString().capitalize().replaceAll("_", " "),
        );
      }
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<List<PromoModel>> getOngoingPromo({
    required List<int> ids,
    bool isPublic = false,
  }) async {
    try {
      final response = await get(
        "${endpoint}promo/${isPublic ? "public/" : ""}ongoing?is_news=0&merchant_ids=${ids.join(',')}"
            .toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List res = data['data'] as List;

        return res.map((e) => PromoModel.fromJson(e)).toList();
      }
      return [];
    } catch (e, s) {
      return [];
    }
  }

  static Future<MenuResult> getMenuStatic(int id, {isPublic = false}) async {
    try {
      print("MERCHANT$id");
      final response = await get(
        "${Network.endpointStatic}menuitems/${isPublic ? "public/" : ""}get-merchant?merchant_id=$id"
            .toUri,
        headers: {
          "Accept": "application/json",
          HttpHeaders.authorizationHeader: "Bearer $_accessToken",
        },
      );
      // print("RESPONSE: ${json.decode(response.body)}");
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("RESPONSE DATA $data");
        //
        return MenuResult.fromJson(data);
      }

      return MenuResult();
    } catch (e, s) {
      print("ERROR : $e $s");
      return MenuResult();
    }
  }

  Future<MenuResult> getMenu(int id, {isPublic = false}) async {
    try {
      print("MERCHANT$id");
      final response = await get(
        "${endpoint}menuitems/${isPublic ? "public/" : ""}get-merchant?merchant_id=$id"
            .toUri,
        headers: headers,
      );
      // print("RESPONSE: ${json.decode(response.body)}");
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("RESPONSE DATA $data");
        //
        return MenuResult.fromJson(data);
      }
      print(response.body);

      return MenuResult();
    } catch (e, s) {
      print("ERROR : $e $s");
      return MenuResult();
    }
  }

  Future<List<MenuItem>> publicSearchMenu({String? keyword}) async {
    try {
      String url = "${endpoint}menuitems/public/search?sort_by=id/desc";
      if (keyword != null) {
        url += "&keyword=$keyword";
      }
      final response = await get(
        url.toUri,
        headers: {"Accept": "application/json"},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List d = data['data'] as List;
        return d.map((e) => MenuItem.fromJson(e)).toList();
      }
      print(response.body);
      return [];
    } catch (e) {
      print("ERROR : $e");
      return [];
    }
  }

  Future<List<MenuItem>> searchMenu({
    String? keyword,
    bool? isPopular,
    bool? isAvailable,
    int? merchantID,
  }) async {
    try {
      String url =
          "${endpoint}menuitems/search?sort_by=id/desc&keyword=${keyword ?? ""}";
      if (isPopular != null) {
        url += "&is_popular=${isPopular ? 1 : 0}";
      }
      if (isAvailable != null) {
        url += "&is_available=${isAvailable ? 1 : 0}";
      }
      if (merchantID != null) {
        url += "&merchant_id=$merchantID";
      }
      // if (city != null) {
      //   url += "&city=$city";
      // }
      final response = await get(url.toUri, headers: headers);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print("DATA : $data");
        final List d;
        if (data is List) {
          d = data;
        } else if (data['data'] != null) {
          if (data['data'] is List) {
            d = data['data'] as List;
          } else {
            d = [];
          }
        } else {
          d = [];
        }
        // final List
        print("DECODED: $d");
        return d.map((e) => MenuItem.fromJson(e)).toList();
      }
      return [];
    } catch (e, s) {
      print("ERROR : $e $s");
      return [];
    }
  }
}
