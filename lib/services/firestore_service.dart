import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/subject.dart';
import '../models/question.dart';
import '../models/student.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  void enableOfflineSupport() {
    _db.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  // ─── Subjects ─────────────────────────────────────

  static const String _hommeSubjectId = 'homme';
  static const String _femmeSubjectId = 'femme';

  /// Maps special card keys to their actual Firestore root collection names.
  static const Map<String, String> _specialRoots = {
    'homme': 'homme',
    'femme': 'femme',
    'procreation': 'procreation',
    'brassage': 'genetique_brassage',
    'diploidie': 'genetique_formelle',
    'genetique_humaine': 'genetique_humaine',
    'evolution': 'evolution',
    'neuro_muscle': 'neuro_muscle',
    'pression': 'pression',
    'soi_et_non_soi': 'soi_et_non_soi',
    'deroulement_dysfonctionnement': 'deroulement_dysfonctionnement',
  };

  /// Resolve a card key (e.g. `brassage`) to its actual Firestore root
  /// collection name (e.g. `genetique_brassage`). Returns the input as-is
  /// if no mapping is found.
  String resolveSpecialCollection(String key) =>
      _specialRoots[key] ?? key;

  /// Display order for special chapters (first to last).
  /// Used by the UI to render cards in the correct pedagogical sequence.
  static const List<String> _specialOrder = [
    'homme',
    'femme',
    'procreation',
    'brassage',
    'diploidie',
    'genetique_humaine',
    'evolution',
    'neuro_muscle',
    'pression',
    'soi_et_non_soi',
    'deroulement_dysfonctionnement',
  ];

  bool isRootCollection(String subjectId) => _specialRoots.containsKey(subjectId);

  static final Subject hommeSubject = Subject(
    id: _hommeSubjectId,
    name: 'Homme',
    emoji: '🧑‍🔬',
    color: Color(0xFF009688),
  );

  static final Subject femmeSubject = Subject(
    id: _femmeSubjectId,
    name: 'Femme',
    emoji: '🧑‍🔬',
    color: Color(0xFFE91E63),
  );

  Future<List<Subject>> getSubjects() async {
    final snapshot = await _db.collection('subjects').get();
    final subjects = snapshot.docs
        .map((doc) => Subject.fromFirestore(doc.data(), doc.id))
        .toList();

    // Append Homme as a synthetic subject backed by the root 'homme' collection
    try {
      final hommeCount = await _db.collection('homme').count().get();
      if ((hommeCount.count ?? 0) > 0) {
        subjects.add(hommeSubject);
      }
    } catch (_) {
      // If the collection doesn't exist, skip it
    }

    // Append Femme as a synthetic subject backed by the root 'femme' collection
    try {
      final femmeCount = await _db.collection('femme').count().get();
      if ((femmeCount.count ?? 0) > 0) {
        subjects.add(femmeSubject);
      }
    } catch (_) {
      // If the collection doesn't exist, skip it
    }

    return subjects;
  }

  // Get the number of questions for a given subject
  Future<int> getQuestionCount(String subjectId) async {
    if (_specialRoots.containsKey(subjectId)) {
      try {
        final agg = await _db.collection(_specialRoots[subjectId]!).count().get();
        return agg.count ?? 0;
      } catch (_) {
        return 0;
      }
    }
    try {
      final agg = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .count()
          .get();
      return agg.count ?? 0;
    } catch (e) {
      debugPrint('Error getting question count for $subjectId: $e');
      return 0;
    }
  }

  // Fill in the questionCount for every subject in a list
  Future<List<Subject>> loadQuestionCounts(List<Subject> subjects) async {
    final results = await Future.wait(
      subjects.map((s) async {
        s.questionCount = await getQuestionCount(s.id);
        return s;
      }),
    );
    return results;
  }

  String? getTodaysFreeSubjectId(List<Subject> allSubjects) {
    if (allSubjects.isEmpty) return null;
    final idx = Subject.getTodaysFreeIndex(allSubjects.length);
    return allSubjects[idx].id;
  }

  // ─── Questions ────────────────────────────────────

  Future<List<Question>> getHommeQuestions(String subjectId) async {
    try {
      var snapshot = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('homme')
          .get();
      if (snapshot.docs.isEmpty) {
        snapshot = await _db.collection('homme').get();
      }
      debugPrint('getHommeQuestions: got ${snapshot.docs.length} docs for $subjectId');
      return _parseQuestionDocs(snapshot.docs);
    } catch (e) {
      debugPrint('Error loading homme questions for $subjectId: $e');
      rethrow;
    }
  }

  Future<List<Question>> getFemmeQuestions(String subjectId) async {
    try {
      var snapshot = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('femme')
          .get();
      if (snapshot.docs.isEmpty) {
        snapshot = await _db.collection('femme').get();
      }
      debugPrint('getFemmeQuestions: got ${snapshot.docs.length} docs for $subjectId');
      return _parseQuestionDocs(snapshot.docs);
    } catch (e) {
      debugPrint('Error loading femme questions for $subjectId: $e');
      rethrow;
    }
  }

  Future<List<Question>> getProcreationQuestions(String subjectId) async {
    try {
      var snapshot = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('procreation')
          .get();
      if (snapshot.docs.isEmpty) {
        snapshot = await _db.collection('procreation').get();
      }
      debugPrint('getProcreationQuestions: got ${snapshot.docs.length} docs for $subjectId');
      return _parseQuestionDocs(snapshot.docs);
    } catch (e) {
      debugPrint('Error loading procreation questions for $subjectId: $e');
      rethrow;
    }
  }

  List<Question> _parseQuestionDocs(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) {
    final questions = <Question>[];
    for (final doc in docs) {
      try {
        questions.add(Question.fromFirestore(doc.data(), doc.id));
      } catch (e) {
        debugPrint('Skipping malformed question ${doc.id}: $e');
      }
    }
    return questions;
  }

  Future<List<Question>> getQuestions(String subjectId) async {
    try {
      debugPrint('getQuestions: subjectId=$subjectId, isHomme=${subjectId == _hommeSubjectId}, isFemme=${subjectId == _femmeSubjectId}');
      final rootCol = _specialRoots[subjectId];
      final snapshot = rootCol != null
          ? await _db.collection(rootCol).get()
          : await _db
                  .collection('subjects')
                  .doc(subjectId)
                  .collection('questions')
                  .get();
      debugPrint('getQuestions: got ${snapshot.docs.length} docs for $subjectId');
      final questions = <Question>[];
      for (final doc in snapshot.docs) {
        try {
          questions.add(Question.fromFirestore(doc.data(), doc.id));
        } catch (e) {
          debugPrint('Skipping malformed question ${doc.id}: $e');
          debugPrint('  data: ${doc.data()}');
        }
      }
      debugPrint('getQuestions: parsed ${questions.length} valid questions for $subjectId');
      return questions;
    } catch (e) {
      debugPrint('Error loading questions for $subjectId: $e');
      rethrow;
    }
  }

  /// Generic loader for any special root collection (or subject subcollection).
  /// Falls back to the root collection if the subcollection is empty.
  Future<List<Question>> _getCollectionQuestions({
    required String subjectId,
    required String collectionKey,
    String? subcollectionName,
  }) async {
    try {
      // Try the subject's subcollection first (if name provided)
      if (subcollectionName != null) {
        final subSnap = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(subcollectionName)
            .get();
        if (subSnap.docs.isNotEmpty) {
          return _parseQuestionDocs(subSnap.docs);
        }
      }
      // Fallback to root collection
      final rootSnap = await _db.collection(collectionKey).get();
      return _parseQuestionDocs(rootSnap.docs);
    } catch (e) {
      debugPrint('Error loading $collectionKey for $subjectId: $e');
      return [];
    }
  }

  Future<Map<String, List<int>>> getChapterProgress(String subjectId, String userId) async {
    final progressMap = <String, List<int>>{};
    try {
      final studentDoc = await _db.collection('students').doc(userId).get();
      final data = studentDoc.data();
      final subjectProgress = data?['subjectProgress'] as Map<String, dynamic>?;
      final sp = subjectProgress?[subjectId] as Map<String, dynamic>?;
      final completedIds = (sp?['completedQuestionIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];

      // Load regular subject questions + every special collection in parallel.
      final allQuestions = <Question>[];
      final perCollection = <String, List<Question>>{};

      final futures = <String, Future<List<Question>>>{
        '__questions__': getQuestions(subjectId).catchError((_) => <Question>[]),
        for (final key in _specialOrder)
          '__${key}__': _getCollectionQuestions(
            subjectId: subjectId,
            collectionKey: _specialRoots[key] ?? key,
            subcollectionName: key,
          ).catchError((_) => <Question>[]),
      };

      final results = await Future.wait(futures.values);
      final keys = futures.keys.toList();
      for (var i = 0; i < keys.length; i++) {
        perCollection[keys[i]] = results[i];
        allQuestions.addAll(results[i]);
      }

      final chapterTotals = <String, int>{};
      for (final q in allQuestions) {
        final ch = q.chapter?.trim();
        if (ch != null && ch.isNotEmpty) {
          chapterTotals[ch] = (chapterTotals[ch] ?? 0) + 1;
        }
      }

      final chapterCompleted = <String, int>{};
      for (final q in allQuestions) {
        if (completedIds.contains(q.id)) {
          final ch = q.chapter?.trim();
          if (ch != null && ch.isNotEmpty) {
            chapterCompleted[ch] = (chapterCompleted[ch] ?? 0) + 1;
          }
        }
      }

      for (final entry in chapterTotals.entries) {
        progressMap[entry.key] = [
          chapterCompleted[entry.key] ?? 0,
          entry.value,
        ];
      }

      // Random All: total of all questions across every collection.
      final completedAll = allQuestions
          .where((q) => completedIds.contains(q.id))
          .length;
      progressMap['__random_all__'] = [completedAll, allQuestions.length];

      // Per-special-card progress.
      for (final key in _specialOrder) {
        final qs = perCollection['__${key}__'] ?? <Question>[];
        final done = qs.where((q) => completedIds.contains(q.id)).length;
        progressMap['__${key}__'] = [done, qs.length];
      }
    } catch (e) {
      debugPrint('Error loading chapter progress: $e');
    }
    return progressMap;
  }

  Future<List<String>> getChapters(String subjectId) async {
    if (isRootCollection(subjectId)) {
      return [];
    }
    try {
      final snapshot = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get();
      final chapters = <String>{};
      for (final doc in snapshot.docs) {
        final chapter = doc.data()['chapter'] as String?;
        if (chapter != null && chapter.trim().isNotEmpty) {
          chapters.add(chapter.trim());
        }
      }
      // Sort chapters numerically (Chapter 1, 2, 3... not 1, 10, 2)
      final sorted = chapters.toList()
        ..sort((a, b) {
          final numA = _extractChapterNumber(a);
          final numB = _extractChapterNumber(b);
          if (numA != null && numB != null) return numA.compareTo(numB);
          return a.compareTo(b);
        });
      return sorted;
    } catch (e) {
      debugPrint('Error loading chapters for $subjectId: $e');
      return [];
    }
  }

  /// Extract chapter number for proper sorting (e.g., "Chapter 1" -> 1, "Chapitre 2" -> 2)
  static int? _extractChapterNumber(String chapter) {
    final regex = RegExp(r'(\d+)');
    final match = regex.firstMatch(chapter);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  /// Translate French chapter names to English for display
  static String translateChapterName(String chapter) {
    final lower = chapter.toLowerCase().trim();
    final translations = {
      'chapitre': 'Chapter',
      'chapitre 1': 'Chapter 1',
      'chapitre 2': 'Chapter 2',
      'chapitre 3': 'Chapter 3',
      'chapitre 4': 'Chapter 4',
      'chapitre 5': 'Chapter 5',
      'chapitre 6': 'Chapter 6',
      'chapitre 7': 'Chapter 7',
      'chapitre 8': 'Chapter 8',
      'chapitre 9': 'Chapter 9',
      'chapitre 10': 'Chapter 10',
      'chapitre 11': 'Chapter 11',
      'chapitre 12': 'Chapter 12',
      'chapitre 13': 'Chapter 13',
      'chapitre 14': 'Chapter 14',
      'chapitre 15': 'Chapter 15',
      'premiere': 'First',
      'deuxieme': 'Second',
      'troisieme': 'Third',
      'quatrieme': 'Fourth',
      'cinquieme': 'Fifth',
      'sixieme': 'Sixth',
      'septieme': 'Seventh',
      'huitieme': 'Eighth',
      'neuvieme': 'Ninth',
      'dixieme': 'Tenth',
      'premier': 'First',
    };
    // Try exact match first
    if (translations.containsKey(lower)) return translations[lower]!;
    // Try partial match for "Chapitre X" patterns
    for (final entry in translations.entries) {
      if (lower.contains(entry.key)) {
        return chapter.replaceAll(RegExp(entry.key, caseSensitive: false), entry.value);
      }
    }
    return chapter;
  }

  // ─── Students ─────────────────────────────────────

  Future<Student?> getStudent(String userId) async {
    try {
      final doc = await _db.collection('students').doc(userId).get();
      if (!doc.exists) return null;
      final data = doc.data();
      if (data == null) return null;
      return Student.fromFirestore(data, doc.id);
    } catch (e) {
      debugPrint('Error getting student $userId: $e');
      return null;
    }
  }

  Future<void> createStudent(Student student) async {
    await _db
        .collection('students')
        .doc(student.id)
        .set(student.toMap());
    // Mirror basic profile into the public `users` collection
    // so friends can search for this user.
    await _db.collection('users').doc(student.id).set({
      'uid':        student.id,
      'username':   student.fullName,
      'photoUrl':   '',
      'level':      student.level,
      'xp':         student.totalPoints,
      'totalScore': student.totalPoints,
      'rank':       0,
    }, SetOptions(merge: true));
  }

  // Update profile info
  Future<void> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String city,
    required String bacType,
    required String birthday,
    required int    age,
  }) async {
    await _db.collection('students').doc(userId).update({
      'firstName': firstName,
      'lastName':  lastName,
      'city':      city,
      'bacType':   bacType,
      'birthday':  birthday,
      'age':       age,
    });
    // Sync the username in the users collection for friend search
    try {
      await _db.collection('users').doc(userId).set({
        'username': '$firstName $lastName'.trim(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  // Update profile photo (base64)
  Future<void> updatePhoto({
    required String userId,
    required String photoBase64,
  }) async {
    await _db.collection('students').doc(userId).update({
      'photoBase64': photoBase64,
    });
    if (photoBase64.isNotEmpty) {
      await _db.collection('users').doc(userId).set({
        'photoUrl': photoBase64,
      }, SetOptions(merge: true));
    }
  }

  // Update all stats after completing a quiz
  Future<void> updateStudentStats({
    required String userId,
    required String subjectId,
    required int    pointsEarned,
    required int    correctAnswers,
    required int    timeUsed,
    required int    score,
    required int    totalQuestions,
    required List<String> completedQuestionIds,
  }) async {
    final doc         = await _db.collection('students').doc(userId).get();
    final rawData = doc.data();
    final data = rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    final progressData =
        data['subjectProgress'] as Map<String, dynamic>? ?? {};
    final subjectData =
        progressData[subjectId] as Map<String, dynamic>? ?? {};
    final currentBest = subjectData['bestScore'] ?? 0;
    final newBest     = score > currentBest ? score : currentBest;

    await _db.collection('students').doc(userId).update({
      'totalPoints':    FieldValue.increment(pointsEarned),
      'quizzesTaken':   FieldValue.increment(1),
      'correctAnswers': FieldValue.increment(correctAnswers),
      'totalTimeUsed':  FieldValue.increment(timeUsed),
      'subjectProgress.$subjectId.quizzesTaken':
          FieldValue.increment(1),
      'subjectProgress.$subjectId.correctAnswers':
          FieldValue.increment(correctAnswers),
      'subjectProgress.$subjectId.bestScore': newBest,
      'subjectProgress.$subjectId.totalTimeUsed':
          FieldValue.increment(timeUsed),
      'subjectProgress.$subjectId.completedQuestionIds':
          FieldValue.arrayUnion(completedQuestionIds),
    });

    // Mirror updates into the public `users` collection so friends
    // see fresh level / xp in real time.
    try {
      final newTotal =
          (data['totalPoints'] ?? 0) + pointsEarned;
      final username = data['firstName'] != null &&
              (data['firstName'] as String).isNotEmpty
          ? '${data['firstName']} ${data['lastName'] ?? ''}'.trim()
          : (data['email'] as String?)?.split('@').first ?? 'User';
      final newLevel = _levelFor(newTotal);
      await _db.collection('users').doc(userId).set({
        'uid':        userId,
        'username':   username,
        'xp':         newTotal,
        'level':      newLevel,
        'totalScore': newTotal,
      }, SetOptions(merge: true));
    } catch (_) {
      // Best-effort sync; ignore failures
    }
  }

  static int _levelFor(int totalPoints) {
    if (totalPoints >= 4000) return 5;
    if (totalPoints >= 1500) return 4;
    if (totalPoints >= 600)  return 3;
    if (totalPoints >= 200)  return 2;
    return 1;
  }

  // ─── Chapter Progress ──────────────────────────────

  /// Update per-chapter progress after an answered question.
  /// Uses dot-notation update to avoid overwriting sibling chapter entries.
  Future<void> updateChapterProgress({
    required String userId,
    required String subjectId,
    required String chapter,
    required bool wasCorrect,
  }) async {
    if (chapter.isEmpty) return;
    final chapterKey = '$subjectId|$chapter';
    try {
      await _db.collection('students').doc(userId).update({
        'chapterProgress.$chapterKey.subjectId': subjectId,
        'chapterProgress.$chapterKey.chapter': chapter,
        'chapterProgress.$chapterKey.answeredQuestions': FieldValue.increment(1),
        'chapterProgress.$chapterKey.correctAnswers': wasCorrect ? FieldValue.increment(1) : FieldValue.increment(0),
        'chapterProgress.$chapterKey.wrongAnswers': wasCorrect ? FieldValue.increment(0) : FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('Error updating chapter progress: $e');
    }
  }

  /// Read persisted per-chapter progress from Firestore.
  Future<Map<String, Map<String, dynamic>>> getSavedChapterProgress(String userId) async {
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data();
      if (data == null) return {};
      final raw = data['chapterProgress'] as Map<String, dynamic>?;
      if (raw == null) return {};
      return raw.map((key, value) =>
          MapEntry(key, Map<String, dynamic>.from(value as Map)));
    } catch (e) {
      debugPrint('Error reading chapter progress: $e');
      return {};
    }
  }

  /// Calculate subject overall percentage from its chapter progress.
  /// Returns a value 0–100 or null if no data.
  /// Falls back to answeredQuestions / max(totalQuestions, answeredQuestions*2) if no totalQuestions set.
  int? calculateSubjectPercentage(List<Map<String, dynamic>> chapterProgressList) {
    if (chapterProgressList.isEmpty) return null;
    int totalAnswered = 0;
    int totalQuestions = 0;
    for (final cp in chapterProgressList) {
      final answered = cp['answeredQuestions'] as int? ?? 0;
      final total = cp['totalQuestions'] as int? ?? 0;
      totalAnswered += answered;
      // If totalQuestions was never set, use answered as minimum
      totalQuestions += total > 0 ? total : (answered > 0 ? answered : 0);
    }
    if (totalQuestions == 0 && totalAnswered == 0) return 0;
    if (totalQuestions == 0) totalQuestions = totalAnswered;
    return ((totalAnswered / totalQuestions) * 100).round().clamp(0, 100);
  }

  /// Batch-update everything after a finished quiz: stats, chapter progress,
  /// users mirror, and clear active quiz — in a single write.
  Future<void> finalizeQuiz({
    required String userId,
    required String subjectId,
    required String chapter,
    required int pointsEarned,
    required int correctAnswers,
    required int timeUsed,
    required int score,
    required int totalQuestions,
    required List<String> completedQuestionIds,
    required int wrongAnswers,
  }) async {
    final doc = await _db.collection('students').doc(userId).get();
    final rawData = doc.data();
    final data = rawData is Map<String, dynamic> ? rawData : <String, dynamic>{};
    final progressData = data['subjectProgress'] as Map<String, dynamic>? ?? {};
    final subjectData = progressData[subjectId] as Map<String, dynamic>? ?? {};
    final currentBest = subjectData['bestScore'] ?? 0;
    final newBest = score > currentBest ? score : currentBest;

    final batch = _db.batch();

    final studentRef = _db.collection('students').doc(userId);
    batch.update(studentRef, {
      'totalPoints':    FieldValue.increment(pointsEarned),
      'quizzesTaken':   FieldValue.increment(1),
      'correctAnswers': FieldValue.increment(correctAnswers),
      'totalTimeUsed':  FieldValue.increment(timeUsed),
      'subjectProgress.$subjectId.quizzesTaken': FieldValue.increment(1),
      'subjectProgress.$subjectId.correctAnswers': FieldValue.increment(correctAnswers),
      'subjectProgress.$subjectId.bestScore': newBest,
      'subjectProgress.$subjectId.totalTimeUsed': FieldValue.increment(timeUsed),
      'subjectProgress.$subjectId.completedQuestionIds': FieldValue.arrayUnion(completedQuestionIds),
      'activeQuiz': FieldValue.delete(),
    });

    // Mirror to users collection
    final newTotal = (data['totalPoints'] ?? 0) + pointsEarned;
    final username = data['firstName'] != null && (data['firstName'] as String).isNotEmpty
        ? '${data['firstName']} ${data['lastName'] ?? ''}'.trim()
        : (data['email'] as String?)?.split('@').first ?? 'User';
    final newLevel = _levelFor(newTotal);
    batch.set(_db.collection('users').doc(userId), {
      'uid': userId,
      'username': username,
      'xp': newTotal,
      'level': newLevel,
      'totalScore': newTotal,
    }, SetOptions(merge: true));

    await batch.commit();
  }

  // ─── Batched Quiz System (10 questions per batch) ──

  static const int batchSize = 10;

  String _orderKey(String subjectId, {String chapter = '', String specialSubcollection = ''}) {
    if (chapter.isNotEmpty) return '$subjectId|$chapter';
    if (specialSubcollection.isNotEmpty) return '$subjectId|$specialSubcollection';
    return subjectId;
  }

  /// Get the total number of questions for a subject/chapter.
  Future<int> getTotalQuestionCount({
    required String subjectId,
    String chapter = '',
  }) async {
    try {
      if (chapter.isNotEmpty) {
        final questions = await _getQuestionDocs(subjectId);
        final filtered = questions.where((d) {
          final ch = d.data()['chapter'] as String?;
          return ch == chapter;
        }).toList();
        return filtered.length;
      }
      return await getQuestionCount(subjectId);
    } catch (e) {
      debugPrint('Error getting total question count: $e');
      return 0;
    }
  }

  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _getQuestionDocs(
    String subjectId, {String specialSubcollection = ''}) async {
    // Synthetic subjects (homme/femme/procreation) use root collections — ignore specialSubcollection
    final isSynthetic = isRootCollection(subjectId);
    if (!isSynthetic && specialSubcollection.isNotEmpty) {
      // Try per-subject subcollection first, then fall back to root collection
      try {
        final snapshot = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(specialSubcollection)
            .get();
        debugPrint('[GET_DOCS] subcollection subjects/$subjectId/$specialSubcollection: ${snapshot.docs.length} docs');
        if (snapshot.docs.isNotEmpty) return snapshot.docs;
      } catch (e) {
        debugPrint('[GET_DOCS] subcollection failed: $e');
      }
      try {
        final snapshot = await _db.collection(specialSubcollection).get();
        debugPrint('[GET_DOCS] root collection $specialSubcollection: ${snapshot.docs.length} docs');
        return snapshot.docs;
      } catch (e) {
        debugPrint('[GET_DOCS] root collection $specialSubcollection failed: $e');
        return [];
      }
    }
    final snapshot = isSynthetic
        ? await _db.collection(subjectId).get()
        : await _db.collection('subjects').doc(subjectId).collection('questions').get();
    return snapshot.docs;
  }

  /// Initialize a shuffled question order for a subject/chapter and save it.
  /// Returns the shuffled list of question IDs.
  /// Only initializes if no saved order exists — safe to call multiple times.
  Future<List<String>> initQuestionOrder({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    try {
      final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);

      // Check if order already exists — but invalidate if totalQuestions is 0 (stale from before fallback fix)
      final existing = await getSavedQuestionOrder(
        userId: userId, subjectId: subjectId, chapter: chapter,
      );
      if (existing != null && existing.isNotEmpty) {
        final existingTotal = await getSavedOrderTotal(
          userId: userId, subjectId: subjectId, chapter: chapter,
        );
        if (existingTotal > 0) {
          debugPrint('[BATCH] initQuestionOrder: reusing existing order key=$key total=$existingTotal');
          return existing;
        }
        // Stale order with 0 questions — delete it and re-initialize
        debugPrint('[BATCH] initQuestionOrder: discarding stale empty order key=$key');
        await resetQuestionOrder(
          userId: userId, subjectId: subjectId, chapter: chapter,
        );
      }

      final docs = await _getQuestionDocs(subjectId, specialSubcollection: specialSubcollection);
      var ids = docs.map((d) => d.id).toList();

      // Filter by chapter only for real chapters — skip special cards
      final skipFilter = chapter == 'random_all' || _specialRoots.containsKey(chapter);
      if (chapter.isNotEmpty && !skipFilter) {
        final normalizedChapter = chapter.trim().toLowerCase();
        final chapterDocs = docs.where((d) {
          final ch = d.data()['chapter'] as String?;
          return ch != null && ch.trim().toLowerCase() == normalizedChapter;
        });
        ids = chapterDocs.map((d) => d.id).toList();
      }

      ids.shuffle();

      debugPrint('[BATCH] initQuestionOrder: key=$key total=${ids.length}');
      
      // Read existing questionOrders to avoid overwriting other subjects
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data() ?? {};
      final existingOrders = Map<String, dynamic>.from(
          data['questionOrders'] as Map<String, dynamic>? ?? {});
      existingOrders[key] = {
        'ids': ids,
        'position': 0,
        'totalQuestions': ids.length,
      };
      await _db.collection('students').doc(userId).set({
        'questionOrders': existingOrders,
      }, SetOptions(merge: true));

      return ids;
    } catch (e) {
      debugPrint('Error initializing question order: $e');
      return [];
    }
  }

  /// Get the current batch position from Firestore.
  Future<int> getBatchPosition({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data();
      if (data == null) return 0;
      final orders = data['questionOrders'] as Map<String, dynamic>?;
      final orderData = orders?[_orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection)] as Map<String, dynamic>?;
      final pos = orderData?['position'] as int? ?? 0;
      debugPrint('[BATCH] getBatchPosition: key=${_orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection)} position=$pos');
      return pos;
    } catch (e) {
      return 0;
    }
  }

  Future<int> getSavedOrderTotal({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data();
      if (data == null) return 0;
      final orders = data['questionOrders'] as Map<String, dynamic>?;
      final orderData = orders?[_orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection)] as Map<String, dynamic>?;
      return orderData?['totalQuestions'] as int? ?? 0;
    } catch (e) {
      return 0;
    }
  }

  Future<List<String>?> getSavedQuestionOrder({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data();
      if (data == null) return null;
      final orders = data['questionOrders'] as Map<String, dynamic>?;
      final orderData = orders?[_orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection)] as Map<String, dynamic>?;
      final ids = orderData?['ids'] as List<dynamic>?;
      return ids?.cast<String>();
    } catch (e) {
      return null;
    }
  }

  /// Load a batch of 10 questions from the saved order at the current position.
  /// Returns (questions, totalInSubject, completedCount, remainingCount).
  Future<({List<Question> questions, int total, int completed, int remaining})> getQuestionBatch({
    required String userId,
    required String subjectId,
    String chapter = '',
    bool isSpecialCard = false,
    String specialSubcollection = '',
  }) async {
    final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);

    // Get saved order and position
    List<String> savedIds;
    int position;
    int total;

    final doc = await _db.collection('students').doc(userId).get();
    final data = doc.data();
    final orders = data?['questionOrders'] as Map<String, dynamic>?;
    final orderData = orders?[key] as Map<String, dynamic>?;

    if (orderData != null) {
      // Use existing saved order
      savedIds = (orderData['ids'] as List<dynamic>?)?.cast<String>() ?? [];
      position = orderData['position'] as int? ?? 0;
      total = orderData['totalQuestions'] as int? ?? savedIds.length;
    } else {
      // Initialize new order
      savedIds = await initQuestionOrder(
        userId: userId,
        subjectId: subjectId,
        chapter: chapter,
        specialSubcollection: specialSubcollection,
      );
      position = 0;
      total = savedIds.length;
    }

    if (savedIds.isEmpty) {
      return (questions: <Question>[], total: 0, completed: 0, remaining: 0);
    }

    // If we've reached the end, reset (or wrap around)
    final endIndex = (position + batchSize).clamp(0, savedIds.length);
    final batchIds = savedIds.sublist(position, endIndex);

    // Fetch only these 10 questions
    final List<Question> questions = [];
    if (batchIds.isNotEmpty) {
      // Determine the correct collection to query
      final QuerySnapshot<Map<String, dynamic>> snapshot;
      final isSynthetic = isRootCollection(subjectId);
      if (isSynthetic) {
        snapshot = await _db.collection(subjectId).where(FieldPath.documentId, whereIn: batchIds).get();
      } else if (specialSubcollection.isNotEmpty) {
        // Try subcollection first, fall back to root collection
        var subSnapshot = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(specialSubcollection)
            .where(FieldPath.documentId, whereIn: batchIds)
            .get();
        if (subSnapshot.docs.isEmpty) {
          subSnapshot = await _db
              .collection(specialSubcollection)
              .where(FieldPath.documentId, whereIn: batchIds)
              .get();
        }
        snapshot = subSnapshot;
      } else {
        snapshot = await _db.collection('subjects').doc(subjectId).collection('questions')
            .where(FieldPath.documentId, whereIn: batchIds).get();
      }

      // Reorder documents to match batchIds order
      final docMap = <String, Map<String, dynamic>>{};
      for (final doc in snapshot.docs) {
        docMap[doc.id] = doc.data();
      }
      for (final id in batchIds) {
        final docData = docMap[id];
        if (docData != null) {
          questions.add(Question.fromFirestore(docData, id));
        }
      }
    }

    return (
      questions: questions,
      total: total,
      completed: position,
      remaining: (total - position - questions.length).clamp(0, total),
    );
  }

  /// Save batch completion: updates question order position.
  Future<int> advanceBatchPosition({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
    required int batchSizeCompleted,
  }) async {
    final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);
    debugPrint('[BATCH] advanceBatchPosition: userId=$userId subjectId=$subjectId chapter=$chapter subcol=$specialSubcollection key=$key add=$batchSizeCompleted');
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data() ?? {};
      final orders = Map<String, dynamic>.from(
          data['questionOrders'] as Map<String, dynamic>? ?? {});
      final orderEntry = Map<String, dynamic>.from(orders[key] as Map<String, dynamic>? ?? {});
      final oldPosition = orderEntry['position'] as int? ?? 0;
      final newPosition = oldPosition + batchSizeCompleted;
      orderEntry['position'] = newPosition;
      orders[key] = orderEntry;
      await _db.collection('students').doc(userId).set({
        'questionOrders': orders,
      }, SetOptions(merge: true));
      debugPrint('[BATCH] advanceBatchPosition: oldPos=$oldPosition newPos=$newPosition SUCCESS');
      return newPosition;
    } catch (e) {
      debugPrint('[BATCH] advanceBatchPosition FAILED: $e');
      return 0;
    }
  }

  /// Reset question order — clears saved shuffled order so user starts fresh.
  Future<void> resetQuestionOrder({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data() ?? {};
      final orders = Map<String, dynamic>.from(
          data['questionOrders'] as Map<String, dynamic>? ?? {});
      orders.remove(key);
      await _db.collection('students').doc(userId).set({
        'questionOrders': orders,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error resetting question order: $e');
    }
  }

  // ─── Quiz Progress (with local fallback) ──────────

  static const _quizPrefix = 'qcm_quiz_';

  /// Save quiz progress to Firestore + local shared_preferences as offline fallback.
  Future<void> saveQuizProgress({
    required String userId,
    required String subjectId,
    required String chapter,
    required List<String> questionIds,
    required int currentIndex,
    required List<double> results,
    required List<int> points,
    required List<int> times,
    required int totalTimeUsed,
  }) async {
    final quizMap = {
      'subjectId': subjectId,
      'chapter': chapter,
      'questionIds': questionIds,
      'currentIndex': currentIndex,
      'results': results,
      'points': points,
      'times': times,
      'totalTimeUsed': totalTimeUsed,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
    // Local fallback first (always works, even offline)
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_quizPrefix$userId', _encodeQuiz(quizMap));
    } catch (_) {}

    // Firestore save
    try {
      await _db.collection('students').doc(userId).set({
        'activeQuiz': quizMap,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error saving quiz to Firestore (saved locally): $e');
    }
  }

  /// Save only checkpoint (current index + results) — lightweight.
  Future<void> saveQuizCheckpoint({
    required String userId,
    required String subjectId,
    required String chapter,
    required List<String> questionIds,
    required int currentIndex,
    required List<double> results,
    required List<int> points,
    required List<int> times,
    required int totalTimeUsed,
  }) async {
    await saveQuizProgress(
      userId: userId,
      subjectId: subjectId,
      chapter: chapter,
      questionIds: questionIds,
      currentIndex: currentIndex,
      results: results,
      points: points,
      times: times,
      totalTimeUsed: totalTimeUsed,
    );
  }

  /// Get active quiz — tries Firestore first, falls back to local shared_preferences.
  /// Returns null if no saved quiz exists.
  Future<Map<String, dynamic>?> getActiveQuiz(String userId) async {
    // Try Firestore first
    try {
      final doc = await _db.collection('students').doc(userId).get();
      final data = doc.data();
      if (data != null) {
        final quiz = data['activeQuiz'] as Map<String, dynamic>?;
        if (quiz != null && quiz.isNotEmpty) return quiz;
      }
    } catch (e) {
      debugPrint('Error getting active quiz from Firestore: $e');
    }

    // Fallback to local
    return _getLocalQuiz(userId);
  }

  /// Check if a local quiz backup exists (fast, no network).
  Future<Map<String, dynamic>?> getLocalQuiz(String userId) async {
    return _getLocalQuiz(userId);
  }

  Future<Map<String, dynamic>?> _getLocalQuiz(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_quizPrefix$userId');
      if (raw == null || raw.isEmpty) return null;
      return _decodeQuiz(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearActiveQuiz(String userId) async {
    try {
      await _db.collection('students').doc(userId).update({
        'activeQuiz': FieldValue.delete(),
      });
    } catch (e) {
      debugPrint('Error clearing Firestore active quiz: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_quizPrefix$userId');
    } catch (_) {}
  }

  /// Clear only local quiz backup (keep Firestore).
  Future<void> clearLocalQuiz(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$_quizPrefix$userId');
    } catch (_) {}
  }

  // Simple JSON encoding for quiz data (avoids dart:convert dependency overhead)
  static String _encodeQuiz(Map<String, dynamic> quiz) {
    final sb = StringBuffer();
    sb.write(quiz['subjectId']); sb.write('|');
    sb.write(quiz['chapter']); sb.write('|');
    sb.write((quiz['questionIds'] as List).join(',')); sb.write('|');
    sb.write(quiz['currentIndex']); sb.write('|');
    sb.write((quiz['results'] as List).map((e) => e.toString()).join(',')); sb.write('|');
    sb.write((quiz['points'] as List).map((e) => e.toString()).join(',')); sb.write('|');
    sb.write((quiz['times'] as List).map((e) => e.toString()).join(',')); sb.write('|');
    sb.write(quiz['totalTimeUsed']); sb.write('|');
    sb.write(quiz['timestamp'] ?? DateTime.now().millisecondsSinceEpoch);
    return sb.toString();
  }

  static Map<String, dynamic>? _decodeQuiz(String raw) {
    try {
      final parts = raw.split('|');
      if (parts.length < 9) return null;
      return {
        'subjectId': parts[0],
        'chapter': parts[1],
        'questionIds': parts[2].isEmpty ? <String>[] : parts[2].split(','),
        'currentIndex': int.tryParse(parts[3]) ?? 0,
        'results': parts[4].isEmpty ? <double>[] : parts[4].split(',').map((e) => double.tryParse(e) ?? 0.0).toList(),
        'points': parts[5].isEmpty ? <int>[] : parts[5].split(',').map((e) => int.tryParse(e) ?? 0).toList(),
        'times': parts[6].isEmpty ? <int>[] : parts[6].split(',').map((e) => int.tryParse(e) ?? 0).toList(),
        'totalTimeUsed': int.tryParse(parts[7]) ?? 0,
        'timestamp': int.tryParse(parts[8]) ?? 0,
      };
    } catch (_) {
      return null;
    }
  }

  Future<void> markQuizStatsApplied({
    required String userId,
    required int appliedCount,
  }) async {
    try {
      await _db.collection('students').doc(userId).update({
        'activeQuiz.statsAppliedCount': appliedCount,
      });
    } catch (e) {
      debugPrint('Error marking stats applied: $e');
    }
  }

  // ─── Leaderboard ──────────────────────────────────

  Future<List<Student>> getLeaderboard() async {
    try {
      final snapshot = await _db.collection('students').get();
      final students = snapshot.docs
          .map((doc) => Student.fromFirestore(doc.data(), doc.id))
          .toList();
      students.sort(
          (a, b) => b.totalPoints.compareTo(a.totalPoints));
      return students.take(10).toList();
    } catch (e) {
      debugPrint('Leaderboard error: $e');
      return [];
    }
  }
}