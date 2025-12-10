import 'package:flutter_tts/flutter_tts.dart';

class AudioService {
  static FlutterTts flutterTts = FlutterTts();
  
  static Future<void> initializeTTS({String language = 'en-US'}) async {
    await flutterTts.setLanguage(language);
    await flutterTts.setSpeechRate(0.4); // Slow for children
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }
  
  static Future<void> speak(String text) async {
    await flutterTts.speak(text);
  }
  
  static Future<void> stop() async {
    await flutterTts.stop();
  }
  
  // Change language on the fly
  static Future<void> setLanguage(String languageCode) async {
    await flutterTts.setLanguage(languageCode);
  }
}