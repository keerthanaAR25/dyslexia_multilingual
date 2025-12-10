// lib/screens/lesson_screen_enhanced.dart
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../models/learning_item.dart';
import '../services/content_service.dart';
import '../services/speech_recognition_service.dart';

class LessonScreenEnhanced extends StatefulWidget {
  @override
  _LessonScreenEnhancedState createState() => _LessonScreenEnhancedState();
}

class _LessonScreenEnhancedState extends State<LessonScreenEnhanced> with TickerProviderStateMixin {
  List<LearningItem> currentLesson = <LearningItem>[];
  int currentIndex = 0;
  bool isLoading = true;
  
  // Audio & Speech
  FlutterTts flutterTts = FlutterTts();
  late SpeechRecognitionService speechService;
  
  // Attempt tracking
  int currentAttempts = 0;
  int maxAttempts = 3;
  String spokenWord = '';
  bool isListeningToSpeech = false;
  String selectedLanguage = 'en-US'; // Default English
  
  // Session tracking
  Map<String, dynamic> sessionData = {};
  DateTime? wordStartTime;
  
  late AnimationController _scaleController;
  late AnimationController _micController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _micAnimation;
  
  @override
  void initState() {
    super.initState();
    speechService = SpeechRecognitionService();
    _loadLessonContent();
    _setupAnimations();
    _initTTS();
    _initSpeechRecognition();
  }
  
  void _setupAnimations() {
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
    
    _micController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);
    _micAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _micController, curve: Curves.easeInOut),
    );
  }
  
  void _initTTS() async {
    await flutterTts.setLanguage(selectedLanguage);
    await flutterTts.setSpeechRate(0.4);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);
  }
  
  void _initSpeechRecognition() async {
    await speechService.initialize();
  }
  
  Future<void> _loadLessonContent() async {
    final List<LearningItem> content = await ContentService.loadAlphabetContent();
    setState(() {
      currentLesson = content;
      isLoading = false;
      if (currentLesson.isNotEmpty) {
        _startNewWord();
      }
    });
  }
  
  void _startNewWord() {
    setState(() {
      currentAttempts = 0;
      spokenWord = '';
      wordStartTime = DateTime.now();
    });
    _playAudio(currentLesson[currentIndex].word);
  }
  
  Future<void> _playAudio(String word) async {
    try {
      await flutterTts.speak(word);
      _scaleController.forward().then((_) {
        _scaleController.reverse();
      });
    } catch (e) {
      print('Error with text-to-speech: $e');
    }
  }
  
  Future<void> _startListening() async {
    if (!speechService.isAvailable) {
      _showError('Speech recognition not available');
      return;
    }
    
    setState(() {
      isListeningToSpeech = true;
      spokenWord = 'Listening...';
    });
    
    await speechService.startListening(
      onResult: (result) {
        setState(() {
          spokenWord = result;
        });
        _checkSpeechMatch(result);
      },
      locale: selectedLanguage,
    );
    
    // Auto-stop after 5 seconds
    Future.delayed(Duration(seconds: 5), () {
      if (isListeningToSpeech) {
        _stopListening();
      }
    });
  }
  
  Future<void> _stopListening() async {
    await speechService.stopListening();
    setState(() {
      isListeningToSpeech = false;
    });
  }
  
  void _checkSpeechMatch(String spoken) {
    final currentItem = currentLesson[currentIndex];
    bool matches = speechService.matchesWord(spoken, currentItem.word);
    
    if (matches) {
      _stopListening();
      _onCorrectAnswer();
    } else {
      currentAttempts++;
      if (currentAttempts >= maxAttempts) {
        _stopListening();
        _onMaxAttemptsReached();
      }
    }
  }
  
  void _onCorrectAnswer() {
    _saveWordResult(true);
    _showSuccess('Great job! 🎉');
    
    Future.delayed(Duration(seconds: 2), () {
      _nextItem();
    });
  }
  
  void _onMaxAttemptsReached() {
    _saveWordResult(false);
    _showError('Let\'s try again! 💪');
    
    // Replay the word
    Future.delayed(Duration(seconds: 2), () {
      _playAudio(currentLesson[currentIndex].word);
      setState(() {
        currentAttempts = 0;
      });
    });
  }
  
  void _saveWordResult(bool success) {
    final currentItem = currentLesson[currentIndex];
    final timeTaken = DateTime.now().difference(wordStartTime!).inSeconds;
    
    sessionData[currentItem.word] = {
      'word': currentItem.word,
      'attempts': currentAttempts + 1,
      'success': success,
      'timeTaken': timeTaken,
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    print('📊 Word Result: ${sessionData[currentItem.word]}');
  }
  
  void _nextItem() {
    if (currentIndex < currentLesson.length - 1) {
      setState(() {
        currentIndex++;
      });
      _startNewWord();
    } else {
      _endSession();
    }
  }
  
  void _endSession() {
    print('📈 Session Complete: $sessionData');
    // TODO: Save to Firebase/MongoDB
    Navigator.pushReplacementNamed(context, '/rewards');
  }
  
  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 2),
      ),
    );
  }
  
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 2),
      ),
    );
  }
  
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    if (currentLesson.isEmpty) {
      return Scaffold(
        body: Center(child: Text('No content available')),
      );
    }
    
    final LearningItem currentItem = currentLesson[currentIndex];
    
    return Scaffold(
      backgroundColor: Color(0xFFF0F8FF),
      appBar: AppBar(
        title: Text('Learning Time 📚'),
        backgroundColor: Colors.lightBlue,
        actions: <Widget>[
          // Language Selector
          PopupMenuButton<String>(
            icon: Icon(Icons.language),
            onSelected: (String locale) {
              setState(() {
                selectedLanguage = locale;
              });
              _initTTS();
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem(value: 'en-US', child: Text('🇺🇸 English')),
                PopupMenuItem(value: 'ta-IN', child: Text('🇮🇳 Tamil')),
                PopupMenuItem(value: 'hi-IN', child: Text('🇮🇳 Hindi')),
              ];
            },
          ),
          Padding(
            padding: EdgeInsets.all(8.0),
            child: Center(
              child: Text(
                '${currentIndex + 1}/${currentLesson.length}',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: <Widget>[
                // Progress Bar
                LinearProgressIndicator(
                  value: (currentIndex + 1) / currentLesson.length,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                  minHeight: 8,
                ),
                
                SizedBox(height: 20),
                
                // Attempts Counter
                Text(
                  'Attempts: $currentAttempts / $maxAttempts',
                  style: TextStyle(
                    fontSize: 18,
                    color: currentAttempts >= maxAttempts ? Colors.red : Colors.blue,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                
                SizedBox(height: 20),
                
                // Main Content Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.3),
                        spreadRadius: 3,
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Column(
                    children: <Widget>[
                      // Letter
                      if (currentItem.letter != null)
                        Text(
                          currentItem.letter!,
                          style: TextStyle(
                            fontSize: 120,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue[800],
                          ),
                        ),
                      
                      SizedBox(height: 20),
                      
                      // Image
                      Container(
                        width: 200,
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            currentItem.imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.blue[100],
                                child: Center(
                                  child: Text(
                                    currentItem.word,
                                    style: TextStyle(fontSize: 24),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      
                      SizedBox(height: 20),
                      
                      // Word
                      Text(
                        currentItem.word,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                ),
                
                SizedBox(height: 20),
                
                // Speech Recognition Status
                if (isListeningToSpeech)
                  AnimatedBuilder(
                    animation: _micAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _micAnimation.value,
                        child: Container(
                          padding: EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: Colors.red[100],
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.mic, color: Colors.red, size: 30),
                              SizedBox(width: 10),
                              Text(
                                spokenWord,
                                style: TextStyle(fontSize: 18, color: Colors.red[800]),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                
                SizedBox(height: 30),
                
                // Control Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    // Listen Button
                    ElevatedButton(
                      onPressed: () => _playAudio(currentItem.word),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.volume_up, size: 30),
                          Text('Listen'),
                        ],
                      ),
                    ),
                    
                    // Speak Button
                    ElevatedButton(
                      onPressed: isListeningToSpeech ? _stopListening : _startListening,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isListeningToSpeech ? Colors.red : Colors.blue,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(isListeningToSpeech ? Icons.mic_off : Icons.mic, size: 30),
                          Text(isListeningToSpeech ? 'Stop' : 'Speak'),
                        ],
                      ),
                    ),
                    
                    // Skip Button
                    ElevatedButton(
                      onPressed: _nextItem,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.arrow_forward, size: 30),
                          Text('Skip'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
  
  @override
  void dispose() {
    flutterTts.stop();
    speechService.stopListening();
    _scaleController.dispose();
    _micController.dispose();
    super.dispose();
  }
}