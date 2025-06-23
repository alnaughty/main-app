import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';
import 'package:nomnom/models/cart/cart_item.dart';
import 'package:nomnom/models/cart/menu_options/selected_option_cat.dart';
import 'package:nomnom/models/orders/firebase_destination.dart';
import 'package:nomnom/models/orders/firebase_recipient.dart';
import 'package:nomnom/views/navigation_children/restaurant_page_children/cart_page_children/checkout_page_children/place_order_page.dart';

class FireRating {
  final int rate;
  final String feedback;
  const FireRating({required this.feedback, required this.rate});
  factory FireRating.fromJson(Map<String, dynamic> json) => FireRating(
    feedback: json['feedback'] as String,
    rate: json['rate'] as int,
  );

  Map<String, dynamic> toJson() => {"feedback": feedback, "rate": rate};

  @override
  String toString() => "${toJson()}";
}

class FireRider {
  final String fullname, photoUrl;
  final int id;
  final String? phoneNumber;
  final FireRating? rate;
  const FireRider({
    required this.fullname,
    required this.id,
    required this.photoUrl,
    required this.phoneNumber,
    required this.rate,
  });

  factory FireRider.fromJson(Map<String, dynamic> json) => FireRider(
    rate: json['rate'] == null ? null : FireRating.fromJson(json['rate']),
    fullname: json['fullname'],
    phoneNumber: json['phone_number'],
    id: json['id'],
    photoUrl: json['photo_url'],
  );

  Map<String, dynamic> toJson() => {
    "rate": rate?.toJson(),
    "id": id,
    "photo_url": photoUrl,
    "fullname": fullname,
    "phone_number": phoneNumber,
  };
}

class FireMerchant {
  final String name, photoUrl;
  final GeoPoint coordinates;
  final FireRating? rate;
  const FireMerchant({
    required this.name,
    required this.photoUrl,
    required this.coordinates,
    required this.rate,
  });

  factory FireMerchant.fromJson(Map<String, dynamic> json) => FireMerchant(
    rate: json['rate'] == null ? null : FireRating.fromJson(json['rate']),
    name: json['name'],
    coordinates: json['coordinates'].toString().toGeopoint(),
    photoUrl: json['photo'],
  );

  Map<String, dynamic> toJson() => {
    "rate": rate?.toJson(),
    "name": name,
    "photo_url": photoUrl,
    "coordinates": "${coordinates.latitude},${coordinates.longitude}",
  };
}

class FireItem {
  final int cartID;
  final int menuID;
  final String menuName;
  final List<SelectedOptionCat> options;
  final String photoUrl;
  final int quantity;
  final double subtotal;
  const FireItem({
    required this.cartID,
    required this.menuID,
    required this.menuName,
    required this.options,
    required this.photoUrl,
    required this.quantity,
    required this.subtotal,
  });

  factory FireItem.fromJson(Map<String, dynamic> json) {
    final List ops = json['option'] ?? [];
    return FireItem(
      cartID: json['cartID'],
      menuID: json['menuId'],
      menuName: json['menuName'],
      options: ops.map((e) => SelectedOptionCat.fromJson(e)).toList(),
      photoUrl: json['photoUrl'],
      quantity: json['quantity'],
      subtotal: double.parse(json['subtotal'].toString()),
    );
  }
}

class FireOrderRating {
  final int riderRate, storeRate;
  final String riderRateComment, storeRateComment;
  const FireOrderRating({
    this.riderRate = 0,
    this.riderRateComment = "",
    this.storeRate = 0,
    this.storeRateComment = "",
  });
  // "order_rating": {
  //       "rider_rate": riderRating,
  //       "rider_rate_comment": riderComment,
  //       "store_rate": storeRating,
  //       "store_rate_comment": storeComment,
  //     }

  factory FireOrderRating.fromJson(Map<String, dynamic> json) =>
      FireOrderRating(
        riderRate: json['rider_rate'] ?? 0,
        riderRateComment: json['rider_rate_comment'] ?? "",
        storeRate: json['store_rate'] ?? 0,
        storeRateComment: json['store_rate_comment'] ?? "",
      );
}

class DeliveryPayment extends OnlinePaymentData {
  bool isPaid;
  DeliveryPayment({
    required super.txID,
    required super.externalID,
    required super.additionalCharge,
    required this.isPaid,
  });

  factory DeliveryPayment.fromJson(Map<String, dynamic> json) =>
      DeliveryPayment(
        txID: json['transaction_id'] as String?,
        externalID: json['external_id'] as String?,
        additionalCharge: json['additional_charge'] ?? 0,
        isPaid: json['is_paid'] as bool,
      );
}
// fullname
// "Iam Rider"
// (string)

// id
// 26
// (number)

// phone_number
// "9123456789"
// (string)

// photo_url
// "https://back.nomnomdelivery.com/images/no_image_placeholder.jpg"

class DeliveryModel {
  final DateTime? riderPickedUpAt;
  final DateTime? riderArrivedAt;
  final DateTime? riderDeliveredAt;
  final FireMerchant merchant;
  final DateTime deliveryDate;
  final double deliveryFee;
  final TimeOfDay deliveryTime;
  final FireDestination destination;
  final double eta;
  final DateTime? prepTime;
  final int id;
  final bool isForFriend;
  final bool isPickup, isFriendPay;
  final bool isPreorder;
  final int merchantId;
  final FireRecipient recipient;
  final GeoPoint? riderCoordinates;
  final FireRider? rider;
  final int status;
  final String reference;
  final Timestamp? storeAcceptedAt;
  final double total;
  final int? cancelCode;
  final String? cancelReason;
  final String itemsString;
  final Timestamp timestamp;
  final List<CartItem> items;
  final int usedCoins;
  final FireOrderRating orderRating;

  DeliveryModel({
    required this.merchant,
    required this.deliveryTime,
    required this.deliveryDate,
    required this.deliveryFee,
    required this.riderArrivedAt,
    required this.riderDeliveredAt,
    required this.riderPickedUpAt,
    this.cancelCode,
    this.cancelReason,
    required this.reference,
    required this.usedCoins,
    required this.destination,
    required this.eta,
    required this.prepTime,
    required this.isFriendPay,
    required this.id,
    required this.isForFriend,
    required this.merchantId,
    required this.recipient,
    required this.riderCoordinates,
    required this.rider,
    required this.status,
    required this.isPickup,
    required this.isPreorder,
    required this.timestamp,
    required this.total,
    required this.itemsString,
    required this.storeAcceptedAt,
    required this.items,
    required this.orderRating,
  });
  // 'is_pre_order': order.isPreorder,
  //       "is_pick_up": order.isPickUp,
  factory DeliveryModel.fromFirestore(Map<String, dynamic> data) {
    final List itms = data['cart_items'] == null
        ? []
        : data['cart_items'] as List;

    return DeliveryModel(
      usedCoins: (data['used_nomnom_coins'] ?? 0) as int,
      orderRating: data['order_rating'] == null
          ? FireOrderRating()
          : FireOrderRating.fromJson(data['order_rating']),
      riderArrivedAt: data['rider_arrived_at'] == null
          ? null
          : DateTime.parse(data['rider_arrived_at'].toString()),
      riderDeliveredAt: data['item_delivered_at'] == null
          ? null
          : DateTime.parse(data['item_delivered_at'].toString()),
      riderPickedUpAt: data['rider_picked_up_at'] == null
          ? null
          : DateTime.parse(data['rider_picked_up_at'].toString()),
      items: itms.map((e) => CartItem.fromFirestore(e)).toList(),
      cancelReason: data['reason_phrase'] as String?, //reason
      cancelCode: data['cancel_error'] as int?, //code
      storeAcceptedAt: data['store_accepted_at'] as Timestamp?,
      merchant: FireMerchant.fromJson(data['merchant']),
      prepTime: data['prep_time'] == null
          ? null
          : DateTime.parse(data['prep_time']),
      isFriendPay: data['is_pay_friend'] == null
          ? false
          : data['is_pay_friend'] as bool,
      reference: data['reference'] as String,
      deliveryTime: data['delivery_time'] == null
          ? TimeOfDay.now()
          : (data['delivery_time'] as String).toTimeOfDay,
      deliveryDate: DateTime.parse(data['delivery_date'].toString()),
      deliveryFee: (data['delivery_fee'] as num).toDouble(),
      destination: FireDestination.fromFirestore(
        data['destination'] as Map<String, dynamic>,
      ),
      eta: double.parse(data['eta'].toString()),
      id: data['id'] as int,
      isPreorder: data['is_pre_order'] as bool,
      isPickup: data['is_pick_up'] as bool,
      isForFriend: data['is_for_friend'] as bool,
      merchantId: data['merchant_id'] as int,
      recipient: FireRecipient.fromFirestore(
        data['recipient'] as Map<String, dynamic>,
      ),
      riderCoordinates: data['rider_coordinates'] == null
          ? null
          : (data['rider_coordinates'] as String).toGeopoint(),
      rider: data['rider'] == null ? null : FireRider.fromJson(data['rider']),
      status: data['status'] as int,
      timestamp: data['timestamp'] as Timestamp,
      total: (data['total'] as num).toDouble(),
      itemsString: data['items_string'] as String,
    );
  }

  // Method to convert the instance to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      "merchant": merchant.toJson(),
      "prep_time": prepTime,
      "is_pay_friend": isFriendPay,
      "is_pick_up": isPickup,
      "is_preorder": isPreorder,
      "reference": reference,
      'delivery_time': deliveryTime.toStringPayload(),
      'delivery_date': deliveryDate,
      'delivery_fee': deliveryFee,
      'destination': destination.toFirestore(),
      'eta': eta,
      'id': id,
      'is_for_friend': isForFriend,
      'merchant_id': merchantId,
      'recipient': recipient.toFirestore(),
      'rider_coordinates': riderCoordinates,
      'rider': rider?.toJson(),
      'status': status,
      'timestamp': timestamp,
      'total': total,
      "items_string": itemsString,
    };
  }

  @override
  String toString() => "${toFirestore()}";

  String statusString() {
    Map<int, String> statusMap = {
      -1: "Pending payment",
      0: 'Waiting for Store',
      1: 'Preparing Order',
      11: 'Assigned',
      2: 'Ready for Pickup',
      3: 'Order is on it\'s way',
      4: 'Order Arrived',
      5: 'Order Delivered',
      7: 'User cancelled',
      6: 'Store Cancelled',
      8: systemCancelReason(),
      9: 'Remitted',
    };

    return statusMap[status] ?? 'Unknown Status';
  }

  String systemCancelReason() {
    if (cancelCode == null) {
      return "System Cancelled";
    } else if (cancelCode! >= 9) {
      return "Admin Cancelled";
    }
    return "System Cancelled";
  }

  statusDateTime() {
    if (status == 0) {
      return deliveryDate;
    } else if (status == 1) {
      return storeAcceptedAt?.toDate() ?? deliveryDate;
    } else if (status == 3) {
      return riderPickedUpAt ?? deliveryDate;
    } else if (status == 4) {
      return riderArrivedAt ?? deliveryDate;
    } else if (status == 5) {
      return riderDeliveredAt ?? deliveryDate;
    } else {
      return deliveryDate;
    }
  }

  Color statusColor() {
    const Map<int, Color> statusColorMap = {
      0: Colors.orange, // Waiting for Store
      1: Color(0xFF50A3FB), // Ordered
      11: Color(0xFF993CFC), // Assigned
      2: Color(0xFF26DE57), // Ready for Pickup
      3: Colors.teal, // Picked Up
      4: Color(0xFF26DE57), // Arrived
      5: Color(0xFF26DE57), // Delivered
      6: Color(0xFFFF0000), // Not Accepted
      7: Color(0xFFFF0000), // Cancelled
      8: Color(0xFFFF0000), // System Cancelled
      9: Colors.yellow, // Remitted
    };

    return statusColorMap[status] ??
        Colors.black; // Default to black for unknown statuses
  }
}
