import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/cart/delivery_pricing.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/cart/quotation_model.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/online_payment.dart';
import 'package:nomnom/models/user/rider_firestore.dart';
import 'package:nomnom/models/user/user_address.dart';
import 'package:nomnom/services/data_cacher.dart';
import 'package:nomnom/services/firebase/firebase_firestore_support.dart';
import 'package:nomnom/services/network.dart';
import 'package:http/http.dart' as http;

class CartApi extends Network {
  static final DataCacher _cacher = DataCacher.instance;
  static final String? _accessToken = _cacher.getUserToken();
  final Map<String, String> headers = {
    "Accept": "application/json",
    HttpHeaders.authorizationHeader: "Bearer $_accessToken",
  };

  // Future<List<CartModel>> get() async {
  //   try {
  //     final response = await http.get(
  //       "${endpoint}cart/account".toUri,
  //       headers: headers,
  //     );
  //     if (response.statusCode == 200) {
  //       final data = jsonDecode(response.body);
  //       final List jsonData = (data);
  //       final groupedData = jsonData
  //           .fold<Map<int, List<Map<String, dynamic>>>>({}, (acc, item) {
  //         final merchantId = item['merchant_id'];
  //         acc.putIfAbsent(merchantId, () => []).add(item);
  //         return acc;
  //       });

  //       final res = groupedData.entries.map((entry) {
  //         final merchantData =
  //             entry.value.first; // Get representative merchant data
  //
  //         final MerchantWithCity merchant =
  //             MerchantWithCity.fromJson(merchantData['merchant']);
  //         // final merchant = Merchant(
  //         //   id: merchantData['merchant_id'],
  //         //   name: merchantData['merchant_name'],
  //         // );

  //         final cartItems =
  //             entry.value.map((item) => CartItem.fromJson(item)).toList();

  //         return CartModel(
  //           merchant: merchant,
  //           items: cartItems,
  //         );
  //       }).toList();
  //       return res;
  //     }
  //
  //     return [];
  //   } catch (e, s) {
  //
  //     return [];
  //   }
  // }
  Future<bool> checkRider({
    required int merchantID,
    required List<int> riderIds,
  }) async {
    try {
      final response = await http.post(
        "${endpoint}quotation/check-available-riders".toUri,
        body: {
          "rider_ids": riderIds.join(','),
          "merchant_id": merchantID.toString(),
        },
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final int count = data['available_riders_count'] ?? 0;
        return count > 0;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> add({
    required int menuItemID,
    required int quantity,
    String? instruction,
    required double markupRate,
    required double subtotal,
    required List<SelectedOptionCat> optionSelection,
    required int orderType,
    int? variationId,
  }) async {
    try {
      double basePrice = subtotal / (1 + markupRate);
      double markupAmount = (subtotal - basePrice);

      final Map<String, String> body = {
        "menu_item_id": "$menuItemID",
        "quantity": "$quantity",
        "price": subtotal.toStringAsFixed(2),
        "markup_amount": markupAmount.toString(),
        "markup_rate": "$markupRate",
        "special_instructions": instruction ?? "",
        "options": json.encode(optionSelection.map((e) => e.toJson()).toList()),
        "main_type": "$orderType",
        if (variationId != null) ...{"variation_id": "$variationId"},
      };
      final response = await http.post(
        "${endpoint}cart/save".toUri,
        body: body,
        headers: headers,
      );
      print(body);
      print(response.body);
      if (response.statusCode == 200) {
        await Fluttertoast.showToast(
          msg: "Added to cart",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.CENTER,
        );
      }

      return response.statusCode == 200;
    } catch (e, s) {
      return false;
    }
  }

  Future<bool> updateQuantity(int id, int newQuantity) async {
    try {
      final FirebaseFirestoreSupport _firestore = FirebaseFirestoreSupport();
      final response = await http.put(
        "${endpoint}cart/$id/update-quantity?quantity=$newQuantity".toUri,
        headers: headers,
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200) {
        await _firestore.updateCartItemQuantity(id, newQuantity);

        Fluttertoast.showToast(
          msg: "Item quantity updated",
          gravity: ToastGravity.CENTER,
        );

        return true;
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> delete(int id) async {
    try {
      final response = await http.delete(
        "${endpoint}cart/$id/delete".toUri,
        headers: headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        Fluttertoast.showToast(
          msg: "Item removed from cart",
          gravity: ToastGravity.CENTER,
        );
        final bool res = data['result'] == 1;
      }
      return false;
      // return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<QuotationModel?> checkout({
    required int merchantId,
    required List<int> cartIds,
    required bool isPickup,
    required bool isPreorder,
    required DateTime deliveryDate,
    required TimeOfDay deliveryTime,
    required bool hasUtensils,
    required DeliveryPricing pricing,
    required double points,
    required List<RiderOpinion> riderPredictions,
    required bool isForFriend,
    required GeoPoint storeLocation,
    required GeoPoint deliveryPoint,
    required UserAddress address,
    required String? landmark,
    required String note,
    required String name,
    required String lastname,
    required String middlename,
    required String mobileNumber,
    required bool isFriendPay,
    required String paymentMethod,
  }) async {
    try {
      final Map<String, dynamic> body = {
        "payment": paymentMethod,
        "cart_ids": cartIds.join(','),
        "is_friend_pay": "${isFriendPay ? 1 : 0}",
        "is_pick_up": "${isPickup ? 1 : 0}",
        "is_preorder": "${isPreorder ? 1 : 0}",
        "preorder_delivery_date": deliveryDate.toIso8601String(),
        "preorder_delivery_time": "${deliveryTime.hour}:${deliveryTime.minute}",
        "has_utensils": "${hasUtensils ? 1 : 0}",
        "points": "$points",
        "rider_predictions": jsonEncode(
          riderPredictions.map((e) => e.toJson()).toList(),
        ),
        "delivery_details": jsonEncode([
          {"merchant_id": merchantId, "fee": pricing.deliveryFee},
        ]),
        "total": pricing.total.toStringAsFixed(2),
        "is_for_friend": "${isForFriend ? 1 : 0}",
        "destination": "${deliveryPoint.latitude},${deliveryPoint.longitude}",
        "pickup_location":
            "${storeLocation.latitude},${storeLocation.longitude}",
        "street": address.pinned,
        "barangay": address.barangay,
        "city": address.city,
        "state": address.state,
        "country": address.country,
        "address": address.title.toLowerCase() == 'current location'
            ? address.pinned
            : "${address.addressLine}, ${address.barangay}, ${address.city}, ${address.state}",
        "landmark": landmark ?? "N/A",
        "note": note,
        "recipient_firstname": name,
        "recipient_middlename": middlename,
        "recipient_lastname": lastname,
        "mobile_number": mobileNumber,
      };
      if (pricing.promoCode.isNotEmpty) {
        body.addAll({"promo_code": pricing.promoCode});
      }
      final response = await http.post(
        "${endpoint}quotation/food-delivery/new".toUri,
        headers: headers,
        body: body,
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return QuotationModel.fromJson(data['quotation']);
      }
      if (data['error']) {
        Fluttertoast.showToast(
          msg: data['error_key'].toString().snakeToNormal().capitalizeWords(),
          gravity: ToastGravity.CENTER,
        );
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }

  Future<bool> codPayment(int quotation) async {
    try {
      final String url = "${endpoint}payment/cod/pay?quotation_id=$quotation";
      final response = await http.post(url.toUri, headers: headers);
      if (response.statusCode == 200) {
        // Fluttertoast.showToast(msg: "Your order is for COD");
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<OnlinePayment?> onlinePayment({
    required int merchantId,
    required List<int> cartIds,
    required bool isPickup,
    required bool isPreorder,
    required DateTime deliveryDate,
    required TimeOfDay deliveryTime,
    required bool hasUtensils,
    required DeliveryPricing pricing,
    required double points,
    required List<RiderOpinion> riderPredictions,
    required bool isForFriend,
    required GeoPoint storeLocation,
    required GeoPoint deliveryPoint,
    required UserAddress address,
    required String landmark,
    required String note,
    required String name,
    required String lastname,
    required String middlename,
    required String mobileNumber,
    required bool isFriendPay,
    required double amount,
  }) async {
    try {
      final Map<String, dynamic> body = {
        "cart_ids": cartIds.join(','),
        "is_friend_pay": "${isFriendPay ? 1 : 0}",
        "is_pick_up": "${isPickup ? 1 : 0}",
        "is_preorder": "${isPreorder ? 1 : 0}",
        "preorder_delivery_date": deliveryDate.toIso8601String(),
        "preorder_delivery_time": "${deliveryTime.hour}:${deliveryTime.minute}",
        "has_utensils": "${hasUtensils ? 1 : 0}",
        "points": "$points",
        "rider_predictions": jsonEncode(
          riderPredictions.map((e) => e.toJson()).toList(),
        ),
        "delivery_details": jsonEncode([
          {"merchant_id": merchantId, "fee": pricing.deliveryFee},
        ]),
        "is_for_friend": "${isForFriend ? 1 : 0}",
        "destination": "${deliveryPoint.latitude},${deliveryPoint.longitude}",
        "pickup_location":
            "${storeLocation.latitude},${storeLocation.longitude}",
        "street": address.pinned,
        "barangay": address.barangay,
        "city": address.city,
        "state": address.state,
        "country": address.country,
        "address": address.addressLine,
        "landmark": landmark,
        "note": note,
        "recipient_firstname": name,
        "recipient_middlename": middlename,
        "recipient_lastname": lastname,
        "mobile_number": mobileNumber,
        "amount": amount.toStringAsFixed(2),
      };
      if (pricing.promoCode.isNotEmpty) {
        body.addAll({"promo_code": pricing.promoCode});
      }
      final String url = "${endpoint}payment/dragonpay";
      final response = await http.post(url.toUri, headers: headers, body: body);
      if (response.statusCode == 200) {
        final res = json.decode(response.body);

        Fluttertoast.showToast(
          msg: "Connecting to provider",
          gravity: ToastGravity.CENTER,
        );
        return OnlinePayment.fromJson(res['result']);
      } else {
        final res = json.decode(response.body);
      }
      return null;
    } catch (e, s) {
      return null;
    }
  }
}
