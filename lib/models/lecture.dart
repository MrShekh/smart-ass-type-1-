
import 'package:flutter/material.dart';

class Lecture {
  final String id;
  final String subject;
  final String room;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final int dayOfWeek; // 1 = Monday, 7 = Sunday

  Lecture({
    required this.id,
    required this.subject,
    required this.room,
    required this.startTime,
    required this.endTime,
    required this.dayOfWeek,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subject': subject,
      'room': room,
      'startHour': startTime.hour,
      'startMinute': startTime.minute,
      'endHour': endTime.hour,
      'endMinute': endTime.minute,
      'dayOfWeek': dayOfWeek,
    };
  }

  factory Lecture.fromJson(Map<String, dynamic> json) {
    return Lecture(
      id: json['id'],
      subject: json['subject'],
      room: json['room'],
      startTime: TimeOfDay(hour: json['startHour'], minute: json['startMinute']),
      endTime: TimeOfDay(hour: json['endHour'], minute: json['endMinute']),
      dayOfWeek: json['dayOfWeek'],
    );
  }
}
