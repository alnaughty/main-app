import 'dart:convert';
import 'dart:io';

import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:http/http.dart' as http;
import 'package:nomnom/services/network.dart';

class CoinApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  static final Map<String, String> _headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer ${_cacher.getUserToken()}",
  };
  Future<int> shareCoins({required String email, required int amount}) async {
    try {
      final response = await http.post("${endpoint}client/share-points".toUri,
          headers: _headers,
          body: {
            "email": email,
            "amount": "$amount",
          });
      if (response.statusCode == 200) {
        final dec = json.decode(response.body);
        if (dec['receiver'] == null) {
          return -1;
        }
        return int.tryParse(dec['receiver']['id'].toString()) ?? -1;
      }
      return -1;
    } catch (e) {
      return -1;
    }
  }
}
