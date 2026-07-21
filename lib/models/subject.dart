import 'package:flutter/material.dart';

class Subject {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  int questionCount;

  Subject({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    this.questionCount = 0,
  });

  static int getTodaysFreeIndex(int totalSubjects, {DateTime? today}) {
    if (totalSubjects <= 0) return 0;
    final now = today ?? DateTime.now();
    final daysSinceEpoch = now.difference(DateTime(2024, 1, 1)).inDays;
    return daysSinceEpoch.abs() % totalSubjects;
  }

  bool isTodaysFreeSubject(List<Subject> allSubjects, {DateTime? today}) {
    if (allSubjects.isEmpty) return false;
    final myIndex = allSubjects.indexWhere((s) => s.id == id);
    if (myIndex < 0) return false;
    return myIndex ==
        Subject.getTodaysFreeIndex(allSubjects.length, today: today);
  }

  int daysUntilFree(List<Subject> allSubjects, {DateTime? today}) {
    if (isTodaysFreeSubject(allSubjects, today: today)) return 0;
    final myIndex = allSubjects.indexWhere((s) => s.id == id);
    if (myIndex < 0) return 0;
    final start = today ?? DateTime.now();
    for (int i = 0; i < allSubjects.length; i++) {
      final candidate = Subject.getTodaysFreeIndex(
        allSubjects.length,
        today: start.add(Duration(days: i)),
      );
      if (candidate == myIndex) return i;
    }
    return 0;
  }

  factory Subject.fromFirestore(Map data, String id) {
    return Subject(
      id: id,
      name: data['name'] ?? '',
      emoji: data['emoji'] ?? '📖',
      color: _parseColor(data['color']),
    );
  }

  static Color _parseColor(dynamic value) {
    const fallback = Color(0xFF4ECDC4);
    if (value == null) return fallback;
    if (value is int) return Color(value);
    if (value is String) {
      var v = value.trim();
      if (v.isEmpty) return fallback;
      if (v.startsWith('#')) v = v.substring(1);
      if (v.startsWith('0x') || v.startsWith('0X')) {
        v = v.substring(2);
      }
      if (v.length == 6) v = 'FF$v';
      try {
        return Color(int.parse(v, radix: 16));
      } catch (_) {
        return fallback;
      }
    }
    return fallback;
  }
}
