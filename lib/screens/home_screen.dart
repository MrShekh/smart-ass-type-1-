
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../models/todo.dart';
import 'timetable_screen.dart'; // Import TimetableScreen
import 'assistant_debug_screen.dart';

import 'dart:ui';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final List<Widget> _screens = [
    const TodoListScreen(),
    const TimetableScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: const Color(0xFF121212),
        selectedItemColor: Colors.blueAccent,
        unselectedItemColor: Colors.white38,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: "Tasks"),
          BottomNavigationBarItem(icon: Icon(Icons.school_outlined), label: "Timetable"),
        ],
      ),
    );
  }
}

class TodoListScreen extends StatelessWidget {
  const TodoListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final todoProvider = Provider.of<TodoProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Smart Ass", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy, color: Colors.cyanAccent),
            tooltip: 'AI Assistant',
            onPressed: () {
              Navigator.push(
                context, 
                MaterialPageRoute(builder: (_) => const AssistantDebugScreen())
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: todoProvider.todos.isEmpty
                  ? const Center(
                      child: Text(
                        "No tasks yet.\nAdd one to start!",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white54, fontSize: 18),
                      ),
                    )
                  : ReorderableListView.builder(
                      itemCount: todoProvider.todos.length,
                      onReorder: todoProvider.reorderTodos,
                      itemBuilder: (context, index) {
                        final todo = todoProvider.todos[index];
                        return Dismissible(
                          key: ValueKey(todo.id),
                          background: Container(color: Colors.red, alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20), child: const Icon(Icons.delete, color: Colors.white)),
                          onDismissed: (_) => todoProvider.removeTodo(todo.id),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1E1E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              leading: IconButton(
                                icon: Icon(
                                  todo.isCompleted ? Icons.check_circle : Icons.circle_outlined,
                                  color: todo.isCompleted ? Colors.greenAccent : Colors.white60,
                                ),
                                onPressed: () => todoProvider.toggleTodo(todo.id),
                              ),
                              title: Text(
                                todo.title,
                                style: TextStyle(
                                  color: todo.isCompleted ? Colors.white38 : Colors.white,
                                  fontSize: 18,
                                  decoration: todo.isCompleted ? TextDecoration.lineThrough : null,
                                  decorationColor: Colors.white38,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blueAccent,
        onPressed: () {
           _showAddTodoDialog(context, todoProvider);
        },
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  void _showAddTodoDialog(BuildContext context, TodoProvider provider) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text("Add Task", style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          autofocus: true,
          decoration: const InputDecoration(
            hintText: "What needs to be done?",
            hintStyle: TextStyle(color: Colors.white38),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
          ),
          onSubmitted: (_) {
             if (controller.text.isNotEmpty) {
                provider.addTodo(controller.text);
                Navigator.pop(context);
              }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                provider.addTodo(controller.text);
                Navigator.pop(context);
              }
            },
            child: const Text("Add", style: TextStyle(color: Colors.blueAccent)),
          ),
        ],
      ),
    );
  }
}
