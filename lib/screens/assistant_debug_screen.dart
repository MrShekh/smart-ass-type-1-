import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart'; // Import TTS
import '../services/intent_engine.dart';
import '../providers/todo_provider.dart';
import '../providers/timetable_provider.dart';
import '../core/native/android_control_service.dart';

class AssistantDebugScreen extends StatefulWidget {
  const AssistantDebugScreen({super.key});

  @override
  State<AssistantDebugScreen> createState() => _AssistantDebugScreenState();
}

class _AssistantDebugScreenState extends State<AssistantDebugScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _logs = [];
  
  late stt.SpeechToText _speech;
  final FlutterTts _flutterTts = FlutterTts(); // TTS Instance
  
  bool _isListening = false;
  bool _speechAvailable = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _initTts(); 
  }

  void _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setSpeechRate(0.5); // Normal speed
  }

  void _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() {
            if (status == 'notListening') _isListening = false;
            if (status == 'listening') _isListening = true;
          });
          _log("Speech Status: $status");
        },
        onError: (error) {
           if (!mounted) return;
           _log("Speech Error: ${error.errorMsg}");
        },
      );
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) _log("Speech Init Error: $e");
    }
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }
  
  void _toggleBackgroundService(bool value) async {
     if (value) {
       const MethodChannel('com.example.smart_ass/assistant').invokeMethod('startService');
       _log("Starting Background Service...");
     } 
  }

  void _processInput([String? input]) async {
    final text = input ?? _controller.text;
    if (text.trim().isEmpty) return;

    // Echo input
    setState(() {
      _logs.insert(0, ""); 
      _logs.insert(0, "> $text"); 
      _controller.clear();
    });

    // Parse Intent
    final intentEngine = IntentEngine(
       Provider.of<TodoProvider>(context, listen: false),
       Provider.of<TimetableProvider>(context, listen: false),
       AndroidControlService(), 
    );
    
    final result = await intentEngine.process(text);
    
    // Echo Result & Response
    setState(() {
      if (result.parameters.containsKey('response')) {
         final responseText = result.parameters['response'];
         _logs.insert(0, "  🤖 $responseText");
         _speak(responseText); 
      }
      _logs.insert(0, "  Intent: ${result.intent.name}");
    });
  }

  void _toggleListening() async {
    if (!_speechAvailable) {
      _log("Speech recognition not available");
      await _speech.initialize(); // Try again?
      return;
    }

    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
    } else {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) {
             _controller.text = val.recognizedWords;
             if (val.finalResult) {
                _processInput(val.recognizedWords);
             }
          },
        );
      } else {
        _log("Speech permission denied or not available");
      }
    }
  }

  void _log(String message) {
    if (!mounted) return;
    setState(() {
      _logs.insert(0, "[System] $message");
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Assistant Debug"),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'service') _toggleBackgroundService(true);
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'service', child: Text("Enable Lock Screen Access")),
            ],
          )
        ],
      ),
      backgroundColor: const Color(0xFF121212),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.all(16),
              itemCount: _logs.length,
              itemBuilder: (context, index) {
                final log = _logs[index];
                final isInput = log.startsWith("> ");
                final isSystem = log.startsWith("[System]");
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Text(
                    log,
                    style: TextStyle(
                      color: isInput ? Colors.cyanAccent : (isSystem ? Colors.grey : Colors.greenAccent),
                      fontFamily: 'Courier',
                      fontSize: 16,
                      fontWeight: isInput ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF1E1E1E),
              border: Border(top: BorderSide(color: Colors.white10)),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                  color: _isListening ? Colors.redAccent : Colors.white70,
                  onPressed: _toggleListening,
                  tooltip: "Listen",
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "Type or speak...",
                      hintStyle: TextStyle(color: Colors.white38),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _processInput(),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.blueAccent),
                  onPressed: () => _processInput(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
