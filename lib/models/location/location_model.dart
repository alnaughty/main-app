import 'package:nomnom/app/extensions/string_ext.dart';

class LocationModel {
  final int id;
  final String name;
  const LocationModel({required this.name, required this.id});

  factory LocationModel.fromJson(Map<String, dynamic> json) => LocationModel(
      name: json['name'].toString().pascalToNormal(),
      id: int.parse(json['id'].toString()));

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
      };

  @override
  String toString() => "${toJson()}";
}
