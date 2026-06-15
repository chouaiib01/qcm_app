class SubjectProgress {
  final String subjectId;
  final int quizzesTaken;
  final int correctAnswers;
  final int bestScore;
  final int totalTimeUsed;

  SubjectProgress({
    required this.subjectId,
    this.quizzesTaken   = 0,
    this.correctAnswers = 0,
    this.bestScore      = 0,
    this.totalTimeUsed  = 0,
  });

  String get accuracy {
    final total = quizzesTaken * 5;
    if (total == 0) return '0%';
    return '${((correctAnswers / total) * 100).round()}%';
  }

  factory SubjectProgress.fromMap(String id, Map<String, dynamic> data) {
    return SubjectProgress(
      subjectId:      id,
      quizzesTaken:   data['quizzesTaken']   ?? 0,
      correctAnswers: data['correctAnswers'] ?? 0,
      bestScore:      data['bestScore']      ?? 0,
      totalTimeUsed:  data['totalTimeUsed']  ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'quizzesTaken':   quizzesTaken,
      'correctAnswers': correctAnswers,
      'bestScore':      bestScore,
      'totalTimeUsed':  totalTimeUsed,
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
  String birthday;   // stored as "DD/MM/YYYY"
  int    age;
  int    totalPoints;
  int    quizzesTaken;
  int    correctAnswers;
  int    totalTimeUsed;
  int    hearts;     // for free plan only (max 5)
  String plan;       // "free", "basic", "advanced", "premium"
  Map<String, SubjectProgress> subjectProgress;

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
    this.hearts         = 5,
    this.plan           = 'free',
    Map<String, SubjectProgress>? subjectProgress,
  }) : subjectProgress = subjectProgress ?? {};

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

  // ─── Plan ─────────────────────────────────────────
  String get planName {
    switch (plan) {
      case 'premium':  return 'Premium';
      case 'advanced': return 'Advanced';
      case 'basic':    return 'Basic';
      default:         return 'Free';
    }
  }

  String get planIcon {
    switch (plan) {
      case 'premium':  return '👑';
      case 'advanced': return '🎓';
      case 'basic':    return '⭐';
      default:         return '🆓';
    }
  }

  bool get isPaid => plan != 'free';
  bool get isFree => plan == 'free';

  // ─── Hearts ───────────────────────────────────────
  bool get hasHearts  => hearts > 0;
  bool get heartsEmpty => hearts <= 0;

  // ─── Level ────────────────────────────────────────
  int get level {
    if (totalPoints >= 500) return 5;
    if (totalPoints >= 300) return 4;
    if (totalPoints >= 150) return 3;
    if (totalPoints >= 50)  return 2;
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
      hearts:          data['hearts']         ?? 5,
      plan:            data['plan']           ?? 'free',
      subjectProgress: progress,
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
      'hearts':         hearts,
      'plan':           plan,
      'subjectProgress': subjectProgress.map(
        (key, value) => MapEntry(key, value.toMap()),
      ),
    };
  }
}