import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechRecognitionService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;
  String _lastWords = '';
  
  // Initialize speech recognition
  Future<bool> initialize() async {
    _isAvailable = await _speech.initialize(
      onStatus: (status) => print('Speech Status: $status'),
      onError: (error) => print('Speech Error: $error'),
    );
    return _isAvailable;
  }
  
  // Start listening for speech
  Future<void> startListening({
    required Function(String) onResult,
    String? locale,
  }) async {
    if (!_isAvailable) {
      await initialize();
    }
    
    if (_isAvailable && !_isListening) {
      _isListening = true;
      await _speech.listen(
        onResult: (result) {
          _lastWords = result.recognizedWords;
          onResult(_lastWords);
        },
        localeId: locale ?? 'en-US',
        listenFor: Duration(seconds: 5),
        pauseFor: Duration(seconds: 3),
        partialResults: true,
        cancelOnError: true,
      );
    }
  }
  
  // Stop listening
  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
    }
  }
  
  // Check if speech matches target word
  bool matchesWord(String spokenWord, String targetWord, {double threshold = 0.7}) {
    String spoken = spokenWord.toLowerCase().trim();
    String target = targetWord.toLowerCase().trim();
    
    // Exact match
    if (spoken == target) return true;
    
    // Contains match
    if (spoken.contains(target) || target.contains(spoken)) return true;
    
    // Similarity match
    double similarity = _calculateSimilarity(spoken, target);
    return similarity >= threshold;
  }
  
  // Calculate string similarity (0.0 to 1.0)
  double _calculateSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;
    
    int maxLen = s1.length > s2.length ? s1.length : s2.length;
    int distance = _levenshteinDistance(s1, s2);
    
    return 1.0 - (distance / maxLen);
  }
  
  // Levenshtein distance algorithm
  int _levenshteinDistance(String s1, String s2) {
    List<List<int>> d = List.generate(
      s1.length + 1,
      (i) => List.filled(s2.length + 1, 0),
    );
    
    for (int i = 0; i <= s1.length; i++) {
      d[i][0] = i;
    }
    
    for (int j = 0; j <= s2.length; j++) {
      d[0][j] = j;
    }
    
    for (int i = 1; i <= s1.length; i++) {
      for (int j = 1; j <= s2.length; j++) {
        int cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        d[i][j] = [
          d[i - 1][j] + 1,
          d[i][j - 1] + 1,
          d[i - 1][j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
    }
    
    return d[s1.length][s2.length];
  }
  
  bool get isListening => _isListening;
  bool get isAvailable => _isAvailable;
  String get lastWords => _lastWords;
}