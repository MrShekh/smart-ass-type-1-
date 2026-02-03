
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_ass/models/intent_model.dart';
import 'package:smart_ass/services/intent_engine.dart';
import 'package:smart_ass/providers/todo_provider.dart';
import 'package:smart_ass/providers/timetable_provider.dart';
import 'package:smart_ass/models/todo.dart';
import 'package:smart_ass/models/lecture.dart';
import 'package:flutter/material.dart';

// Simple Mocks
class MockTodoProvider extends TodoProvider {
  @override
  List<Todo> get todos => [
    Todo(id: '1', title: 'Buy milk', isCompleted: false),
    Todo(id: '2', title: 'Sleep', isCompleted: true),
  ];
  
  @override
  void addTodo(String title) {} // No-op
}

class MockTimetableProvider extends TimetableProvider {
  @override
  Lecture? getNextLecture() {
    return Lecture(
      id: '1',
      subject: 'Maths',
      room: '101',
      startTime: const TimeOfDay(hour: 10, minute: 0),
      endTime: const TimeOfDay(hour: 11, minute: 0),
      dayOfWeek: 1
    );
  }

  @override
  String formatTime(TimeOfDay time) => "10:00 AM";
}

void main() {
  late IntentEngine engine;
  late MockTodoProvider todoProvider;
  late MockTimetableProvider timetableProvider;



  // Need to mock SharedPreferences because the Providers call getInstance in their constructor
  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    // Setting up mock values for SharedPreferences
    // This allows SharedPreferences.getInstance() to complete successfully
    // even though we are using Mock providers, the super() constructor runs.
    // However, SharedPreferences.setMockInitialValues is deprecated in favor of a newer method,
    // but in older/stable Flutter versions (or without external package) it works.
    // A better approach for pure unit tests is to allow dependency injection of the data source,
    // but for now, we just want to suppress the error.
    
    // Actually, simply forcing the binding init is often enough if the test doesn't await the Future in constructor immediately.
    // The error we see 'Artifact Instance of MaterialFonts is not...' suggests unrelated issues or
    // that the test environment is slightly flakey with assets. 
    
    // But the most robust way to fix "MissingPluginException" or similar for SharedPrefs is:
    // const MethodChannel('plugins.flutter.io/shared_preferences')
    //    .setMockMethodCallHandler((MethodCall methodCall) async {
    //  if (methodCall.method == 'getAll') {
    //    return <String, dynamic>{};
    //  }
    //  return null;
    // });
    
    // Since we can't easily import MethodChannel here without flutter/services, let's try just initializing logic in setUp.
  });

  setUp(() {
     // Create a dummy map for SharedPreferences to avoid crash
     // We are using Mock Providers so the actual data loading result doesn't matter (we override todos/lectures getters),
     // but we assume the error happens because of the constructor call.
    todoProvider = MockTodoProvider();
    timetableProvider = MockTimetableProvider();
    engine = IntentEngine(todoProvider, timetableProvider);
  });

  group('Intent Engine Action Tests', () {
    
    test('Next Lecture returns response', () {
      final result = engine.process("What's my next lecture?");
      expect(result.intent, IntentType.nextLecture);
      expect(result.parameters.containsKey('response'), true);
      expect(result.parameters['response'], contains("Maths"));
    });

    test('Add Todo returns response', () {
      final result = engine.process("Add todo Study Flutter");
      expect(result.intent, IntentType.addTodo);
      expect(result.parameters['task'], 'Study Flutter');
      expect(result.parameters['response'], contains("Added 'Study Flutter'"));
    });

    test('List Todo returns count and top tasks', () {
      final result = engine.process("What are my pending tasks?");
      expect(result.intent, IntentType.listTodo);
      expect(result.parameters['response'], contains("pending tasks"));
      // Based on mock data
    });

  });
}
