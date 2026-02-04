class Routine {
  final String id;
  final String name; 
  final String time; // "07:30 AM" or "6-7 PM"
  final List<String> days; // ["Mon", "Fri"]
  final String type; // "habit", "task", "reminder"

  Routine({
    required this.id,
    required this.name,
    required this.time,
    required this.days,
    required this.type,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'time': time,
    'days': days,
    'type': type,
  };

  factory Routine.fromJson(Map<String, dynamic> json) {
    return Routine(
      id: json['id'],
      name: json['name'],
      time: json['time'],
      days: List<String>.from(json['days']),
      type: json['type'],
    );
  }
}
