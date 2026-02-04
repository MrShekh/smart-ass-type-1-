import '../models/intent_model.dart';
import '../providers/todo_provider.dart';
import '../providers/timetable_provider.dart';
import '../core/native/android_control_service.dart';
import '../core/native/contact_service.dart';
import 'package:flutter/material.dart';

class IntentEngine {
  final TodoProvider todoProvider;
  final TimetableProvider timetableProvider;
  final AndroidControlService androidControl;
  final ContactService contactService = ContactService(); // Internal instance

  IntentEngine(this.todoProvider, this.timetableProvider, this.androidControl);

  final Map<String, String> _appMap = {
    'youtube': 'com.google.android.youtube',
    'spotify': 'com.spotify.music',
    'whatsapp': 'com.whatsapp',
    'whatsapp business': 'com.whatsapp.w4b',
    'business whatsapp': 'com.whatsapp.w4b',
    'instagram': 'com.instagram.android',
    'chrome': 'com.android.chrome',
    'calendar': 'com.google.android.calendar',
    'maps': 'com.google.android.apps.maps',
    'gmail': 'com.google.android.gm',
    'flipkart': 'com.flipkart.android',
    'amazon': 'in.amazon.mShop.android.shopping',
    'linkedin': 'com.linkedin.android',
    'twitter': 'com.twitter.android',
    'x': 'com.twitter.android',
    'facebook': 'com.facebook.katana',
    'snapchat': 'com.snapchat.android',
    'telegram': 'org.telegram.messenger',
    'phonepe': 'com.phonepe.app',
    'paytm': 'net.one97.paytm',
    'gpay': 'com.google.android.apps.nbu.paisa.user',
    'google': 'com.google.android.googlequicksearchbox',
    'photos': 'com.google.android.apps.photos',
    'camera': 'com.android.camera',
  };

  /// Parses input, executes action, and returns a human-readable response.
  Future<IntentResult> process(String input) async {
    if (input.isEmpty) {
      return IntentResult(intent: IntentType.unknown, confidence: 0.0);
    }

    final text = input.toLowerCase().trim();

    // --- 0. ANDROID CONTROLS ---

    // Open App
    if (text.startsWith("open ")) {
      final appName = text.substring(5).trim();
      final packageName = _appMap[appName] ?? _appMap.values.firstWhere((e) => e.contains(appName), orElse: () => "");
      
      if (packageName.isNotEmpty) {
        bool success = await androidControl.openApp(packageName);
        if (success) {
          return IntentResult(
            intent: IntentType.openApp,
            parameters: {'app': appName, 'response': "Opening $appName..."}
          );
        } else {
           return IntentResult(
            intent: IntentType.openApp,
            parameters: {'response': "I failed to open $appName. It might not be installed or I don't have permission."}
          );
        }
      } else {
        // Try searching web if app not found? Or just generic open attempt?
        // For now, fail gracefully
         return IntentResult(
          intent: IntentType.openApp,
          parameters: {'response': "I don't know the package name for '$appName' yet."}
        );
      }
    }

    // Search in App
    // "search [query] in/on [app]"
    if (text.startsWith("search ")) {
       // regex parse
       final regex = RegExp(r"search (.+) (?:in|on) (.+)");
       final match = regex.firstMatch(text);
       if (match != null) {
          final query = match.group(1)!.trim();
          final appName = match.group(2)!.trim();
          final packageName = _appMap[appName];

          if (packageName != null) {
             await androidControl.searchInApp(packageName, query);
             return IntentResult(
               intent: IntentType.searchApp,
               parameters: {'app': appName, 'query': query, 'response': "Searching for '$query' on $appName."}
             );
          }
       }
    }

    // Call Phone
    if (text.startsWith("call ")) {
       final contactQuery = text.substring(5).trim();
       String? number;

       if (RegExp(r'^[0-9]+$').hasMatch(contactQuery)) {
          number = contactQuery;
       } else {
          // Lookup
          number = await contactService.getPhoneNumber(contactQuery);
       }

       if (number != null) {
          await androidControl.callPhone(number);
          return IntentResult(
            intent: IntentType.callPhone,
            parameters: {'number': number, 'response': "Calling $contactQuery..."}
          );
       } else {
           return IntentResult(
            intent: IntentType.callPhone,
            parameters: {'response': "Could not find a number for '$contactQuery'."}
          );
       }
    }

    // Send WhatsApp Message
    // Patterns:
    // 1. "whatsapp [number/name] [message]"
    // 2. "message [number/name] [message]"
    if (text.startsWith("whatsapp ") || text.startsWith("message ")) {
       String body = text.replaceFirst(RegExp(r'^(whatsapp|message)\s+'), '');
       // Body is now "9876543210 hello" or "kavu hello" or just "kavu"
       
       String target = "";
       String message = "";
       
       // Split by first space to separate target from message
       final parts = body.split(' ');
       target = parts[0]; // number or name
       
       if (parts.length > 1) {
         message = parts.sublist(1).join(' ');
       }
       
       // Resolve target to number
       String? number;
       if (RegExp(r'^[0-9+]+$').hasMatch(target)) {
          number = target;
       } else {
          // Lookup name
          number = await contactService.getPhoneNumber(target);
       }

       if (number != null) {
          bool isBusiness = text.contains("business");
          await androidControl.openWhatsApp(number, message: message, business: isBusiness);
          if (message.isNotEmpty) {
             return IntentResult(
              intent: IntentType.sendMessage,
              parameters: {'number': number, 'message': message, 'response': "Opening ${isBusiness ? 'WhatsApp Business' : 'WhatsApp'} chat with $target..."}
            );
          } else {
             return IntentResult(
              intent: IntentType.sendMessage,
              parameters: {'number': number, 'response': "Opening ${isBusiness ? 'WhatsApp Business' : 'WhatsApp'} chat with $target..."}
            );
          }
       } else {
           return IntentResult(
            intent: IntentType.sendMessage,
            parameters: {'response': "Could not find contact '$target' for WhatsApp."}
          );
       }
    }


    // --- 1. NEXT_LECTURE ---
    if (_containsAny(text, [
      "next lecture", 
      "upcoming class", 
      "next class", 
      "what's my next", 
      "when is my next"
    ])) {
      final lecture = timetableProvider.getNextLecture();
      if (lecture != null) {
        return IntentResult(
          intent: IntentType.nextLecture,
          parameters: {'response': "Your next lecture is ${lecture.subject} in Room ${lecture.room} at ${timetableProvider.formatTime(lecture.startTime)}."}
        );
      } else {
        return IntentResult(
          intent: IntentType.nextLecture,
          parameters: {'response': "You have no upcoming lectures today. Enjoy your free time!"}
        );
      }
    }

    // --- 2. CURRENT_LECTURE ---
    if (_containsAny(text, [
      "which lecture is now", 
      "current lecture", 
      "what lecture", 
      "class is now",
      "free time now",
      "do i have free time"
    ])) {
      // Basic check: is there a lecture happening RIGHT NOW?
      final now = TimeOfDay.now();
      
      try {
         final lecture = timetableProvider.lectures.firstWhere((l) {
            if (l.dayOfWeek != DateTime.now().weekday) return false;
            final start = l.startTime.hour * 60 + l.startTime.minute;
            final end = l.endTime.hour * 60 + l.endTime.minute;
            final curr = now.hour * 60 + now.minute;
            return curr >= start && curr < end;
         });
         return IntentResult(
            intent: IntentType.currentLecture,
            parameters: {'response': "You are currently in ${lecture.subject} class."}
         );
      } catch (e) {
          return IntentResult(
            intent: IntentType.currentLecture,
            parameters: {'response': "You are currently free!"}
         );
      }
    }

    // --- 3. ADD_TODO ---
    if (text.startsWith("add todo") || text.startsWith("new task")) {
      String task = "";
      if (text.startsWith("add todo")) {
        task = input.substring("add todo".length).trim(); 
      } else {
        task = input.substring("new task".length).trim();
      }
      
      if (task.isNotEmpty) {
        todoProvider.addTodo(task);
        return IntentResult(
          intent: IntentType.addTodo, 
          parameters: {'task': task, 'response': "Added '$task' to your list."}
        );
      } else {
         return IntentResult(
          intent: IntentType.addTodo, 
          parameters: {'response': "What task should I add?"}
        );
      }
    }

    // --- 4. LIST_TODO ---
    if (_containsAny(text, [
      "pending tasks",
      "my todos",
      "list todo",
      "what are my tasks",
      "check todos"
    ])) {
      final count = todoProvider.todos.where((t) => !t.isCompleted).length;
      if (count == 0) {
        return IntentResult(intent: IntentType.listTodo, parameters: {'response': "You have no pending tasks."});
      }
      // Get top 3
      final topTasks = todoProvider.todos.where((t) => !t.isCompleted).take(3).map((e) => e.title).join(", ");
      return IntentResult(
        intent: IntentType.listTodo, 
        parameters: {'response': "You have $count pending tasks. Top ones are: $topTasks."}
      );
    }

    // --- 5. MARK_TODO_DONE ---
    if (_containsAny(text, [
      "mark first task done",
      "mark task done",
      "task done",
      "checked off"
    ])) {
      // Logic: Mark the FIRST incomplete task as done
      try {
        final task = todoProvider.todos.firstWhere((t) => !t.isCompleted);
        todoProvider.toggleTodo(task.id);
        return IntentResult(
          intent: IntentType.markTodoDone,
          parameters: {'response': "Marked '${task.title}' as done."}
        );
      } catch (e) {
         return IntentResult(
          intent: IntentType.markTodoDone,
          parameters: {'response': "You have no tasks to mark as done."}
        );
      }
    }

    // --- 6. UNKNOWN ---
    return IntentResult(
      intent: IntentType.unknown, 
      confidence: 0.0,
      parameters: {'response': "I didn't capture that. Could you repeat?"}
    );
  }

  bool _containsAny(String text, List<String> phrases) {
    for (var phrase in phrases) {
      if (text.contains(phrase)) return true;
    }
    return false;
  }
  
  // Backwards compatibility wrapper
  Future<IntentResult> parse(String input) => process(input);
}
