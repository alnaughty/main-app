class NewsModel {
  final int id;
  final int? merchantId;
  final String title;
  final String description;
  final bool isAvailable;
  final String startDate;
  final String endDate;
  final String? barangay;
  final double minimumOrderAmount;
  final String photo;
  final String address;
  final String city;
  final String coordinates;
  final String country;
  final String endTime;
  final int indicatedCustomersCount;
  final String region;
  final String startTime;
  final String state;
  final double value;
  final int valueType;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String devices;
  final String photoUrl;
  final String startDateDisplay;
  final String endDateDisplay;
  final String periodDisplay;
  final String startTimeDisplay;
  final String endTimeDisplay;
  final String timeDisplay;
  final String? merchant;

  NewsModel({
    required this.id,
    this.merchantId,
    required this.title,
    required this.description,
    required this.isAvailable,
    required this.startDate,
    required this.endDate,
    this.barangay,
    required this.minimumOrderAmount,
    required this.photo,
    required this.address,
    required this.city,
    required this.coordinates,
    required this.country,
    required this.endTime,
    required this.indicatedCustomersCount,
    required this.region,
    required this.startTime,
    required this.state,
    required this.value,
    required this.valueType,
    required this.createdAt,
    required this.updatedAt,
    required this.devices,
    required this.photoUrl,
    required this.startDateDisplay,
    required this.endDateDisplay,
    required this.periodDisplay,
    required this.startTimeDisplay,
    required this.endTimeDisplay,
    required this.timeDisplay,
    this.merchant,
  });

  factory NewsModel.fromJson(Map<String, dynamic> json) {
    return NewsModel(
      id: json['id'],
      merchantId: json['merchant_id'],
      title: json['title'],
      description: json['description'],
      isAvailable: json['is_available'] == 1,
      startDate: json['start_date'],
      endDate: json['end_date'],
      barangay: json['barangay'],
      minimumOrderAmount: (json['minimum_order_amount'] ?? 0).toDouble(),
      photo: json['photo_url'].toString().replaceFirst("customer.", 'back.'),
      address: json['address'],
      city: json['city'],
      coordinates: json['coordinates'],
      country: json['country'],
      endTime: json['end_time'],
      indicatedCustomersCount: json['indicated_customers_count'],
      region: json['region'],
      startTime: json['start_time'],
      state: json['state'],
      value: (json['value'] ?? 0).toDouble(),
      valueType: json['value_type'],
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
      devices: json['devices'],
      photoUrl: json['photo_url'].toString().replaceFirst("customer.", 'back.'),
      startDateDisplay: json['start_date_display'],
      endDateDisplay: json['end_date_display'],
      periodDisplay: json['period_display'],
      startTimeDisplay: json['start_time_display'],
      endTimeDisplay: json['end_time_display'],
      timeDisplay: json['time_display'],
      merchant: json['merchant'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'merchant_id': merchantId,
      'title': title,
      'description': description,
      'is_available': isAvailable,
      'start_date': startDate,
      'end_date': endDate,
      'barangay': barangay,
      'minimum_order_amount': minimumOrderAmount,
      'photo': photo,
      'address': address,
      'city': city,
      'coordinates': coordinates,
      'country': country,
      'end_time': endTime,
      'indicated_customers_count': indicatedCustomersCount,
      'region': region,
      'start_time': startTime,
      'state': state,
      'value': value,
      'value_type': valueType,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'devices': devices,
      'photo_url': photoUrl,
      'start_date_display': startDateDisplay,
      'end_date_display': endDateDisplay,
      'period_display': periodDisplay,
      'start_time_display': startTimeDisplay,
      'end_time_display': endTimeDisplay,
      'time_display': timeDisplay,
      'merchant': merchant,
    };
  }
}
