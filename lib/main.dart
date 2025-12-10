import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:string_similarity/string_similarity.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

void main() {
  runApp(const DyslexiaLearningApp());
}

class DyslexiaLearningApp extends StatelessWidget {
  const DyslexiaLearningApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Learning Buddy',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        fontFamily: 'Roboto',
      ),
      home: const HomeScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// Language Model
class LanguageOption {
  final String code;
  final String name;
  final String flag;

  LanguageOption({
    required this.code,
    required this.name,
    required this.flag,
  });
}

// Available Languages
final List<LanguageOption> availableLanguages = [
  LanguageOption(code: 'en-US', name: 'English', flag: '🇺🇸'),
  LanguageOption(code: 'ta-IN', name: 'Tamil', flag: '🇮🇳'),
  LanguageOption(code: 'hi-IN', name: 'Hindi', flag: '🇮🇳'),
  LanguageOption(code: 'es-ES', name: 'Spanish', flag: '🇪🇸'),
  LanguageOption(code: 'fr-FR', name: 'French', flag: '🇫🇷'),
];

// Learning Content Model
class LearningItem {
  final String letter;
  final String word;
  final String imagePath;
  final Map<String, String>? translations;

  LearningItem({
    required this.letter,
    required this.word,
    required this.imagePath,
    this.translations,
  });

  String getWord(String languageCode) {
    if (translations != null && translations!.containsKey(languageCode)) {
      return translations![languageCode]!;
    }
    return word;
  }
}

// Session Result Model
class SessionResult {
  final String word;
  final int attempts;
  final bool success;
  final Duration timeTaken;
  final String language;
  final double similarity;

  SessionResult({
    required this.word,
    required this.attempts,
    required this.success,
    required this.timeTaken,
    required this.language,
    required this.similarity,
  });

  Map<String, dynamic> toJson() {
    return {
      'word': word,
      'attempts': attempts,
      'success': success,
      'timeTaken': timeTaken.inSeconds,
      'language': language,
      'similarity': similarity,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
}

// Home Screen
class HomeScreen extends StatelessWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE3F2FD),
      appBar: AppBar(
        title: const Row(
          children: [
            Text('Learning Buddy'),
            SizedBox(width: 8),
            Text('🎓', style: TextStyle(fontSize: 24)),
          ],
        ),
        backgroundColor: const Color(0xFF00BCD4),
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Column(
                    children: [
                      Text('⭐', style: TextStyle(fontSize: 64)),
                      SizedBox(height: 16),
                      Text(
                        'Ready to Learn?',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1976D2),
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Let's practice words together!",
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.8,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LearningScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4CAF50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow, size: 32),
                        SizedBox(width: 8),
                        Text('Start Learning', style: TextStyle(fontSize: 20)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: MediaQuery.of(context).size.width * 0.8,
                  height: 60,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RewardsScreen(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF9C27B0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.emoji_events, size: 32),
                        SizedBox(width: 8),
                        Text('My Rewards', style: TextStyle(fontSize: 20)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Learning Screen with Enhanced Features
class LearningScreen extends StatefulWidget {
  const LearningScreen({Key? key}) : super(key: key);

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen>
    with TickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;

  bool _isListening = false;
  bool _speechAvailable = false;
  String _recognizedText = '';
  int _currentIndex = 0;
  int _maxAttempts = 3;

  String _selectedLanguage = 'en-US';
  DateTime? _wordStartTime;
  List<SessionResult> _sessionResults = [];

  // <CHANGE> Per-language attempt tracking
  Map<String, int> _languageAttempts = {};
  double _currentSimilarity = 0.0;

  // <CHANGE> Letter color animation
  late AnimationController _letterColorController;
  late Animation<Color?> _letterColorAnimation;
  Color _letterColor = const Color(0xFF1976D2);

  final List<LearningItem> _learningItems = [
    LearningItem(
      letter: 'A',
      word: 'Apple',
      imagePath: 'assets/images/apple.png',
      translations: {
        'en-US': 'Apple',
        'ta-IN': 'ஆப்பிள்',
        'hi-IN': 'सेब',
        'es-ES': 'Manzana',
        'fr-FR': 'Pomme',
      },
    ),
    LearningItem(
      letter: 'B',
      word: 'Ball',
      imagePath: 'assets/images/ball.png',
      translations: {
        'en-US': 'Ball',
        'ta-IN': 'பந்து',
        'hi-IN': 'गेंद',
        'es-ES': 'Pelota',
        'fr-FR': 'Balle',
      },
    ),
    LearningItem(
      letter: 'C',
      word: 'Cat',
      imagePath: 'assets/images/cat.png',
      translations: {
        'en-US': 'Cat',
        'ta-IN': 'பூனை',
        'hi-IN': 'बिल्ली',
        'es-ES': 'Gato',
        'fr-FR': 'Chat',
      },
    ),
  ];

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    _initializeSpeech();
    _initializeTts();
    _wordStartTime = DateTime.now();

    // <CHANGE> Initialize letter color animation controller
    _letterColorController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _letterColorAnimation = ColorTween(
      begin: const Color(0xFF1976D2),
      end: const Color(0xFF1976D2),
    ).animate(_letterColorController);

    _letterColorAnimation.addListener(() {
      setState(() {
        _letterColor = _letterColorAnimation.value ?? const Color(0xFF1976D2);
      });
    });
  }

  Future<void> _initializeSpeech() async {
    try {
      _speechAvailable = await _speech.initialize(
        onStatus: (status) {
          print('[v0] Speech status: $status');
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          print('[v0] Speech error: $error');
          _showError('Speech error: ${error.errorMsg}');
          setState(() => _isListening = false);
        },
      );

      if (_speechAvailable) {
        print('[v0] Speech recognition initialized');
      } else {
        _showError('Speech recognition not available');
      }
    } catch (e) {
      print('[v0] Speech init error: $e');
      _showError('Could not initialize speech recognition');
    }
  }

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage(_selectedLanguage);
    await _flutterTts.setSpeechRate(0.4);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    print('[v0] TTS initialized for language: $_selectedLanguage');
  }

  // <CHANGE> Update language change to reset per-language attempts
  Future<void> _changeLanguage(String newLanguage) async {
    setState(() {
      _selectedLanguage = newLanguage;
      _languageAttempts[newLanguage] = _languageAttempts[newLanguage] ?? 0;
      _maxAttempts = 3;
    });
    await _flutterTts.setLanguage(newLanguage);
    print('[v0] Language changed to: $newLanguage, Attempts: ${_languageAttempts[newLanguage]}');

    _speak(_learningItems[_currentIndex].getWord(_selectedLanguage));
  }

  Future<void> _speak(String text) async {
    try {
      // <CHANGE> Animate letter to listening color (yellow)
      _animateLetterColor(const Color(0xFFFFD700));

      await _flutterTts.speak(text);
      print('[v0] Speaking: $text in $_selectedLanguage');
    } catch (e) {
      print('[v0] TTS error: $e');
      _showError('Could not speak the word');
    }
  }

  // <CHANGE> Letter color animation method
  void _animateLetterColor(Color targetColor) {
    _letterColorAnimation = ColorTween(
      begin: _letterColor,
      end: targetColor,
    ).animate(_letterColorController);

    _letterColorController.forward(from: 0.0);
  }

  void _listen() async {
    if (!_speechAvailable) {
      _showError('Speech recognition not available. Check permissions.');
      return;
    }

    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);

      // <CHANGE> Reset letter color to blue when stopped
      _animateLetterColor(const Color(0xFF1976D2));
      print('[v0] Stopped listening');
      return;
    }

    setState(() {
      _isListening = true;
      _recognizedText = '';
      _currentSimilarity = 0.0;
    });

    try {
      // <CHANGE> Animate letter to orange while listening
      _animateLetterColor(const Color(0xFFFF9800));

      await _speech.listen(
        onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords;
          });
          print('[v0] Recognized: $_recognizedText');

          // <CHANGE> Update letter color based on partial match
          final currentWord = _learningItems[_currentIndex].getWord(_selectedLanguage);
          final similarity = _recognizedText.toLowerCase().similarityTo(currentWord.toLowerCase());
          setState(() {
            _currentSimilarity = similarity;
          });

          if (similarity >= 0.7) {
            _animateLetterColor(const Color(0xFF4CAF50)); // Green for match
          } else if (similarity >= 0.4) {
            _animateLetterColor(const Color(0xFFFFB74D)); // Orange for partial
          }

          if (result.finalResult && _recognizedText.isNotEmpty) {
            _checkAnswer(_recognizedText);
          }
        },
        localeId: _selectedLanguage,
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 5),
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      );
      print('[v0] Listening in $_selectedLanguage...');
    } catch (e) {
      print('[v0] Listen error: $e');
      setState(() => _isListening = false);
      _showError('Could not start listening: $e');
    }
  }

  void _checkAnswer(String spokenWord) async {
    await _speech.stop();

    final currentWord = _learningItems[_currentIndex].getWord(_selectedLanguage);
    final similarity = spokenWord.toLowerCase().similarityTo(currentWord.toLowerCase());

    print('[v0] Check: "$spokenWord" vs "$currentWord" = ${(similarity * 100).toStringAsFixed(1)}%');

    // <CHANGE> Update per-language attempts
    _languageAttempts[_selectedLanguage] = (_languageAttempts[_selectedLanguage] ?? 0) + 1;
    int currentAttempts = _languageAttempts[_selectedLanguage]!;

    setState(() {
      _isListening = false;
      _currentSimilarity = similarity;
    });

    if (similarity >= 0.6) {
      print('[v0] CORRECT! Similarity: ${(similarity * 100).toStringAsFixed(1)}%');
      // <CHANGE> Animate letter to green for success
      _animateLetterColor(const Color(0xFF4CAF50));
      _saveResult(true, similarity);
      _showSuccessDialog(similarity);
    } else if (currentAttempts >= _maxAttempts) {
      print('[v0] Max attempts reached for language $_selectedLanguage');
      // <CHANGE> Animate letter to red for failure
      _animateLetterColor(const Color(0xFFF44336));
      _saveResult(false, similarity);
      _showMaxAttemptsDialog(similarity);
    } else {
      print('[v0] Try again - Attempt $currentAttempts/$_maxAttempts');
      _showTryAgainDialog(similarity, currentAttempts);
    }
  }

  void _saveResult(bool success, double similarity) {
    final timeTaken = DateTime.now().difference(_wordStartTime!);
    final result = SessionResult(
      word: _learningItems[_currentIndex].getWord(_selectedLanguage),
      attempts: _languageAttempts[_selectedLanguage] ?? 0,
      success: success,
      timeTaken: timeTaken,
      language: _selectedLanguage,
      similarity: similarity,
    );
    _sessionResults.add(result);
    print('[v0] Saved: ${result.word} - ${success ? "✅" : "❌"} (${(similarity * 100).toStringAsFixed(1)}%)');
  }

  void _nextWord() {
    if (_currentIndex < _learningItems.length - 1) {
      setState(() {
        _currentIndex++;
        _letterColor = const Color(0xFF1976D2);
        _recognizedText = '';
        _currentSimilarity = 0.0;
        _wordStartTime = DateTime.now();
        // <CHANGE> Reset attempts for new word in current language
        _languageAttempts[_selectedLanguage] = 0;
      });
      _speak(_learningItems[_currentIndex].getWord(_selectedLanguage));
      print('[v0] Next word: ${_learningItems[_currentIndex].getWord(_selectedLanguage)}');
    } else {
      print('[v0] Session complete!');
      _endSession();
    }
  }

  void _endSession() async {
    await _saveSessionToStorage();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SessionCompleteScreen(results: _sessionResults),
        ),
      );
    }
  }

  Future<void> _saveSessionToStorage() async {
    final prefs = await SharedPreferences.getInstance();

    final sessions = prefs.getStringList('learning_sessions') ?? [];
    sessions.add(jsonEncode({
      'date': DateTime.now().toIso8601String(),
      'results': _sessionResults.map((r) => r.toJson()).toList(),
    }));
    await prefs.setStringList('learning_sessions', sessions);

    // <CHANGE> Update per-language stats
    for (var result in _sessionResults) {
      final langKey = 'stars_${result.language}';
      final langLessonsKey = 'lessons_${result.language}';

      if (result.success) {
        final currentStars = prefs.getInt(langKey) ?? 0;
        await prefs.setInt(langKey, currentStars + 10);
      }

      final currentLessons = prefs.getInt(langLessonsKey) ?? 0;
      await prefs.setInt(langLessonsKey, currentLessons + 1);
    }

    final totalStars = prefs.getInt('total_stars') ?? 0;
    final earnedStars = _sessionResults.where((r) => r.success).length * 10;
    await prefs.setInt('total_stars', totalStars + earnedStars);

    final lessons = prefs.getInt('lessons_completed') ?? 0;
    await prefs.setInt('lessons_completed', lessons + 1);

    print('[v0] Session saved with per-language tracking');
  }

  void _showSuccessDialog(double similarity) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Great Job!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('You said it correctly!'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[50],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.green),
              ),
              child: Column(
                children: [
                  const Text('Match Similarity', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text(
                    '${(similarity * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _nextWord();
            },
            child: const Text('Next Word'),
          ),
        ],
      ),
    );
  }

  void _showTryAgainDialog(double similarity, int currentAttempts) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Try Again!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('You said: "$_recognizedText"'),
            const SizedBox(height: 8),
            Text('Target: "${_learningItems[_currentIndex].getWord(_selectedLanguage)}"'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.orange),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Similarity', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(
                        '${(similarity * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Attempts', style: TextStyle(fontSize: 12, color: Colors.grey)),
                      Text(
                        '$currentAttempts/$_maxAttempts',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: currentAttempts >= _maxAttempts ? Colors.red : Colors.blue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _speak(_learningItems[_currentIndex].getWord(_selectedLanguage));
            },
            child: const Text('Listen Again'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _listen();
            },
            child: const Text('Try Speaking'),
          ),
        ],
      ),
    );
  }

  void _showMaxAttemptsDialog(double similarity) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Keep Practicing!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('The word was: ${_learningItems[_currentIndex].getWord(_selectedLanguage)}'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.red),
              ),
              child: Column(
                children: [
                  const Text('Final Similarity', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  Text(
                    '${(similarity * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.red),
                  ),
                  const SizedBox(height: 8),
                  const Text('Max attempts reached - moving to next word', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _nextWord();
            },
            child: const Text('Next Word'),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _letterColorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = _learningItems[_currentIndex];
    final currentWord = currentItem.getWord(_selectedLanguage);
    final currentAttempts = _languageAttempts[_selectedLanguage] ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('Learning Time'),
            SizedBox(width: 8),
            Text('📚', style: TextStyle(fontSize: 24)),
          ],
        ),
        backgroundColor: const Color(0xFF00BCD4),
        actions: [
          PopupMenuButton<String>(
            icon: Row(
              children: [
                Text(
                  availableLanguages.firstWhere((l) => l.code == _selectedLanguage).flag,
                  style: const TextStyle(fontSize: 24),
                ),
                const Icon(Icons.arrow_drop_down),
              ],
            ),
            onSelected: _changeLanguage,
            itemBuilder: (context) {
              return availableLanguages.map((lang) {
                return PopupMenuItem<String>(
                  value: lang.code,
                  child: Row(
                    children: [
                      Text(lang.flag, style: const TextStyle(fontSize: 20)),
                      const SizedBox(width: 10),
                      Text(lang.name),
                      if (lang.code == _selectedLanguage)
                        const Padding(
                          padding: EdgeInsets.only(left: 10),
                          child: Icon(Icons.check, color: Colors.green),
                        ),
                    ],
                  ),
                );
              }).toList();
            },
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Center(
              child: Text(
                '${_currentIndex + 1}/${_learningItems.length}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: (_currentIndex + 1) / _learningItems.length,
              backgroundColor: Colors.grey[200],
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50)),
              minHeight: 8,
            ),

            // <CHANGE> Enhanced attempts counter with color feedback
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: currentAttempts >= _maxAttempts
                      ? Colors.red[50]
                      : Colors.blue[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: currentAttempts >= _maxAttempts
                        ? Colors.red
                        : Colors.blue,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Language:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(_selectedLanguage),
                    const Spacer(),
                    const Text('Attempts:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      '$currentAttempts / $_maxAttempts',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: currentAttempts >= _maxAttempts
                            ? Colors.red
                            : Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    const SizedBox(height: 20),

                    // <CHANGE> Animated letter with color changes
                    AnimatedBuilder(
                      animation: _letterColorAnimation,
                      builder: (context, child) {
                        return Text(
                          currentItem.letter,
                          style: TextStyle(
                            fontSize: 120,
                            fontWeight: FontWeight.bold,
                            color: _letterColor,
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 20),

                    Container(
                      width: 250,
                      height: 250,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          currentItem.imagePath,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.image, size: 100, color: Colors.grey),
                                const SizedBox(height: 10),
                                Text(
                                  currentWord,
                                  style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.blue, width: 2),
                      ),
                      child: Text(
                        currentWord,
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // <CHANGE> Real-time similarity display
                    if (_recognizedText.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.orange, width: 2),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'You said:',
                              style: TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '"$_recognizedText"',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Match: ${(_currentSimilarity * 100).toStringAsFixed(1)}%',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: _currentSimilarity >= 0.6
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ElevatedButton(
                        onPressed: () => _speak(currentWord),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF9800),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.volume_up, size: 28),
                            SizedBox(height: 4),
                            Text('Listen', style: TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ElevatedButton(
                        onPressed: _listen,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isListening ? Colors.red : const Color(0xFF2196F3),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_isListening ? Icons.mic : Icons.mic_none, size: 28),
                            const SizedBox(height: 4),
                            Text(
                              _isListening ? 'Stop' : 'Speak',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: ElevatedButton(
                        onPressed: () {
                          _saveResult(false, 0.0);
                          _nextWord();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4CAF50),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.arrow_forward, size: 28),
                            SizedBox(height: 4),
                            Text('Skip', style: TextStyle(fontSize: 14)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ... existing code ...

class SessionCompleteScreen extends StatelessWidget {
  final List<SessionResult> results;

  const SessionCompleteScreen({Key? key, required this.results}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final successCount = results.where((r) => r.success).length;
    final starsEarned = successCount * 10;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session Complete'),
        backgroundColor: const Color(0xFF9C27B0),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.celebration, size: 100, color: Color(0xFF9C27B0)),
                const SizedBox(height: 20),
                const Text(
                  'Great Job!',
                  style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  "You're learning so well!",
                  style: TextStyle(fontSize: 20, color: Colors.grey),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.star, size: 50, color: Colors.orange),
                      const SizedBox(height: 10),
                      const Text('Stars Earned', style: TextStyle(fontSize: 18)),
                      Text(
                        '$starsEarned',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const Text(
                        'Keep learning to earn more!',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.check_circle, size: 50, color: Colors.green),
                      const SizedBox(height: 10),
                      const Text('Words Mastered', style: TextStyle(fontSize: 18)),
                      Text(
                        '$successCount / ${results.length}',
                        style: const TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ),
                // <CHANGE> Add detailed results with similarity scores
                const SizedBox(height: 30),
                const Text(
                  'Session Details',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: results.length,
                    itemBuilder: (context, index) {
                      final result = results[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    result.word,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Attempts: ${result.attempts} | Similarity: ${(result.similarity * 100).toStringAsFixed(1)}%',
                                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              result.success ? Icons.check_circle : Icons.cancel,
                              color: result.success ? Colors.green : Colors.red,
                              size: 24,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const HomeScreen()),
                      (route) => false,
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4CAF50),
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                  ),
                  child: const Text('Back to Home', style: TextStyle(fontSize: 20)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ... existing code ...

class RewardsScreen extends StatefulWidget {
  const RewardsScreen({Key? key}) : super(key: key);

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> {
  int _totalStars = 0;
  int _lessonsCompleted = 0;
  List<String> _badges = [];
  Map<String, int> _languageStats = {};

  @override
  void initState() {
    super.initState();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    final prefs = await SharedPreferences.getInstance();

    // <CHANGE> Load per-language stats
    Map<String, int> langStats = {};
    for (var lang in availableLanguages) {
      langStats[lang.name] = prefs.getInt('lessons_${lang.code}') ?? 0;
    }

    setState(() {
      _totalStars = prefs.getInt('total_stars') ?? 0;
      _lessonsCompleted = prefs.getInt('lessons_completed') ?? 0;
      _badges = _calculateBadges();
      _languageStats = langStats;
    });
    print('[v0] Loaded: Stars=$_totalStars, Lessons=$_lessonsCompleted, Languages=${_languageStats.length}');
  }

  List<String> _calculateBadges() {
    List<String> badges = [];
    if (_lessonsCompleted >= 1) badges.add('First Word');
    if (_totalStars >= 10) badges.add('Star Collector');
    if (_lessonsCompleted >= 5) badges.add('Learning Champion');
    if (_totalStars >= 50) badges.add('Super Star');
    if (_lessonsCompleted >= 10) badges.add('Alphabet Master');
    if (_languageStats.values.where((v) => v > 0).length >= 3) badges.add('Polyglot Learner');
    return badges;
  }

  Future<void> _resetProgress() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Progress?'),
        content: const Text('This will delete all your stars, lessons, and badges. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('total_stars', 0);
      await prefs.setInt('lessons_completed', 0);
      await prefs.setStringList('learning_sessions', []);

      // <CHANGE> Reset per-language stats
      for (var lang in availableLanguages) {
        await prefs.remove('stars_${lang.code}');
        await prefs.remove('lessons_${lang.code}');
      }

      _loadAchievements();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Progress reset successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('My Achievements'),
            SizedBox(width: 8),
            Text('🏆', style: TextStyle(fontSize: 24)),
          ],
        ),
        backgroundColor: const Color(0xFF9C27B0),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAchievements,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: _resetProgress,
            tooltip: 'Reset Progress',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF9C27B0), Color(0xFFBA68C8)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.celebration, size: 60, color: Colors.white),
                      SizedBox(height: 10),
                      Text(
                        'Great Job!',
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        "You're learning so well!",
                        style: TextStyle(fontSize: 18, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.star, size: 40, color: Colors.orange),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Stars Earned',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$_totalStars',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                            const Text(
                              'Keep learning to earn more!',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.green[100],
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.check_circle, size: 40, color: Colors.green),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lessons Completed',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$_lessonsCompleted',
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                            const Text(
                              "You're making great progress!",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // <CHANGE> Add per-language progress section
                const SizedBox(height: 30),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Progress by Language',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                ..._languageStats.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: entry.value > 0
                                  ? Colors.blue[100]
                                  : Colors.grey[200],
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${entry.value} lessons',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: entry.value > 0 ? Colors.blue : Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),

                const SizedBox(height: 30),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Icon(Icons.military_tech, color: Colors.amber, size: 28),
                      SizedBox(width: 8),
                      Text(
                        'My Badges',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                _badges.isEmpty
                    ? Container(
                        padding: const EdgeInsets.all(30),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Center(
                          child: Text(
                            'Complete lessons to earn badges!',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ),
                      )
                    : Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _badges.map((badge) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.amber, Colors.orange],
                              ),
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.orange.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.emoji_events, color: Colors.white),
                                const SizedBox(width: 8),
                                Text(
                                  badge,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}