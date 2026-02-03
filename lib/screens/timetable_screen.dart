
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/timetable_provider.dart';
import '../models/lecture.dart';
import '../providers/todo_provider.dart'; // For context access trick

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final timetableProvider = Provider.of<TimetableProvider>(context);
    // Setting context for TimeOfDay formatting in Provider (ugly hack mostly for quick dev)
    // Context is available for local formatting if needed for UI widgets

    // Group lectures by day
    Map<int, List<Lecture>> lecturesByDay = {};
    for (int i = 1; i <= 7; i++) {
        lecturesByDay[i] = [];
    }
    for (var l in timetableProvider.lectures) {
      lecturesByDay[l.dayOfWeek]?.add(l);
    }

    final List<String> weekDays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        title: const Text("Weekly Timetable", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active, color: Colors.white),
            onPressed: () {
              timetableProvider.scheduleNotifications();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Notifications Rescheduled")));
            },
          )
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 7,
        itemBuilder: (context, index) {
          int day = index + 1;
          List<Lecture> dayLectures = lecturesByDay[day] ?? [];
          
          if (dayLectures.isEmpty) {
             // Optional: Return minimal widget or hide empty days
             // return const SizedBox.shrink(); // Uncomment to hide empty days
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0, left: 4),
                  child: Text(
                    weekDays[index],
                    style: const TextStyle(
                      color: Colors.blueAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (dayLectures.isEmpty)
                   Container(
                     padding: const EdgeInsets.all(16),
                     decoration: BoxDecoration(
                       color: const Color(0xFF1E1E1E),
                       borderRadius: BorderRadius.circular(12),
                       border: Border.all(color: Colors.white10),
                     ),
                     child: const Center(child: Text("No lectures", style: TextStyle(color: Colors.white38))),
                   )
                else
                  ..._buildDailySchedule(dayLectures, day, context),
                  
                  // Add Button for this day
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: InkWell(
                      onTap: () => _showAddLectureDialog(context, timetableProvider, day),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A1A),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Icon(Icons.add, color: Colors.white24, size: 20),
                      ),
                    ),
                  )
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildDailySchedule(List<Lecture> lectures, int day, BuildContext context) {
    List<dynamic> items = List.from(lectures);
    
    // Add Lunch for Mon(1) to Fri(5)
    if (day >= 1 && day <= 5) {
      items.add("LUNCH_BREAK");
    }

    // Sort
    items.sort((a, b) {
       int timeA = a is Lecture ? (a.startTime.hour * 60 + a.startTime.minute) : (12 * 60 + 35);
       int timeB = b is Lecture ? (b.startTime.hour * 60 + b.startTime.minute) : (12 * 60 + 35);
       return timeA.compareTo(timeB);
    });

    return items.map((item) {
      if (item == "LUNCH_BREAK") {
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2C2C),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.orangeAccent.withOpacity(0.3)),
          ),
          child: const ListTile(
            leading: Icon(Icons.fastfood, color: Colors.orangeAccent),
            title: Text("Lunch Break", style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
            subtitle: Text("12:35 PM - 01:20 PM", style: TextStyle(color: Colors.white54)),
          ),
        );
      }
      
      final lecture = item as Lecture;
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          title: Text(
            lecture.subject,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 16),
          ),
          subtitle: Text(
             "${lecture.startTime.format(context)} - ${lecture.endTime.format(context)} • Room ${lecture.room}",
             style: const TextStyle(color: Colors.white54),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.white38),
            onPressed: () => Provider.of<TimetableProvider>(context, listen: false).removeLecture(lecture.id),
          ),
        ),
      );
    }).toList();
  }

  void _showAddLectureDialog(BuildContext context, TimetableProvider provider, int dayOfWeek) {
    final subjectCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    TimeOfDay startTime = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay endTime = const TimeOfDay(hour: 10, minute: 0);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E1E),
          title: const Text("Add Lecture", style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: subjectCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Subject", labelStyle: TextStyle(color: Colors.white54), enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24))),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: roomCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(labelText: "Room", labelStyle: TextStyle(color: Colors.white54), enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24))),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(context: context, initialTime: startTime);
                        if (t != null) setState(() => startTime = t);
                      },
                      child: Text("Start: ${startTime.format(context)}", style: const TextStyle(color: Colors.blueAccent)),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: () async {
                        final t = await showTimePicker(context: context, initialTime: endTime);
                        if (t != null) setState(() => endTime = t);
                      },
                      child: Text("End: ${endTime.format(context)}", style: const TextStyle(color: Colors.blueAccent)),
                    ),
                  ),
                ],
              )
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
            ),
            TextButton(
              onPressed: () {
                if (subjectCtrl.text.isNotEmpty) {
                  provider.addLecture(Lecture(
                    id: DateTime.now().toString(),
                    subject: subjectCtrl.text,
                    room: roomCtrl.text,
                    startTime: startTime,
                    endTime: endTime,
                    dayOfWeek: dayOfWeek,
                  ));
                  Navigator.pop(context);
                }
              },
              child: const Text("Add", style: TextStyle(color: Colors.blueAccent)),
            ),
          ],
        ),
      ),
    );
  }
}
