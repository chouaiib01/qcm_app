class Question {
  final String id;
  final String text;
  final List<String> options;
  final List<int> correctIndexes;
  final String explanation;
  final String? chapter;

  Question({
    required this.id,
    required this.text,
    required this.options,
    required this.correctIndexes,
    required this.explanation,
    this.chapter,
  });

  bool get hasMultipleAnswers => correctIndexes.length > 1;

  bool isCorrect(int index) => correctIndexes.contains(index);

  // Convert data coming from Firestore into a Question object
  factory Question.fromFirestore(Map<String, dynamic> data, String id) {
    final rawOptions = data['options'];
    final options = <String>[];
    if (rawOptions is List) {
      for (final opt in rawOptions) {
        options.add(opt?.toString() ?? '');
      }
    }

    final correctIndexes = _parseCorrectIndexes(data['correctIndex']);

    return Question(
      id: id,
      text: (data['text'] ?? data['question'])?.toString() ?? '',
      options: options,
      correctIndexes: correctIndexes,
      explanation: data['explanation']?.toString() ?? '',
      chapter: data['chapter']?.toString().trim(),
    );
  }

  static List<int> _parseCorrectIndexes(dynamic raw) {
    if (raw == null) return [0];

    // Array form (multi-answer)
    if (raw is List) {
      final list = <int>[];
      for (final v in raw) {
        if (v is int) {
          list.add(v);
        } else if (v is String) {
          final parsed = int.tryParse(v);
          if (parsed != null) list.add(parsed);
        } else if (v is double) {
          list.add(v.toInt());
        }
      }
      return list.isEmpty ? [0] : list;
    }

    // Single value (legacy / single-answer)
    if (raw is int) return [raw];
    if (raw is double) return [raw.toInt()];
    if (raw is String) {
      // Could be "1,2" or "[1,2]" or just "1"
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return [0];
      if (trimmed.contains(',') ||
          (trimmed.startsWith('[') && trimmed.endsWith(']'))) {
        final cleaned =
            trimmed.replaceAll('[', '').replaceAll(']', '');
        final parts = cleaned.split(',');
        final list = <int>[];
        for (final p in parts) {
          final parsed = int.tryParse(p.trim());
          if (parsed != null) list.add(parsed);
        }
        return list.isEmpty ? [0] : list;
      }
      return [int.tryParse(trimmed) ?? 0];
    }

    return [0];
  }
}
