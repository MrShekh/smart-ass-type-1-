
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/todo.dart';
import '../services/wallpaper_service.dart';

class TodoProvider with ChangeNotifier {
  List<Todo> _todos = [];
  final WallpaperService _wallpaperService = WallpaperService();
  final GlobalKey _wallpaperKey = GlobalKey(); // Key for the widget to capture

  List<Todo> get todos => _todos;
  GlobalKey get wallpaperKey => _wallpaperKey;

  TodoProvider() {
    _loadTodos();
  }

  Future<void> _loadTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final String? todosString = prefs.getString('todos');
    if (todosString != null) {
      final List<dynamic> decoded = jsonDecode(todosString);
      _todos = decoded.map((e) => Todo.fromJson(e)).toList();
      notifyListeners();
    }
  }

  Future<void> _saveTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_todos.map((e) => e.toJson()).toList());
    await prefs.setString('todos', encoded);
    
    // Automatically update wallpaper when todos change
    // We delay slightly to ensure UI is repainted before capture? 
    // Actually, capturing requires the widget to be in the tree.
    // It is best called from the UI layer after a specific action or using a callback,
    // but calling it here might work if the widget is persistent.
    // However, capturing `BuildContext` inside a provider is tricky. 
    // We will initiate the update from the UI using a method on this provider 
    // that triggers the capture logic if we pass the context, or rely on the UI 
    // to listen to changes and trigger capture.
    
    // For now, let's keep save logic simple. The UI will call `updateWallpaper` explicitly.
  }

  void updateWallpaper() {
    // This function needs to be triggered after the UI updates.
    // Since capture requires the widget to be rendered, we might need a small delay
    Future.delayed(const Duration(milliseconds: 500), () {
        _wallpaperService.setWallpaperFromWidget(_wallpaperKey);
    });
  }

  void addTodo(String title) {
    _todos.add(Todo(
      id: DateTime.now().toString(),
      title: title,
    ));
    notifyListeners();
    _saveTodos();
    updateWallpaper();
  }

  void toggleTodo(String id) {
    final index = _todos.indexWhere((element) => element.id == id);
    if (index != -1) {
      _todos[index] = _todos[index].copyWith(
        isCompleted: !_todos[index].isCompleted,
      );
      notifyListeners();
      _saveTodos();
      updateWallpaper();
    }
  }

  void removeTodo(String id) {
    _todos.removeWhere((element) => element.id == id);
    notifyListeners();
    _saveTodos();
    updateWallpaper();
  }
  
  void reorderTodos(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final Todo item = _todos.removeAt(oldIndex);
    _todos.insert(newIndex, item);
    notifyListeners();
    _saveTodos();
    updateWallpaper();
  }
}
