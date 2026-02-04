import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/routine.dart';

class MemoryService {
  static const String _routinesKey = 'user_routines';
  static const String _userNameKey = 'user_name';
  static const String _preferencesKey = 'user_preferences';

  Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
  }

  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  Future<void> addRoutine(Routine routine) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> routinesJson = prefs.getStringList(_routinesKey) ?? [];
    routinesJson.add(jsonEncode(routine.toJson()));
    await prefs.setStringList(_routinesKey, routinesJson);
  }

  Future<List<Routine>> getRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    List<String> routinesJson = prefs.getStringList(_routinesKey) ?? [];
    return routinesJson.map((e) => Routine.fromJson(jsonDecode(e))).toList();
  }

  Future<void> clearRoutines() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_routinesKey);
  }
}
