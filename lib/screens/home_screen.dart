
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/todo_provider.dart';
import '../models/todo.dart';
import 'dart:ui';

class TodoWallpaperWidget extends StatelessWidget {
  const TodoWallpaperWidget({super.key});

  @override
  Widget build(BuildContext context) {
    // This widget is what will be drawn on the wallpaper.
    // It should look simple, elegant, and readable on a lock screen.
    // Using a dark background or transparent (if overlaying) but for captured image 
    // we need a solid background or a nice gradient.
    
    final todos = Provider.of<TodoProvider>(context).todos;

    return Container(
      width: 1080, // High resolution width target
      height: 1920, // High resolution height target
      decoration: const BoxDecoration(
        color: Color(0xFF121212), // Deep dark background
      ),
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Tasks",
            style: TextStyle(
              color: Colors.white,
              fontSize: 64,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              fontFamily: 'Inter', // Or system default if not added
            ),
          ),
          const SizedBox(height: 10),
          Text(
            "${DateTime.now().day}/${DateTime.now().month} • ${todos.where((t) => !t.isCompleted).length} Remaining",
            style: const TextStyle(
              color: Colors.grey,
              fontSize: 24,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 60),
          if (todos.isEmpty)
             const Center(
               child: Text(
                 "All caught up!",
                 style: TextStyle(color: Colors.white54, fontSize: 30),
               ),
             )
          else
            ...todos.take(10).map((todo) => Padding( // Limit to 10 for wallpaper to fit
              padding: const EdgeInsets.only(bottom: 24.0),
              child: Row(
                children: [
                   Icon(
                     todo.isCompleted ? Icons.check_circle : Icons.circle_outlined,
                     color: todo.isCompleted ? Colors.greenAccent : Colors.white70,
                     size: 32,
                   ),
                   const SizedBox(width: 20),
                   Expanded(
                     child: Text(
                       todo.title,
                       style: TextStyle(
                         color: todo.isCompleted ? Colors.white38 : Colors.white,
                         fontSize: 28,
                         decoration: todo.isCompleted ? TextDecoration.lineThrough : null,
                         decorationColor: Colors.white38,
                       ),
                       maxLines: 2,
                       overflow: TextOverflow.ellipsis,
                     ),
                   ),
                ],
              ),
            )).toList(),
        ],
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final todoProvider = Provider.of<TodoProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Smart Ass Todo", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.wallpaper, color: Colors.white),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Updating Wallpaper...")),
              );
              todoProvider.updateWallpaper();
            },
          )
        ],
      ),
      body: Stack(
        children: [
          // The hidden widget used for generating the wallpaper
          Transform.translate(
            offset: const Offset(0, -3000), // Move it off-screen
            child: RepaintBoundary(
              key: todoProvider.wallpaperKey,
              child: const OverflowBox(
                minWidth: 1080,
                maxWidth: 1080,
                minHeight: 1920,
                maxHeight: 1920,
                alignment: Alignment.center,
                child: Material(
                  // Material is needed if TodoWallpaperWidget uses Theme or standard widgets expecting Material
                  child: TodoWallpaperWidget()
                ), 
              ),
            ),
          ),
          
          // Main List View
          Padding(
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
        ],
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
