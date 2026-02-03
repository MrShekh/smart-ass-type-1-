import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import '../screens/assistant_debug_screen.dart';

class AssistantService {
  static const MethodChannel _channel = MethodChannel('com.example.smart_ass/assistant');
  final GlobalKey<NavigatorState> navigatorKey;

  AssistantService(this.navigatorKey) {
    _channel.setMethodCallHandler(_handleMethod);
  }

  Future<void> startService() async {
    try {
      await _channel.invokeMethod('startService');
      print("Assistant Service Started");
    } catch (e) {
      print("Failed to start Assistant Service: $e");
    }
  }

  Future<dynamic> _handleMethod(MethodCall call) async {
    if (call.method == "triggerAssistant") {
      print("Assistant Triggered from Lock Screen!");
      _openAssistantUI();
    }
  }

  void _openAssistantUI() {
    // Navigate to Assistant Screen if not already there
    // Since this can happen any time, we use the navigator key
    navigatorKey.currentState?.push(
      MaterialPageRoute(builder: (_) => const AssistantDebugScreen()),
    );
  }
}
