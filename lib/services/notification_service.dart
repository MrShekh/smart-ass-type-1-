import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

class NotificationService {
  static const platform = MethodChannel('com.example.smart_ass/notifications');

  NotificationService() {
    _init();
  }

  Future<void> _init() async {
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    await Permission.notification.request();
    await Permission.scheduleExactAlarm.request();
    await Permission.ignoreBatteryOptimizations.request();
  }

  Future<void> scheduleLectureNotification({
    required int id,
    required String title,
    required String body,
    required int dayOfWeek, // 1 = Monday
    required int hour,
    required int minute,
  }) async {
    try {
      await platform.invokeMethod('scheduleNotification', {
        'id': id,
        'title': title,
        'body': body,
        'dayOfWeek': dayOfWeek,
        'hour': hour,
        'minute': minute,
      });
      if (kDebugMode) {
        print("Scheduled: $title at $hour:$minute on day $dayOfWeek");
      }
    } on PlatformException catch (e) {
      if (kDebugMode) {
        print("Error scheduling notification: ${e.message}");
      }
    }
  }
  
  Future<void> cancelAll(List<int> ids) async {
    try {
      await platform.invokeMethod('cancelAll', {'ids': ids});
    } on PlatformException catch (e) {
      if (kDebugMode) {
        print("Error canceling notifications: ${e.message}");
      }
    }
  }
}
