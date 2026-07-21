class SubjectProgress {
  final String subjectId;
  final int quizzesTaken;
  final int correctAnswers;
  final int bestScore;
  final int totalTimeUsed;
  final List<String> completedQuestionIds;

  SubjectProgress({
    required this.subjectId,
    this.quizzesTaken          = 0,
    this.correctAnswers        = 0,
    this.bestScore             = 0,
    this.totalTimeUsed         = 0,
    this.completedQuestionIds  = const [],
  });

  String get accuracy {
    final total = quizzesTaken * 5;
    if (total == 0) return '0%';
    return '${((correctAnswers / total) * 100).round()}%';
  }

  factory SubjectProgress.fromMap(String id, Map<String, dynamic> data) {
    return SubjectProgress(
      subjectId:            id,
      quizzesTaken:         data['quizzesTaken']         ?? 0,
      correctAnswers:       data['correctAnswers']       ?? 0,
      bestScore:            data['bestScore']            ?? 0,
      totalTimeUsed:        data['totalTimeUsed']        ?? 0,
      completedQuestionIds: (data['completedQuestionIds'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'quizzesTaken':         quizzesTaken,
      'correctAnswers':       correctAnswers,
      'bestScore':            bestScore,
      'totalTimeUsed':        totalTimeUsed,
      'completedQuestionIds': completedQuestionIds,
    };
  }
}

class Student {
  final String id;
  final String email;
  String firstName;
  String lastName;
  String city;
  String bacType;
  String birthday;
  int    age;
  int    totalPoints;
  int    quizzesTaken;
  int    correctAnswers;
  int    totalTimeUsed;
  Map<String, SubjectProgress> subjectProgress;
  Map<String, Map<String, dynamic>> chapterProgress;
  String photoBase64;

  Student({
    required this.id,
    required this.email,
    this.firstName      = '',
    this.lastName       = '',
    this.city           = '',
    this.bacType        = '',
    this.birthday       = '',
    this.age            = 0,
    this.totalPoints    = 0,
    this.quizzesTaken   = 0,
    this.correctAnswers = 0,
    this.totalTimeUsed  = 0,
    this.photoBase64    = '',
    Map<String, SubjectProgress>? subjectProgress,
    Map<String, Map<String, dynamic>>? chapterProgress,
  }) : subjectProgress = subjectProgress ?? {},
       chapterProgress = chapterProgress ?? {};

  // ─── Profile ──────────────────────────────────────
  bool get isProfileComplete =>
      firstName.isNotEmpty &&
      lastName.isNotEmpty &&
      city.isNotEmpty &&
      bacType.isNotEmpty &&
      birthday.isNotEmpty;

  String get fullName =>
      firstName.isNotEmpty ? '$firstName $lastName' : email.split('@')[0];

  String get initials {
    if (firstName.isNotEmpty) return firstName[0].toUpperCase();
    if (email.isEmpty) return '?';
    return email[0].toUpperCase();
  }

  // ─── Level ────────────────────────────────────────
  int get level {
    if (totalPoints >= 4000) return 5;
    if (totalPoints >= 1500) return 4;
    if (totalPoints >= 600)  return 3;
    if (totalPoints >= 200)  return 2;
    return 1;
  }

  String get levelName {
    switch (level) {
      case 5:  return 'Master';
      case 4:  return 'Expert';
      case 3:  return 'Scholar';
      case 2:  return 'Explorer';
      default: return 'Beginner';
    }
  }

  String get levelIcon {
    switch (level) {
      case 5:  return '🏆';
      case 4:  return '⭐';
      case 3:  return '📚';
      case 2:  return '🔍';
      default: return '🌱';
    }
  }

  // ─── Stats ────────────────────────────────────────
  String get accuracy {
    final total = quizzesTaken * 5;
    if (total == 0) return '0%';
    return '${((correctAnswers / total) * 100).round()}%';
  }

  String get averageTime {
    final total = quizzesTaken * 5;
    if (total == 0) return '0s';
    return '${(totalTimeUsed / total).round()}s';
  }

  // ─── Subject-level percentage from chapter progress ──
  int subjectProgressPercentage(String subjectId) {
    final chaptersForSubject = chapterProgress.entries
        .where((e) => e.key.startsWith('$subjectId|'))
        .toList();
    if (chaptersForSubject.isNotEmpty) {
      int totalAnswered = 0;
      int totalQuestions = 0;
      for (final entry in chaptersForSubject) {
        final answered = entry.value['answeredQuestions'] as int? ?? 0;
        final total = entry.value['totalQuestions'] as int? ?? 0;
        totalAnswered += answered;
        totalQuestions += total > 0 ? total : answered;
      }
      if (totalQuestions == 0) return 0;
      return ((totalAnswered / totalQuestions) * 100).round().clamp(0, 100);
    }
    // Fallback: use completedQuestionIds (individual question tracking)
    final sp = subjectProgress[subjectId];
    if (sp == null || sp.completedQuestionIds.isEmpty) return 0;
    // Without total, assume all completed = 100% for known questions
    return ((sp.completedQuestionIds.length / sp.quizzesTaken.clamp(1, 999)) * 10)
        .round().clamp(0, 100);
  }

  // ─── Firestore ────────────────────────────────────
  factory Student.fromFirestore(Map<String, dynamic> data, String id) {
    final progressData =
        data['subjectProgress'] as Map<String, dynamic>? ?? {};
    final progress = progressData.map(
      (key, value) => MapEntry(
        key,
        SubjectProgress.fromMap(key, value as Map<String, dynamic>),
      ),
    );

    final rawChapterProgress =
        data['chapterProgress'] as Map<String, dynamic>? ?? {};
    final chapterProgress = rawChapterProgress.map(
      (key, value) => MapEntry(
        key,
        Map<String, dynamic>.from(value as Map),
      ),
    );

    return Student(
      id:              id,
      email:           data['email']          ?? '',
      firstName:       data['firstName']      ?? '',
      lastName:        data['lastName']       ?? '',
      city:            data['city']           ?? '',
      bacType:         data['bacType']        ?? '',
      birthday:        data['birthday']       ?? '',
      age:             data['age']            ?? 0,
      totalPoints:     data['totalPoints']    ?? 0,
      quizzesTaken:    data['quizzesTaken']   ?? 0,
      correctAnswers:  data['correctAnswers'] ?? 0,
      totalTimeUsed:   data['totalTimeUsed']  ?? 0,
      photoBase64:     data['photoBase64']    ?? '',
      subjectProgress: progress,
      chapterProgress: chapterProgress,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email':          email,
      'firstName':      firstName,
      'lastName':       lastName,
      'city':           city,
      'bacType':        bacType,
      'birthday':       birthday,
      'age':            age,
      'totalPoints':    totalPoints,
      'quizzesTaken':   quizzesTaken,
      'correctAnswers': correctAnswers,
      'totalTimeUsed':  totalTimeUsed,
      'photoBase64':    photoBase64,
      'subjectProgress': subjectProgress.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
      'chapterProgress': chapterProgress,
    };
  }
}
