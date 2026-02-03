
import '../models/intent_model.dart';
import '../providers/todo_provider.dart';
import '../providers/timetable_provider.dart';
import 'package:flutter/material.dart'; // For TimeOfDay

class IntentEngine {
  final TodoProvider todoProvider;
  final TimetableProvider timetableProvider;

  IntentEngine(this.todoProvider, this.timetableProvider);

  /// Parses input, executes action, and returns a human-readable response.
  IntentResult process(String input) {
    if (input.isEmpty) {
      return IntentResult(intent: IntentType.unknown, confidence: 0.0);
    }

    final text = input.toLowerCase().trim();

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
      final currentLecture = timetableProvider.lectures.firstWhere(
        (l) {
          if (l.dayOfWeek != DateTime.now().weekday) return false;
          final start = l.startTime.hour * 60 + l.startTime.minute;
          final end = l.endTime.hour * 60 + l.endTime.minute;
          final curr = now.hour * 60 + now.minute;
          return curr >= start && curr < end;
        },
        orElse: () => throw "No lecture", // A bit hacky effectively checks for existence
      );
      
      // Since firstWhere throws if not found, let's do it safely
      try {
         // Re-find safely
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
      final firstTask = todoProvider.todos.firstWhere((t) => !t.isCompleted, orElse: () => throw "No tasks");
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
  
  // Keep old parse for backwards compatibility or tests, but map it to process
  IntentResult parse(String input) => process(input);
}
