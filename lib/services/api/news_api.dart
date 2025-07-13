import 'dart:convert';
import 'dart:io';

import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/news.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/network.dart';
import 'package:http/http.dart' as http;

class NewsApi with Network {
  static final DataCacher _cacher = DataCacher.instance;
  // ignore: prefer_final_fields
  static String? _accessToken = _cacher.getUserToken();
  final Map<String, String> headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer $_accessToken",
  };
  Future<List<NewsModel>> publicSearch() async {
    try {
      //
      final response = await http.get(
        "${endpoint}promo/public/ongoing?is_news=1".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final res = json.decode(response.body);
        final List data = res['data'];
        return data.map((e) => NewsModel.fromJson(e)).toList();
      }

      return [];
    } catch (e, s) {
      return [];
    }
  }

  Future<List<NewsModel>> search(int city) async {
    try {
      final response = await http.get(
        "${endpoint}promo/ongoing?is_news=1&map_city_id=$city".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final res = json.decode(response.body);
        final List data = res['data'];
        return data.map((e) => NewsModel.fromJson(e)).toList();
      }

      return [];
    } catch (e, s) {
      print("ERROR :$e $s");
      return [];
    }
  }
}
