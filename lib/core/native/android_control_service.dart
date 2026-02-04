import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class AndroidControlService {
  static const MethodChannel _channel = MethodChannel('com.example.smart_ass/assistant');

  Future<bool> openApp(String packageName) async {
    try {
      await _channel.invokeMethod('openApp', {'packageName': packageName});
      return true;
    } catch (e) {
      print("Error opening app: $e");
      return false;
    }
  }

  Future<void> searchInApp(String packageName, String query) async {
    try {
      await _channel.invokeMethod('searchInApp', {
        'packageName': packageName,
        'query': query,
      });
    } catch (e) {
      print("Error searching in app: $e");
    }
  }

  Future<void> callPhone(String number) async {
    // Request permission first
    var status = await Permission.phone.request();
    if (status.isGranted) {
      try {
        await _channel.invokeMethod('callPhone', {'number': number});
      } catch (e) {
        print("Error calling phone: $e");
      }
    } else {
      print("Phone permission denied");
    }
  }

  Future<void> openUrl(String url) async {
     try {
       await _channel.invokeMethod('openUrl', {'url': url});
     } catch (e) {
       print("Error opening URL: $e");
     }
  }

  Future<void> openWhatsApp(String number, {String? message, bool business = false}) async {
     try {
       await _channel.invokeMethod('sendWhatsApp', {
         'phone': number,
         'message': message ?? "",
         'business': business
       });
     } catch (e) {
       print("Error opening WhatsApp: $e");
       // Fallback to URL method if native fails?
     }
  }
}
