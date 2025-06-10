class OnlinePayment {
  final String refno;
  final String status;
  final String message;
  final String url;

  const OnlinePayment({
    required this.message,
    required this.refno,
    required this.status,
    required this.url,
  });

  factory OnlinePayment.fromJson(Map<String, dynamic> json) => OnlinePayment(
        message: json['Message'],
        refno: json['RefNo'],
        status: json['Status'],
        url: json['Url'],
      );

  Map<String, dynamic> tojson() => {
        "ref_no": refno,
        "url": url,
        "message": message,
        "status": status,
      };

  @override
  String toString() => "${tojson()}";
}
