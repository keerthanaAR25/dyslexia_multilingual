// This defines what a "learning item" looks like
class LearningItem {
  final String id;
  final String word;
  final String imagePath;
  final String? audioPath;
  final int difficulty;
  final String category;
  final String? letter;
  final String? number;
  final String? description;

  LearningItem({
    required this.id,
    required this.word,
    required this.imagePath,
    this.audioPath,
    required this.difficulty,
    required this.category,
    this.letter,
    this.number,
    this.description,
  });

  factory LearningItem.fromJson(Map<String, dynamic> json) {
    return LearningItem(
      id: json['id'] ?? '',
      word: json['word'] ?? '',
      imagePath: json['image_path'] ?? '',
      audioPath: json['audio_path'],
      difficulty: json['difficulty'] ?? 1,
      category: json['category'] ?? 'unknown',
      letter: json['letter'],
      number: json['number'],
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'word': word,
      'image_path': imagePath,
      'audio_path': audioPath,
      'difficulty': difficulty,
      'category': category,
      'letter': letter,
      'number': number,
      'description': description,
    };
  }
}