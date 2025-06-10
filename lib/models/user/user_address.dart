// import 'package:able_me/view_models/notifiers/current_address_notifier.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/models/user/current_address.dart';

class UserAddress extends CurrentAddress {
  final int id;
  final String title;
  final String? landmark;
  final int stateID;
  final int cityID;
  final int brgyID;
  UserAddress(
      {required super.pinned,
      required super.city,
      required super.coordinates,
      required super.locality,
      required super.countryCode,
      required this.id,
      required this.title,
      required super.country,
      required super.barangay,
      required super.region,
      required super.state,
      this.landmark,
      required this.brgyID,
      required this.cityID,
      required this.stateID,
      required super.addressLine});
  factory UserAddress.fromJson(Map<String, dynamic> json) {
    final List<double> c = json['coordinates']
        .toString()
        .split(',')
        .map((e) => double.parse(e))
        .toList();
    return UserAddress(
      brgyID: json['barangay_id'] == null
          ? -1
          : int.parse(json['barangay_id'].toString()),
      stateID: json['state_id'] == null
          ? -1
          : int.parse(json['state_id'].toString()),
      cityID:
          json['city_id'] == null ? -1 : int.parse(json['city_id'].toString()),
      landmark: json['landmark'] ?? '',
      barangay: json['barangay'] ?? "",
      state: json['state'],
      pinned: json['street'] ?? "",
      region: json['region'] ?? "",
      addressLine: json['address'] ?? "",
      city: json['city'],
      coordinates: GeoPoint(c.first, c.last),
      locality: json['state'],
      countryCode: json['country'],
      id: json['id'],
      title: json['title'] ?? "UNSET",
      country: json['country'].toString().capitalize(),
    );
  }

  @override
  String toString() => "${toJson()}";

  Map<String, dynamic> toJson() => {
        'landmark': landmark,
        "title": title,
        'id': id,
        "barangay_id": brgyID,
        "barangay": barangay,
        "city": city,
        "city_id": cityID,
        "state_id": stateID,
        "state": state,
        "pinned_address": pinned,
        "region": region,
        "address_line": addressLine,
      };
  UserAddress copyWith({
    String? addressLine,
    String? city,
    GeoPoint? coordinates,
    String? locality,
    String? countryCode,
    int? id,
    int? cityID,
    int? stateID,
    int? brgyID,
    String? title,
    String? country,
    String? barangay,
    String? region,
    String? state,
    String? pinned,
    String? landmark,
  }) {
    return UserAddress(
      cityID: cityID ?? this.cityID,
      stateID: stateID ?? this.stateID,
      brgyID: brgyID ?? this.brgyID,
      landmark: landmark ?? this.landmark,
      addressLine: addressLine ?? this.addressLine,
      city: city ?? this.city,
      coordinates: coordinates ?? this.coordinates,
      locality: locality ?? this.locality,
      countryCode: countryCode ?? this.countryCode,
      id: id ?? this.id,
      title: title ?? this.title,
      country: country ?? this.country,
      barangay: barangay ?? this.barangay,
      region: region ?? this.region,
      state: state ?? this.state,
      pinned: pinned ?? this.pinned,
    );
  }

  String stringify() => "$barangay, $city, $state";

  CurrentAddress toAddress() => CurrentAddress(
        addressLine: addressLine,
        city: city,
        coordinates: coordinates,
        locality: locality,
        countryCode: countryCode,
        country: country,
        barangay: barangay,
        region: region,
        state: state,
        pinned: pinned,
      );
}
