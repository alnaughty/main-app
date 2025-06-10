class FirebaseCoin {
  final int orders;
  final int referrals;
  final double points;
  final DateTime validity;
  FirebaseCoin({
    this.orders = 0,
    this.points = 0,
    this.referrals = 0,
    validity,
  }) : validity = validity ?? DateTime.now();

  factory FirebaseCoin.fromFirebase(Map<String, dynamic> json) => FirebaseCoin(
        orders: json['orders'] ?? 0,
        points: json['points'] ?? 0,
        referrals: json['referrals'] ?? 0,
        validity: json['validity'] == null
            ? DateTime.now()
            : DateTime.parse(json['validity'].toString()),
      );

  Map<String, dynamic> toJson() => {
        "orders": orders,
        "points": points,
        "referrals": referrals,
        "validity": validity.toIso8601String(),
      };

  @override
  String toString() => "${toJson()}";
}
