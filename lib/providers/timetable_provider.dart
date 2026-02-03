
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/lecture.dart';
import '../services/notification_service.dart';

class TimetableProvider with ChangeNotifier {
  List<Lecture> _lectures = [];
  final NotificationService _notificationService = NotificationService();

  List<Lecture> get lectures => _lectures;

  TimetableProvider() {
    _loadLectures();
  }

  Future<void> _loadLectures() async {
    final prefs = await SharedPreferences.getInstance();
    final String? lecturesString = prefs.getString('lectures');
    if (lecturesString != null) {
      final List<dynamic> decoded = jsonDecode(lecturesString);
      _lectures = decoded.map((e) => Lecture.fromJson(e)).toList();
      notifyListeners();
    }
    await scheduleNotifications(); 
  }

  Future<void> addLecture(Lecture lecture) async {
    _lectures.add(lecture);
    _lectures.sort((a, b) {
      if (a.dayOfWeek != b.dayOfWeek) return a.dayOfWeek.compareTo(b.dayOfWeek);
      if (a.startTime.hour != b.startTime.hour) return a.startTime.hour.compareTo(b.startTime.hour);
      return a.startTime.minute.compareTo(b.startTime.minute);
    });
    
    notifyListeners();
    await _saveLectures();
    await scheduleNotifications();
  }

  Future<void> removeLecture(String id) async {
    _lectures.removeWhere((element) => element.id == id);
    notifyListeners();
    await _saveLectures();
    await scheduleNotifications();
  }

  Future<void> _saveLectures() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_lectures.map((e) => e.toJson()).toList());
    await prefs.setString('lectures', encoded);
  }

  String formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? "AM" : "PM";
    final minute = time.minute.toString().padLeft(2, '0');
    return "$hour:$minute $period";
  }

  int generateNotificationId(Lecture l, {bool morning = false}) {
    // Unique ID: Day(1-7) + Hour(24) + Minute(60) + Type(0/1)
    // Example: Day 1, 09:15 -> 109150
    final type = morning ? 1 : 0;
    return int.parse("${l.dayOfWeek}${l.startTime.hour.toString().padLeft(2, '0')}${l.startTime.minute.toString().padLeft(2, '0')}$type");
  }

  Lecture? getNextLecture() {
    final now = DateTime.now();
    final today = now.weekday;

    final todayLectures = _lectures
        .where((l) => l.dayOfWeek == today)
        .toList();

    todayLectures.sort((a, b) =>
        (a.startTime.hour * 60 + a.startTime.minute)
        .compareTo(b.startTime.hour * 60 + b.startTime.minute));

    for (final lecture in todayLectures) {
      final lectureMinutes =
          lecture.startTime.hour * 60 + lecture.startTime.minute;
      final nowMinutes = now.hour * 60 + now.minute;

      if (lectureMinutes > nowMinutes) {
        return lecture;
      }
    }

    return null;
  }

  Future<void> scheduleNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    
    // 1. Load and Cancel Old Notifications
    List<String> oldIdsStr = prefs.getStringList('scheduled_notification_ids') ?? [];
    List<int> oldIds = oldIdsStr.map((e) => int.tryParse(e) ?? 0).where((e) => e != 0).toList();
    if (oldIds.isNotEmpty) {
      await _notificationService.cancelAll(oldIds);
    }
    
    List<int> newIds = [];
    
    Map<int, List<Lecture>> dailyLectures = {};
    for (var lecture in _lectures) {
      if (!dailyLectures.containsKey(lecture.dayOfWeek)) {
        dailyLectures[lecture.dayOfWeek] = [];
      }
      dailyLectures[lecture.dayOfWeek]!.add(lecture);
    }

    for (var day in dailyLectures.keys) {
      var dayLectures = dailyLectures[day]!;
      dayLectures.sort((a, b) => (a.startTime.hour * 60 + a.startTime.minute).compareTo(b.startTime.hour * 60 + b.startTime.minute));
      
      if (dayLectures.isNotEmpty) {
        var firstLecture = dayLectures.first;
        
        // Morning Briefing: 75 mins before FIRST lecture
        int startMinutes = firstLecture.startTime.hour * 60 + firstLecture.startTime.minute;
        int notifyMinutes = startMinutes - 75; 
        
        if (notifyMinutes < 0) notifyMinutes = 0;

        int notifyHour = notifyMinutes ~/ 60;
        int notifyMinute = notifyMinutes % 60;
        
        int morningId = generateNotificationId(firstLecture, morning: true);
        newIds.add(morningId);

        await _notificationService.scheduleLectureNotification(
          id: morningId,
          title: "Good Morning - First Lecture: ${firstLecture.subject}",
          body: "Starts at ${formatTime(firstLecture.startTime)} in Room ${firstLecture.room}. Get ready!",
          dayOfWeek: day,
          hour: notifyHour,
          minute: notifyMinute,
        );

        // Individual Lecture Reminders: 10 mins before
        for (var lecture in dayLectures) {
             int lectureStartMinutes = lecture.startTime.hour * 60 + lecture.startTime.minute;
             int reminderMinutes = lectureStartMinutes - 10;
             if (reminderMinutes < 0) reminderMinutes = 0;

             int reminderId = generateNotificationId(lecture, morning: false);
             newIds.add(reminderId);

             await _notificationService.scheduleLectureNotification(
                id: reminderId,
                title: "Upcoming: ${lecture.subject}",
                body: "Room ${lecture.room} - Starting in 10 mins",
                dayOfWeek: day,
                hour: reminderMinutes ~/ 60,
                minute: reminderMinutes % 60,
             );
        }
      }
    }
    
    // 2. Save New IDs
    await prefs.setStringList('scheduled_notification_ids', newIds.map((e) => e.toString()).toList());
  }
}
