enum IntentType {
  nextLecture,
  currentLecture,
  addTodo,
  listTodo,
  markTodoDone,
  addReminder,
  todaySummary,
  openApp,
  searchApp,
  callPhone,
  webSearch,
  sendMessage,
  unknown
}

class IntentResult {
  final IntentType intent;
  final Map<String, dynamic> parameters;
  final double confidence;

  IntentResult({
    required this.intent,
    this.parameters = const {},
    this.confidence = 1.0,
  });

  @override
  String toString() {
    return 'Intent: ${intent.name}, Data: $parameters';
  }
}
