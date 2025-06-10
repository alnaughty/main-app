import 'package:flutter/material.dart';
import 'package:nomnom/app/extensions/string_ext.dart';
import 'package:nomnom/app/extensions/time_ext.dart';

class FireActiveSchedule {
  final int scheduleID;
  final DateTime date;
  final int cityID;
  final String city;
  final TimeOfDay startTime, endTime;
  final DateTime activatedOn;

  FireActiveSchedule({
    required this.scheduleID,
    required this.date,
    required this.activatedOn,
    required this.endTime,
    required this.startTime,
    required this.city,
    required this.cityID,
  });

  // Factory method to create an instance from Firestore document data
  factory FireActiveSchedule.fromFirestore(Map<String, dynamic> data) {
    return FireActiveSchedule(
        city: data['city'],
        cityID: int.parse(data['city_id'].toString()),
        scheduleID: data['schedule_id'],
        date: DateTime.parse(data['date'].toString()),
        activatedOn: DateTime.parse(data['activated_on']),
        endTime: data['end_time'].toString().toTimeOfDay,
        startTime: data['start_time'].toString().toTimeOfDay);
  }

  // Method to convert the instance to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      "activated_on": activatedOn.toIso8601String(),
      "schedule_id": scheduleID,
      'date': date.toIso8601String(),
      'start_time': startTime.toStringPayload(),
      'end_time': endTime.toStringPayload(),
    };
  }
}
