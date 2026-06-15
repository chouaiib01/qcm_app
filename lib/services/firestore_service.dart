import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/subject.dart';
import '../models/question.dart';
import '../models/student.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Enable offline persistence for paid users
  void enableOfflineSupport() {
    _db.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  // ─── Subjects ─────────────────────────────────────

  Future<List<Subject>> getSubjects() async {
    final snapshot = await _db.collection('subjects').get();
    return snapshot.docs
        .map((doc) => Subject.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  // Get subjects filtered by student plan
  Future<List<Subject>> getSubjectsForPlan(String plan) async {
    final all = await getSubjects();
    return all
        .where((s) => s.isAccessibleFor(plan))
        .toList();
  }

  // ─── Questions ────────────────────────────────────

  Future<List<Question>> getQuestions(String subjectId) async {
    final snapshot = await _db
        .collection('subjects')
        .doc(subjectId)
        .collection('questions')
        .get();
    return snapshot.docs
        .map((doc) => Question.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  // ─── Students ─────────────────────────────────────

  Future<Student?> getStudent(String userId) async {
    final doc = await _db.collection('students').doc(userId).get();
    if (!doc.exists) return null;
    return Student.fromFirestore(doc.data()!, doc.id);
  }

  Future<void> createStudent(Student student) async {
    await _db
        .collection('students')
        .doc(student.id)
        .set(student.toMap());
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
  }

  // Update subscription plan
  Future<void> updatePlan({
    required String userId,
    required String plan,
  }) async {
    await _db.collection('students').doc(userId).update({
      'plan': plan,
    });
  }

  // Update hearts (free plan)
  Future<void> updateHearts({
    required String userId,
    required int hearts,
  }) async {
    await _db.collection('students').doc(userId).update({
      'hearts': hearts,
    });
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
  }) async {
    final doc         = await _db.collection('students').doc(userId).get();
    final data        = doc.data() ?? {};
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
    });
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
      print('Leaderboard error: $e');
      return [];
    }
  }
}