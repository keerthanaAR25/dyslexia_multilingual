import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/learning_item.dart';

class ContentService {
  // Load alphabet content (A-Apple, B-Ball, C-Cat)
  static Future<List<LearningItem>> loadAlphabetContent() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/learning_content.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);
      
      final List<dynamic> alphabetData = jsonData['learning_content']['alphabet'];
      
      return alphabetData.map((item) => LearningItem.fromJson(item)).toList();
    } catch (e) {
      print('❌ Error loading alphabet content: $e');
      return _getFallbackAlphabetContent();
    }
  }
  
  // Load numbers content (1-One, 2-Two, 3-Three)
  static Future<List<LearningItem>> loadNumbersContent() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/learning_content.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);
      
      final List<dynamic> numbersData = jsonData['learning_content']['numbers'];
      
      return numbersData.map((item) => LearningItem.fromJson(item)).toList();
    } catch (e) {
      print('❌ Error loading numbers content: $e');
      return [];
    }
  }
  
  // Load objects content (House, Tree, Car)
  static Future<List<LearningItem>> loadObjectsContent() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/learning_content.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);
      
      final List<dynamic> objectsData = jsonData['learning_content']['simple_objects'];
      
      return objectsData.map((item) => LearningItem.fromJson(item)).toList();
    } catch (e) {
      print('❌ Error loading objects content: $e');
      return [];
    }
  }
  
  // Load ALL content
  static Future<List<LearningItem>> loadAllContent() async {
    try {
      final alphabet = await loadAlphabetContent();
      final numbers = await loadNumbersContent();
      final objects = await loadObjectsContent();
      
      return [...alphabet, ...numbers, ...objects];
    } catch (e) {
      print('❌ Error loading all content: $e');
      return _getFallbackAlphabetContent();
    }
  }
  
  // Fallback content if JSON fails (uses your existing images)
  static List<LearningItem> _getFallbackAlphabetContent() {
    return [
      LearningItem(
        id: 'a1',
        letter: 'A',
        word: 'Apple',
        imagePath: 'assets/images/apple.png',
        difficulty: 1,
        category: 'alphabet',
      ),
      LearningItem(
        id: 'b1',
        letter: 'B',
        word: 'Ball',
        imagePath: 'assets/images/ball.png',
        difficulty: 1,
        category: 'alphabet',
      ),
      LearningItem(
        id: 'c1',
        letter: 'C',
        word: 'Cat',
        imagePath: 'assets/images/cat.png',
        difficulty: 1,
        category: 'alphabet',
      ),
      LearningItem(
        id: 'h1',
        word: 'House',
        imagePath: 'assets/images/house.png',
        difficulty: 2,
        category: 'objects',
      ),
      LearningItem(
        id: 't1',
        word: 'Tree',
        imagePath: 'assets/images/tree.png',
        difficulty: 2,
        category: 'objects',
      ),
    ];
  }
  
  // Get configuration settings
  static Future<Map<String, dynamic>> loadConfig() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/data/learning_content.json');
      final Map<String, dynamic> jsonData = json.decode(jsonString);
      
      return jsonData['config'] ?? _getDefaultConfig();
    } catch (e) {
      print('❌ Error loading config: $e');
      return _getDefaultConfig();
    }
  }
  
  static Map<String, dynamic> _getDefaultConfig() {
    return {
      'max_attempts': 3,
      'audio_enabled': true,
      'visual_cues': true,
      'celebration_sounds': true,
    };
  }
}