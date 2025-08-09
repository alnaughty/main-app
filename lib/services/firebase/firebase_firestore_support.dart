import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:nomnom/app/extensions/date_ext.dart';
import 'package:nomnom/app/widgets/platform_online_payment_button.dart';
import 'package:nomnom/models/app_remote_config.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/cart_model.dart';
import 'package:nomnom/models/cart/order_model.dart';
import 'package:nomnom/models/chatroom.dart';
import 'package:nomnom/models/firebase_coin.dart';
import 'package:nomnom/models/firebase_rider_schedule.dart';
import 'package:nomnom/models/merchant/merchant.dart';
import 'package:nomnom/models/merchant/merchant_with_city.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';
import 'package:nomnom/models/settings/area_settings.dart';
import 'package:nomnom/models/user/rider_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart' as fs;
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/place_order_page.dart';

class FirebaseFirestoreSupport {
  // final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final cartCollection = FirebaseFirestore.instance.collection('cart-data');
  final riderCollection = FirebaseFirestore.instance.collection(
    'rider-location',
  );
  final orderCollection = FirebaseFirestore.instance.collection('order-data');
  final remoteConfigCollection = FirebaseFirestore.instance.collection(
    'app_remote_config',
  );
  final activeRidersCollection = FirebaseFirestore.instance.collection(
    'rider-activated-schedule',
  );
  final fcmTokenCollection = FirebaseFirestore.instance.collection(
    'fcm-tokens',
  );
  final chatroomCollection = FirebaseFirestore.instance.collection(
    'order-chatroom',
  );
  Future<void> updateETA(String refcode, double eta) async {
    await orderCollection.doc(refcode).set({
      "eta": eta,
    }, SetOptions(merge: true));
  }

  Future<DeliveryModel?> getRealtimeData({
    required String referenceCode,
  }) async {
    DocumentSnapshot doc = await orderCollection.doc(referenceCode).get();
    DeliveryModel? delivery = DeliveryModel.fromFirestore(
      doc.data() as Map<String, dynamic>,
    );
    return delivery;
  }

  Stream<DeliveryModel?> listenToSpecificItem({required String referenceCode}) {
    return orderCollection.doc(referenceCode).snapshots().map((snapshot) {
      if (snapshot.exists) {
        return DeliveryModel.fromFirestore(snapshot.data()!);
      } else {
        return null;
      }
    });
  }

  Stream<List<FireActiveSchedule>> listenToActiveRiders({
    required String cityName,
  }) {
    return activeRidersCollection.snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return [];
      } else {
        return snapshot.docs
            .where((doc) => int.tryParse(doc.id) != null)
            .map((doc) => FireActiveSchedule.fromFirestore(doc.data(), doc.id))
            .toList()
            .where((e) {
              final bool okCity =
                  e.city
                      .replaceFirst(RegExp(r'\b(sta)\.?'), "santa")
                      .toLowerCase() ==
                  (cityName.replaceFirst(
                    RegExp(r'\b(sta)\.?'),
                    "santa",
                  )).toLowerCase();

              return okCity && e.date.isSameDay(DateTime.now());
            })
            .toList();
      }
    });
  }

  Future<List<FireActiveSchedule>> getActiveRiders({
    required int cityID,
  }) async {
    final riderSnapshot = await activeRidersCollection.get();
    List<FireActiveSchedule> riders = riderSnapshot.docs
        .where((doc) => int.tryParse(doc.id) != null)
        .map((doc) {
          print("CITY ID: $cityID");
          return FireActiveSchedule.fromFirestore(doc.data(), doc.id);
        })
        .toList()
        .where((e) {
          return e.mergedCityIds.contains(cityID) &&
              e.date.isSameDay(DateTime.now());
          // if (cityID != null) {

          // } else {
          //   return e.city
          //           .replaceFirst(RegExp(r'\b(sta)\.?'), "santa")
          //           .toLowerCase() ==
          //       (cityName.replaceFirst(
          //         RegExp(r'\b(sta)\.?'),
          //         "santa",
          //       )).toLowerCase();
          // }
        })
        .toList();
    print("ASD: $riders");
    return riders;
  }

  // Future<void> review(
  //     {required String refcode,
  //     required String key,
  //     required FireRating rate}) async {
  //   await orderCollection.doc(refcode).update({
  //     "$key.rate": rate.toJson(),
  //   });
  // }
  Stream<Map<String, dynamic>?> listenMerchantSchedule({required int id}) {
    print(id.toString());
    return FirebaseFirestore.instance
        .collection('store-schedule')
        .doc(id.toString())
        .snapshots()
        .map((snapshot) => snapshot.data());
  }

  Stream<List<CartModel>> listenToCart({required int userID}) {
    return cartCollection
        .where('cart.customer_id', isEqualTo: userID.toInt())
        .snapshots()
        .map((snapshot) => convertCartSnapshot(snapshot));
  }

  Map<String, dynamic>? convertOperatingDay(DocumentSnapshot snapshot) {
    try {
      final d = snapshot.data() as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  List<CartModel> convertCartSnapshot(QuerySnapshot snapshot) {
    final data = snapshot.docs.map((doc) {
      final dd = doc.data() as Map<String, dynamic>;
      Map<String, dynamic> da = <String, dynamic>{};
      da.addAll(dd['cart']);
      da.addAll({
        'visible': dd['visible'],
        'merchant': jsonDecode(dd['merchant']),
        'menu_item': jsonDecode(dd['menu_item']),
      });
      return da;
    }).toList();

    data.remove({}); // Optional: remove empty maps if any

    final groupedData = data.fold<Map<int, List<Map<String, dynamic>>>>({}, (
      acc,
      item,
    ) {
      final merchantId = item['merchant_id'];
      if (item['visible']) {
        acc.putIfAbsent(merchantId, () => []).add(item);
      }
      return acc;
    });

    final res = groupedData.entries
        .where(
          (entry) => entry.value.any((item) => item['visible']),
        ) // Filter group if any item is visible
        .map((entry) {
          final merchantData = entry.value.first;
          final MerchantWithCity merchant = MerchantWithCity.fromJson(
            merchantData['merchant'],
          );
          final cartItems = entry.value
              .map((item) => CartItem.fromFirebase(item, item['menu_item']))
              .toList();

          return CartModel(
            isVisible:
                true, // Force to true since we're filtering only visible groups
            merchant: merchant,
            items: cartItems,
          );
        })
        .toList();

    return res;
  }

  // List<CartModel> convertCartSnapshot(QuerySnapshot snapshot) {
  //   final data = snapshot.docs.map((doc) {
  //     final dd = doc.data() as Map<String, dynamic>;
  //     Map<String, dynamic> da = <String, dynamic>{};
  //     da.addAll(dd['cart']);
  //     da.addAll({
  //       'visible': dd['visible'],
  //       'merchant': jsonDecode(dd['merchant']),
  //       'menu_item': jsonDecode(dd['menu_item'])
  //     });
  //     return da;
  //   }).toList();
  //   data.remove({});

  //   final groupedData =
  //       data.fold<Map<int, List<Map<String, dynamic>>>>({}, (acc, item) {
  //     final merchantId = item['merchant_id'];
  //     acc.putIfAbsent(merchantId, () => []).add(item);
  //     return acc;
  //   });
  //   final res = groupedData.entries.map((entry) {
  //     final merchantData =
  //         entry.value.first; // Get representative merchant data
  //
  //     final MerchantWithCity merchant =
  //         MerchantWithCity.fromJson(merchantData['merchant']);
  //     final cartItems = entry.value
  //         .map((item) => CartItem.fromFirebase(item, item['menu_item']))
  //         .toList();

  //     return CartModel(
  //       isVisible: entry.value.first['visible'],
  //       merchant: merchant,
  //       items: cartItems,
  //     );
  //   }).toList();
  //
  //   return res;
  // }

  Future<void> updateCartItemQuantity(int cartID, int nQuantity) async {
    final docRef = cartCollection.doc(cartID.toString());
    final doc = await docRef.get();
    if (doc.exists) {
      var data = doc.data()!;
      data['cart']['quantity'] = nQuantity;
      await docRef.set({'cart': data['cart']}, SetOptions(merge: true));
      //
      // List<dynamic> cartItems = data?['cart'] ?? [];

      // if (cartItems.isNotEmpty && cartItems[0] is Map<String, dynamic>) {
      //   cartItems[0]['quantity'] = nQuantity;

      //   await docRef.update({
      //     'cart': cartItems,
      //   });
      // }
    }
    final v = cartCollection
        .doc(cartID.toString())
        .snapshots()
        .map((e) => e.data() as Map<String, dynamic>);

    // await cartCollection.doc(cartID.toString()).update(
    //   {
    //     "cart": {"quantity": nQuantity.toString()}
    //   },
    // );
  }

  Stream<List<DeliveryModel>> listenToDeliveries({
    required int value,
    required String key,
  }) {
    final collection = FirebaseFirestore.instance.collection('order-data');

    // Listen to Firestore and map the QuerySnapshot to List<DeliveryModel>
    return collection
        .where(key, isEqualTo: value)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
          final val = convertQuerySnapshotToList(snapshot);
          val.sort((a, b) => a.id.compareTo(b.id));
          return val;
        });
  }

  Stream<FirebaseCoin> listenCoins({required int userID}) {
    final collection = FirebaseFirestore.instance.collection('nomnom-coins');
    return collection.doc('$userID').snapshots().map((e) {
      if (e.exists) {
        return FirebaseCoin.fromFirebase(e.data()!);
      } else {
        return FirebaseCoin();
      }
    });
  }

  Stream<RiderFirestore?> listenSpecificRider(int riderId) {
    return riderCollection.doc("$riderId").snapshots().map((e) {
      if (e.exists) {
        return RiderFirestore.fromJson(e.data()!);
      } else {
        return null;
      }
    });
  }

  Stream<List<DeliveryModel>> listenRider({
    required int value,
    required String key,
  }) {
    final collection = FirebaseFirestore.instance.collection('order-data');

    // Listen to Firestore and map the QuerySnapshot to List<DeliveryModel>
    // StreamGroup.merge(streams)
    return collection
        .where(key, isEqualTo: value, arrayContains: value)
        .snapshots()
        .map((snapshot) => convertQuerySnapshotToList(snapshot));
  }

  List<DeliveryModel> convertQuerySnapshotToList(QuerySnapshot snapshot) {
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return DeliveryModel.fromFirestore(data);
    }).toList();
  }

  Future<List<RiderFirestore>> getRidersFromFirestore() async {
    final riderSnapshot = await riderCollection.get();
    List<RiderFirestore> riders = riderSnapshot.docs.map((doc) {
      return RiderFirestore(
        coordinates: GeoPoint(doc['latitude'], doc['longitude']),
        riderId: doc['rider_id'],
        speed: double.parse(doc['speed'].toString()),
        heading: doc['heading'],

        // id: doc.id,
        // latitude: doc['latitude'],
        // longitude: doc['longitude'],
      );
    }).toList();
    return riders;
  }

  Stream<List<Chat>> fetchMessages({required String refcode}) {
    final query = chatroomCollection
        .where("id", isEqualTo: refcode)
        .snapshots();
    return query.map((e) {
      return e.docs.map((x) => Chat.fromFirestore(x.data(), x.id)).toList();
    });
  }

  Stream<ChatroomModel> listenToChatroom({required String refcode}) {
    return chatroomCollection.doc(refcode).snapshots().map((doc) {
      if (doc.exists) {
        return ChatroomModel.fromFirestore(doc.data() as Map<String, dynamic>);
      } else {
        throw Exception("Chatroom not found");
      }
    });
  }

  Future<void> updateOnlinePayment({
    required String refcode,
    required String txID,
    required String eID,
    required double additionalcharge,
  }) async {
    try {
      print("ONLINE PAYMENT REFERENCE: $refcode");
      await orderCollection.doc(refcode).update({
        "payment": {
          "payment_method": "Online Payment",
          "is_paid": true,
          "transaction_id": txID,
          "external_id": eID,
          "additional_charge": additionalcharge,
        },
        "status": 0,
      });
    } on FirebaseException catch (e, s) {
      print('Firestore error: ${e.message} $s');
      rethrow;
    } catch (e, s) {
      print('Unknown error: $e $s');
      rethrow;
    }
  }

  // if (online != null) ...{
  //           "transaction_id": online.txID,
  //           "external_id": online.externalID,
  //           "additional_charge": online.additionalCharge,
  //         },
  // Future<void> updateOnlinePayment({
  //   required String refcode,
  //   required String txID,
  //   required String eID,
  //   required double additionalcharge,
  // }) async {
  //   await orderCollection.doc(refcode).update({
  //     "payment": {
  //       "payment_method": "Online Payment",
  //       "is_paid": true,
  //       "transaction_id": txID,
  //       "external_id": eID,
  //       "additional_charge": additionalcharge,
  //     },
  //   });
  // }

  Future<void> updateStatus({
    required String refcode,
    required int status,
  }) async {
    await orderCollection.doc(refcode).set({
      "status": status,
    }, SetOptions(merge: true));
  }

  // Future<void> createChatroom({required String refcode}) async {
  //   final chatroomDoc = await FirebaseFirestore.instance
  //       .collection('order-chatroom')
  //       .doc(refcode)
  //       .get();
  //   if (!chatroomDoc.exists) {
  //     final Map<String, dynamic> data = {
  //       "chats": [],
  //       "updated_at": FieldValue.serverTimestamp(),
  //     };
  //     await FirebaseFirestore.instance
  //         .collection('order-chatroom')
  //         .doc(refcode)
  //         .set(data);
  //   }
  // }
  Future<AppRemoteConfig> getRemoteConfig() async {
    try {
      final remoteData = await remoteConfigCollection.doc('remote').get();
      return AppRemoteConfig.fromFirestore(
        remoteData.data() as Map<String, dynamic>,
      );
    } catch (e, s) {
      return AppRemoteConfig.def;
    }
  }

  Future<String> uploadPhoto(File file, String fileName, String refCode) async {
    // Reference to Firebase Storage
    final storageRef = fs.FirebaseStorage.instance.ref().child(
      'messages_photos/$refCode/$fileName',
    );

    // Upload the file
    await storageRef.putFile(file);

    // Get the file URL
    final downloadUrl = await storageRef.getDownloadURL();
    return downloadUrl;
  }

  Future<void> addNewMessage({
    required String message,
    required String refcode,
    required int senderID,
    required String senderAvatar,
    required String senderName,
    File? photo,
  }) async {
    try {
      final Map<String, dynamic> data = {
        "sender_id": senderID,
        "message": message,
        "sender_name": senderName,
        "id": refcode,
        "sender_avatar": senderAvatar,
        "timestamp": FieldValue.serverTimestamp(),
      };
      if (photo != null) {
        final filename = "$refcode-${DateTime.now().millisecondsSinceEpoch}";
        final photoUrl = await uploadPhoto(photo, filename, refcode);
        data.addAll({"photo_url": photoUrl});
      }

      await chatroomCollection.add(data);
      await orderCollection.doc(refcode).update({
        "message_count": FieldValue.increment(1),
      });

      // return await FirebaseFirestore.instance
      //     .collection('order-chatroom')
      //     .doc(refcode)
      //     .update({
      //   "chats": FieldValue.arrayUnion([data]),
      //   "updated_at": FieldValue.serverTimestamp(),
      // }).catchError((e, s) {
      //
      // });
    } catch (e, s) {
      return;
    }
  }

  Future<void> addRating({
    required String ref,
    required int riderRating,
    required String riderComment,
    required int storeRating,
    required String storeComment,
  }) async {
    final data = {
      "order_rating": {
        "rider_rate": riderRating,
        "rider_rate_comment": riderComment,
        "store_rate": storeRating,
        "store_rate_comment": storeComment,
      },
    };
    await orderCollection
        .doc(ref)
        .set(data, SetOptions(merge: true))
        .onError((error, s) {});
  }

  Future<void> addNewOrder(
    OrderModel order,
    int eta,
    bool isFriendPay,

    int uid, {
    required String refCode,
    int? customStatus,
    required Merchant merchant,
    required String items,
    required List<int> riderIds,
    required List<CartItem> cartItems,
    // required bool isPaid,
    // required String paymentMethod,
    required int nomnomCoins,
    required AreaSetting settings,
    OnlinePaymentData? online,
    required PaymentData paymentData,
  }) async {
    final TimeOfDay delTime = order.deliveryDate.toTimeOfDay();
    final List<String> unavialbleList = [
      "Remove it from my order",
      "Cancel entire order",
    ];
    final Map<String, dynamic> data = {
      "returnable_cart": false,
      "cart_items": cartItems.map((e) => e.toJson()).toList(),
      // "current_movement": order.currentMovement.toJson(),
      "merchant": {
        "acceptance_date_time":
            settings.setting.storeAcceptanceWindow.minutes.inMinutes,
        "name": merchant.name,
        "photo": merchant.photoUrl,
        "coordinates":
            "${merchant.coordinates.latitude},${merchant.coordinates.longitude}",
      },
      "used_nomnom_coins": nomnomCoins,
      "rider_acceptance_time": settings.setting.riderAcceptanceWindow,
      "rider_candidates": riderIds,
      "items_string": items,
      "user_id": uid,
      "prep_time": null,
      'is_pre_order': order.isPreorder,
      "is_pick_up": order.isPickUp,
      "payment": {
        "payment_method": paymentData.paymentMethod,
        "is_paid": paymentData.isPaid,
        if (online != null) ...{
          "transaction_id": online.txID,
          "external_id": online.externalID,
          "additional_charge": online.additionalCharge,
        },
      },
      "id": order.id,
      'reference': order.reference,
      "status": customStatus ?? order.status,
      'is_pay_friend': isFriendPay,
      "eta": eta,
      "rider_rejections": 0,
      //
      "item_unavailable_action": {
        "id": unavialbleList.indexOf(order.note),
        "string": order.note,
      },
      'timestamp': DateTime.now().toLocal(),
      'recipient': {
        "name": "${order.recipientFirstname} ${order.recipientLastname}",
        "contact_number": order.mobileNumber,
      },
      "message_count": 0,
      "is_for_friend": order.isForFriend,
      "delivery_time": "${delTime.hour}:${delTime.minute}",
      "delivery_date": DateTime.now().toLocal().toIso8601String(),
      "total": order.total,
      "delivery_fee": order.deliveryFee,
      "merchant_id": order.merchantId,
      "rider_coordinates": null,
      "rider": null,
      "destination": {
        "coordinates":
            "${order.destination.latitude},${order.destination.longitude}",
        "address": order.address,
        "city": order.city,
      },
    };
    await orderCollection
        .doc(order.reference)
        .set(data, SetOptions(merge: true))
        .onError((error, s) {
          print("FIREBASE ADDING NEW ORDER ERROR :$error $s");
        });
  }

  Future<void> cancel({
    required String refcode,
    required int errorCode,
    required String reasonPhrase,
  }) async {
    final Map<String, dynamic> body = {
      "status": 7,
      "cancel_error": errorCode,
      "reason_phrase": reasonPhrase,
    };
    await orderCollection
        .doc(refcode)
        .set(body, SetOptions(merge: true))
        .onError((error, s) {});
  }

  Future<void> addFcmToken(int id, String token) async {
    await fcmTokenCollection.doc("$id").set({
      "tokens": FieldValue.arrayUnion([token]),
    });
  }

  Future<List<String>> getTokens(int id) async {
    DocumentSnapshot doc = await fcmTokenCollection.doc("$id").get();
    final List results = doc.get("tokens") ?? [];
    // DeliveryModel.fromFirestore(doc.data() as Map<String, dynamic>);
    return results.map((e) => e.toString()).toList();
  }

  Future<void> removeToken(int id, String token) async {
    await fcmTokenCollection.doc("$id").set({
      "tokens": FieldValue.arrayRemove([token]),
    });
  }
}
