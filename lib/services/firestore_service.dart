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
  /// Only synthetic subjects (homme/femme) use root collections; every
  /// other chapter lives inside the SVT subject's questions subcollection.
  static const Map<String, String> _specialRoots = {
    'homme': 'homme',
    'femme': 'femme',
  };

  /// Resolve a card key (e.g. `homme`) to its actual Firestore root
  /// collection name. Returns the input as-is if no mapping is found.
  String resolveSpecialCollection(String key) =>
      _specialRoots[key] ?? key;

  /// Canonical pedagogical order for SVT chapters (first → last).
  /// Must match the `chapter` field values stored on question documents
  /// in `subjects/{svt_id}/questions/`.
  static const List<String> _chapterOrder = [
    'homme',
    'femme',
    'procreation',
    'genetique_brassage',
    'genetique_formelle',
    'genetique_humaine',
    'evolution',
    'tissu_nerveux',
    'neuro',
    'muscle',
    'soi_et_non_soi',
    'déroulement',
    'dysfonctionnement',
  ];

  /// Public view of [_chapterOrder] for consumers that need to render
  /// the chapters in the canonical sequence.
  static List<String> get chapterOrder => _chapterOrder;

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
    debugPrint('[DEBUG getSubjects] subjects collection → ${snapshot.docs.length} docs');
    for (final d in snapshot.docs) {
      debugPrint('[DEBUG getSubjects]   doc id="${d.id}" data=${d.data()}');
    }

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
  /// Returns the canonical question count for a subject by summing every
/// question source: the loose `subjects/{id}/questions/` collection plus
/// every chapter subcollection listed in [_chapterOrder]. Synthetic
/// subjects (`homme` / `femme`) read from their root collection.
  Future<int> getQuestionCount(String subjectId) async {
    final rootCol = _specialRoots[subjectId];
    if (rootCol != null) {
      try {
        final agg = await _db.collection(rootCol).count().get();
        return agg.count ?? 0;
      } catch (_) {
        return 0;
      }
    }

    // Sum loose questions + every chapter subcollection in parallel.
    final futures = <Future<int>>[
      _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .count()
          .get()
          .then((s) => s.count ?? 0)
          .catchError((_) => 0),
    ];
    for (final chapterName in _chapterOrder) {
      futures.add(
        _db
            .collection('subjects')
            .doc(subjectId)
            .collection(chapterName)
            .count()
            .get()
            .then((s) => s.count ?? 0)
            .catchError((_) => 0),
      );
    }
    final counts = await Future.wait(futures);
    var total = 0;
    for (final c in counts) {
      total += c;
    }
    return total;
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
      debugPrint('getQuestions: subjectId=$subjectId');

      // Synthetic subjects (homme / femme) read from their root collection.
      final rootCol = _specialRoots[subjectId];
      if (rootCol != null) {
        final snapshot = await _db.collection(rootCol).get();
        return _parseQuestionDocs(snapshot.docs);
      }

      // Real subjects: read the loose `questions/` collection plus every
      // chapter subcollection. Loose questions are included so subjects
      // whose questions haven't been migrated into chapter subcollections
      // still work (e.g. SVT today has 371 loose docs, 0 chapter docs).
      final questions = <Question>[];

      // 1) Loose questions
      try {
        final looseSnap = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection('questions')
            .get();
        questions.addAll(_parseQuestionDocs(looseSnap.docs));
      } catch (e) {
        debugPrint('getQuestions: loose read failed: $e');
      }

      // 2) Every chapter subcollection
      for (final chapterName in _chapterOrder) {
        try {
          final snapshot = await _db
              .collection('subjects')
              .doc(subjectId)
              .collection(chapterName)
              .get();
          questions.addAll(_parseQuestionDocs(snapshot.docs));
        } catch (e) {
          debugPrint('getQuestions: failed reading chapter $chapterName: $e');
        }
      }

      debugPrint('getQuestions: parsed ${questions.length} valid questions for $subjectId');
      return questions;
    } catch (e) {
      debugPrint('Error loading questions for $subjectId: $e');
      return [];
    }
  }

  /// Load questions for a single chapter only.
  ///
  /// Tries `subjects/{subjectId}/{chapter}/questions/` first. If that
  /// subcollection is empty (or doesn't exist), falls back to the loose
  /// `subjects/{subjectId}/questions/` collection so the chapter card
  /// still has something to load until the data is migrated.
  Future<List<Question>> getQuestionsForChapter(String subjectId, String chapter) async {
    try {
      // 1) Try the chapter subcollection first
      final chapterSnap = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection(chapter)
          .get();
      debugPrint('[DEBUG getQuestionsForChapter] $subjectId/$chapter → ${chapterSnap.docs.length} docs');
      if (chapterSnap.docs.isNotEmpty) {
        return _parseQuestionDocs(chapterSnap.docs);
      }

      // 2) Fallback: loose questions for this subject
      final looseSnap = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get();
      debugPrint('[DEBUG getQuestionsForChapter] loose fallback → ${looseSnap.docs.length} docs');
      return _parseQuestionDocs(looseSnap.docs);
    } catch (e) {
      debugPrint('Error loading questions for chapter $chapter: $e');
      return [];
    }
  }

  /// Fetch the full question docs for a list of IDs from the correct
  /// subcollection. Used after the saved order is reset and we need to
  /// rebuild a batch immediately.
  ///
  /// Resolution order for non-synthetic subjects:
  ///   1. `subjects/{id}/{specialSubcollection}/questions/{id}`
  ///   2. `subjects/{id}/questions/{id}` (loose pool — fallback when the
  ///      per-chapter subcollection hasn't been populated yet)
  ///
  /// Always reads from Firestore server (Source.server) so the result
  /// isn't poisoned by stale offline cache.
  Future<List<Question>> _fetchQuestionsByIds({
    required String subjectId,
    required String specialSubcollection,
    required List<String> ids,
  }) async {
    if (ids.isEmpty) return <Question>[];
    try {
      final isSynthetic = isRootCollection(subjectId);
      const serverOpts = GetOptions(source: Source.server);

      // Synthetic subjects: read from their root collection.
      if (isSynthetic) {
        final snap = await _db
            .collection(subjectId)
            .where(FieldPath.documentId, whereIn: ids)
            .get(serverOpts);
        final docMap = <String, Map<String, dynamic>>{};
        for (final doc in snap.docs) {
          docMap[doc.id] = doc.data();
        }
        return [
          for (final id in ids)
            if (docMap[id] != null) Question.fromFirestore(docMap[id]!, id),
        ];
      }

      // Real subjects — try the chapter subcollection first.
      QuerySnapshot<Map<String, dynamic>>? snap;
      if (specialSubcollection.isNotEmpty) {
        snap = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(specialSubcollection)
            .where(FieldPath.documentId, whereIn: ids)
            .get(serverOpts);
        debugPrint('[FETCH_BY_IDS] subjects/$subjectId/$specialSubcollection → ${snap.docs.length} / ${ids.length} matched');
      }

      // Fallback to the loose pool if the chapter subcollection is empty.
      if (snap == null || snap.docs.isEmpty) {
        snap = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection('questions')
            .where(FieldPath.documentId, whereIn: ids)
            .get(serverOpts);
        debugPrint('[FETCH_BY_IDS] loose pool fallback → ${snap.docs.length} / ${ids.length} matched');
      }

      final docMap = <String, Map<String, dynamic>>{};
      for (final doc in snap.docs) {
        docMap[doc.id] = doc.data();
      }
      return [
        for (final id in ids)
          if (docMap[id] != null) Question.fromFirestore(docMap[id]!, id),
      ];
    } catch (e) {
      debugPrint('Error fetching questions by ids: $e');
      return <Question>[];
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
              .toSet() ??
          <String>{};

      // Read the user's persisted chapter progress so each chapter card
      // can render "answered / total" exactly as the user left it.
      final chapterProgressData =
          data?['chapterProgress'] as Map<String, dynamic>? ?? {};

      // Synthetic subjects (homme / femme) — questions live in a root
      // collection, so we treat them as one anonymous chapter.
      if (isRootCollection(subjectId)) {
        try {
          final all = await getQuestions(subjectId);
          final done = all.where((q) => completedIds.contains(q.id)).length;
          progressMap[subjectId] = [done, all.length];
        } catch (_) {}
        progressMap['__random_all__'] =
            progressMap[subjectId] ?? [0, 0];
        return progressMap;
      }

      // Build a map keyed by the raw chapter name (e.g. "homme") from
      // the saved entries for this subject.
      final chaptersWithSaved = <String>{};
      for (final entry in chapterProgressData.entries) {
        final value = entry.value;
        if (value is! Map) continue;
        if (value['subjectId'] != subjectId) continue;
        final chapter = value['chapter'] as String?;
        if (chapter == null || chapter.isEmpty) continue;

        // answeredQuestionIds is the canonical source for the answered
        // count — arrayUnion prevents duplicates so its length is the
        // unique number of questions the user has answered in this chapter.
        final rawIds = (value['answeredQuestionIds'] as List<dynamic>?) ?? [];
        final uniqueAnswered = rawIds.map((e) => e.toString()).toSet().length;
        final total = (value['totalQuestions'] as int?) ?? 0;

        progressMap[chapter] = [uniqueAnswered, total];
        chaptersWithSaved.add(chapter);
      }

      // For chapters that don't have any saved progress yet, count the
      // current chapter subcollection so the UI shows the real total.
      // If the chapter subcollection is empty, fall back to the loose
      // `questions/` pool so chapters with no migrated data still report
      // a meaningful total.
      for (final chapterName in _chapterOrder) {
        if (chaptersWithSaved.contains(chapterName)) continue;
        try {
          final snap = await _db
              .collection('subjects')
              .doc(subjectId)
              .collection(chapterName)
              .count()
              .get();
          var total = snap.count ?? 0;
          if (total == 0) {
            // Fallback to loose questions so the chapter card shows a
            // usable "X / Y" instead of "0 / 0".
            final looseSnap = await _db
                .collection('subjects')
                .doc(subjectId)
                .collection('questions')
                .count()
                .get();
            total = looseSnap.count ?? 0;
          }
          progressMap[chapterName] = [0, total];
        } catch (_) {
          progressMap[chapterName] = [0, 0];
        }
      }

      // Aggregate for Random All: sum every chapter's [answered, total].
      int totalAll = 0;
      int completedAll = 0;
      for (final entry in progressMap.entries) {
        completedAll += entry.value[0];
        totalAll += entry.value[1];
      }

      progressMap['__random_all__'] = [completedAll, totalAll];
    } catch (e) {
      debugPrint('Error loading chapter progress: $e');
    }
    return progressMap;
  }

  Future<List<String>> getChapters(String subjectId) async {
    if (isRootCollection(subjectId)) {
      return [];
    }

    // In the SVT subject each chapter is its own subcollection:
    //   subjects/{subjectId}/{chapterName}/questions/{questionId}
    //
    // We probe each expected chapter in [_chapterOrder]; only subcollections
    // that actually contain at least one document are returned. The result is
    // sorted by [_chapterOrder] (canonical first → last sequence).
    final chapters = <String>[];
    for (final chapterName in _chapterOrder) {
      try {
        final snapshot = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(chapterName)
            .limit(1)
            .get();
        if (snapshot.docs.isNotEmpty) {
          chapters.add(chapterName);
        }
      } catch (e) {
        debugPrint('[DEBUG getChapters] probe failed for $chapterName: $e');
      }
    }

    debugPrint('[DEBUG getChapters] subjectId="$subjectId" → ${chapters.length} non-empty chapters: $chapters');
    return chapters;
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
  /// Record that the user just answered [questionId] in [chapter]. Uses
  /// `FieldValue.arrayUnion` so the question ID is only stored once even
  /// if the user revisits it. Also keeps the chapter's `totalQuestions`
  /// snapshot up-to-date so the chapter card can render
  /// "answered / total" without an extra Firestore read.
  Future<void> updateChapterProgress({
    required String userId,
    required String subjectId,
    required String chapter,
    required String questionId,
    required int totalQuestionsInChapter,
  }) async {
    if (chapter.isEmpty) return;
    final chapterKey = '$subjectId|$chapter';
    try {
      await _db.collection('students').doc(userId).set({
        'chapterProgress': {
          chapterKey: {
            'subjectId': subjectId,
            'chapter': chapter,
            'answeredQuestionIds': FieldValue.arrayUnion([questionId]),
            'totalQuestions': totalQuestionsInChapter,
            'lastUpdated': FieldValue.serverTimestamp(),
          },
        },
      }, SetOptions(merge: true));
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
    // Synthetic subjects (homme / femme) read from their root collection.
    final isSynthetic = isRootCollection(subjectId);
    if (isSynthetic) {
      final snapshot = await _db.collection(subjectId).get();
      return snapshot.docs;
    }

    // Real subjects: each chapter is its own subcollection.
    //
    // When [specialSubcollection] is given (chapter key from the UI), read
    // just that chapter. If the chapter subcollection is empty (the data
    // hasn't been migrated yet), fall back to the loose
    // `subjects/{id}/questions/` pool so the quiz can still start.
    if (specialSubcollection.isNotEmpty) {
      final snapshot = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection(specialSubcollection)
          .get();
      debugPrint('[GET_DOCS] subjects/$subjectId/$specialSubcollection → ${snapshot.docs.length} docs');
      if (snapshot.docs.isNotEmpty) return snapshot.docs;

      debugPrint('[GET_DOCS] chapter "$specialSubcollection" empty → falling back to loose pool');
      final loose = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get();
      debugPrint('[GET_DOCS] loose pool → ${loose.docs.length} docs');
      return loose.docs;
    }

    // No chapter specified (Random All): union every chapter subcollection
    // plus the loose pool.
    final all = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final chapterName in _chapterOrder) {
      try {
        final snapshot = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(chapterName)
            .get();
        all.addAll(snapshot.docs);
      } catch (e) {
        debugPrint('[GET_DOCS] chapter $chapterName failed: $e');
      }
    }
    try {
      final loose = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get();
      all.addAll(loose.docs);
    } catch (e) {
      debugPrint('[GET_DOCS] loose pool failed: $e');
    }
    debugPrint('[GET_DOCS] subjects/$subjectId (all chapters + loose) → ${all.length} docs');
    return all;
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

      // Check if order already exists — but invalidate if totalQuestions is 0
      // (stale from before the subcollection was populated).
      final existing = await getSavedQuestionOrder(
        userId: userId,
        subjectId: subjectId,
        chapter: chapter,
        specialSubcollection: specialSubcollection,
      );
      if (existing != null && existing.isNotEmpty) {
        final existingTotal = await getSavedOrderTotal(
          userId: userId,
          subjectId: subjectId,
          chapter: chapter,
          specialSubcollection: specialSubcollection,
        );
        if (existingTotal > 0) {
          debugPrint('[BATCH] initQuestionOrder: reusing existing order key=$key total=$existingTotal');
          return existing;
        }
        // Stale order with 0 questions — delete it and re-initialize
        debugPrint('[BATCH] initQuestionOrder: discarding stale empty order key=$key');
        await resetQuestionOrder(
          userId: userId,
          subjectId: subjectId,
          chapter: chapter,
          specialSubcollection: specialSubcollection,
        );
      }

      final docs = await _getQuestionDocs(subjectId, specialSubcollection: specialSubcollection);
      var ids = docs.map((d) => d.id).toList();

      // _getQuestionDocs already scopes to the correct chapter subcollection
      // when specialSubcollection is provided, so no per-doc chapter filtering
      // is needed here anymore.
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
  ///
  /// Force-fetches from Firestore server (bypassing the offline cache)
  /// for every critical read. The cache previously caused stale "whereIn
  /// returned 0" results when the saved order was deleted on the server
  /// but the client kept reading the cached version.
  Future<({List<Question> questions, int total, int completed, int remaining})> getQuestionBatch({
    required String userId,
    required String subjectId,
    String chapter = '',
    bool isSpecialCard = false,
    String specialSubcollection = '',
  }) async {
    final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);

    // ── 1. Read saved order from the server (bypass cache) ───────
    List<String> savedIds = [];
    int position = 0;
    int total = 0;

    try {
      final studentSnap = await _db
          .collection('students')
          .doc(userId)
          .get(const GetOptions(source: Source.server));
      final orders = studentSnap.data()?['questionOrders'] as Map<String, dynamic>?;
      final orderData = orders?[key] as Map<String, dynamic>?;
      if (orderData != null) {
        savedIds = (orderData['ids'] as List<dynamic>?)?.cast<String>() ?? [];
        position = orderData['position'] as int? ?? 0;
        total = orderData['totalQuestions'] as int? ?? savedIds.length;
      }
    } catch (e) {
      debugPrint('[BATCH] saved order read failed: $e');
    }

    // ── 2. Validate the saved order against the live source ──────
    //
    // If savedIds has more than a handful of IDs and the live source
    // doesn't exist / returns 0 docs, the order is corrupt — wipe it
    // and rebuild from the live source. We rebuild (not just reset)
    // because cache race conditions can otherwise make initQuestionOrder
    // see the stale order immediately after the delete.
    final needsRebuild = savedIds.isEmpty;
    if (!needsRebuild && savedIds.length >= 5) {
      // Probe 3 IDs across both the chapter subcollection AND the
      // loose pool to detect a stale order.
      final sample = savedIds.take(3).toList();
      final probed = await _fetchQuestionsByIds(
        subjectId: subjectId,
        specialSubcollection: specialSubcollection,
        ids: sample,
      );
      if (probed.isEmpty) {
        debugPrint('[BATCH] getQuestionBatch: saved order is stale (probed 3 IDs → 0 found) — wiping + rebuilding');
        await _deleteSavedOrder(userId, key);
        savedIds = [];
      }
    }

    // ── 3. Build a fresh order from the live source if needed ────
    if (savedIds.isEmpty) {
      savedIds = await _initFreshOrder(
        userId: userId,
        subjectId: subjectId,
        chapter: chapter,
        specialSubcollection: specialSubcollection,
      );
      position = 0;
      total = savedIds.length;
    }

    if (savedIds.isEmpty) {
      debugPrint('[BATCH] getQuestionBatch: no questions in source');
      return (questions: <Question>[], total: 0, completed: 0, remaining: 0);
    }

    // ── 4. Wrap around if the user finished all batches ─────────
    if (position >= savedIds.length) {
      position = 0;
    }

    // ── 5. Pick the next 10 IDs and fetch them ──────────────────
    final endIndex = (position + batchSize).clamp(0, savedIds.length);
    final batchIds = savedIds.sublist(position, endIndex);

    final questions = await _fetchQuestionsByIds(
      subjectId: subjectId,
      specialSubcollection: specialSubcollection,
      ids: batchIds,
    );

    return (
      questions: questions,
      total: total,
      completed: position,
      remaining: (total - position - questions.length).clamp(0, total),
    );
  }

  /// Delete the saved question order for [key] on the server.
  /// Uses set(merge: true) so other subjects' progress is untouched.
  Future<void> _deleteSavedOrder(String userId, String key) async {
    try {
      final studentSnap = await _db
          .collection('students')
          .doc(userId)
          .get(const GetOptions(source: Source.server));
      final data = studentSnap.data() ?? {};
      final orders = Map<String, dynamic>.from(
          data['questionOrders'] as Map<String, dynamic>? ?? {});
      orders.remove(key);
      await _db.collection('students').doc(userId).set({
        'questionOrders': orders,
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[BATCH] _deleteSavedOrder failed: $e');
    }
  }

  /// Build a fresh shuffled order from the live source and persist it.
  /// Always reads from Firestore server (no cache).
  Future<List<String>> _initFreshOrder({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    final key = _orderKey(subjectId, chapter: chapter, specialSubcollection: specialSubcollection);
    try {
      // Fetch from server so we don't get stale cached docs.
      final allDocs = await _getQuestionDocsServer(
        subjectId: subjectId,
        specialSubcollection: specialSubcollection,
      );
      final ids = allDocs.map((d) => d.id).toList()..shuffle();
      debugPrint('[BATCH] _initFreshOrder: $subjectId/$specialSubcollection → ${ids.length} questions');

      // Persist the order on the server (not cache).
      final studentSnap = await _db
          .collection('students')
          .doc(userId)
          .get(const GetOptions(source: Source.server));
      final data = studentSnap.data() ?? {};
      final orders = Map<String, dynamic>.from(
          data['questionOrders'] as Map<String, dynamic>? ?? {});
      orders[key] = {
        'ids': ids,
        'position': 0,
        'totalQuestions': ids.length,
      };
      await _db.collection('students').doc(userId).set({
        'questionOrders': orders,
      }, SetOptions(merge: true));
      return ids;
    } catch (e) {
      debugPrint('[BATCH] _initFreshOrder failed: $e');
      return [];
    }
  }

  /// Server-side fetch of question docs (no cache) — used by the
  /// batch loader so the question IDs we save in `questionOrders` are
  /// the ones currently in Firestore, not the ones from a stale cache.
  Future<List<QueryDocumentSnapshot<Map<String, dynamic>>>> _getQuestionDocsServer({
    required String subjectId,
    required String specialSubcollection,
  }) async {
    if (isRootCollection(subjectId)) {
      final snap = await _db
          .collection(subjectId)
          .get(const GetOptions(source: Source.server));
      return snap.docs;
    }

    if (specialSubcollection.isNotEmpty) {
      var snap = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection(specialSubcollection)
          .get(const GetOptions(source: Source.server));
      debugPrint('[GET_DOCS_SERVER] $subjectId/$specialSubcollection → ${snap.docs.length} docs');
      if (snap.docs.isNotEmpty) return snap.docs;

      // Fallback to loose pool.
      snap = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get(const GetOptions(source: Source.server));
      debugPrint('[GET_DOCS_SERVER] loose pool → ${snap.docs.length} docs');
      return snap.docs;
    }

    // No chapter specified: union all chapters + loose pool.
    final all = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    for (final chapterName in _chapterOrder) {
      try {
        final snap = await _db
            .collection('subjects')
            .doc(subjectId)
            .collection(chapterName)
            .get(const GetOptions(source: Source.server));
        all.addAll(snap.docs);
      } catch (e) {
        debugPrint('[GET_DOCS_SERVER] chapter $chapterName failed: $e');
      }
    }
    try {
      final loose = await _db
          .collection('subjects')
          .doc(subjectId)
          .collection('questions')
          .get(const GetOptions(source: Source.server));
      all.addAll(loose.docs);
    } catch (e) {
      debugPrint('[GET_DOCS_SERVER] loose pool failed: $e');
    }
    return all;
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

  /// Convenience: clear the saved order for a chapter and immediately
  /// build a fresh shuffled order from the current source. Used when
  /// the saved order is detected to be stale (e.g. the chapter
  /// subcollection has grown since the order was last initialized).
  Future<List<String>> resetAndInitQuestionOrder({
    required String userId,
    required String subjectId,
    String chapter = '',
    String specialSubcollection = '',
  }) async {
    await resetQuestionOrder(
      userId: userId,
      subjectId: subjectId,
      chapter: chapter,
      specialSubcollection: specialSubcollection,
    );
    return initQuestionOrder(
      userId: userId,
      subjectId: subjectId,
      chapter: chapter,
      specialSubcollection: specialSubcollection,
    );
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