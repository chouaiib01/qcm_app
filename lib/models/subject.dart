import 'package:flutter/material.dart';

class Subject {
  final String id;
  final String name;
  final String emoji;
  final Color color;
  final String plan; // "free" or "advanced"

  Subject({
    required this.id,
    required this.name,
    required this.emoji,
    required this.color,
    required this.plan,
  });

  // Who can access this subject
  bool isAccessibleFor(String userPlan) {
    switch (userPlan) {
      case 'premium':
        return true; // all subjects
      case 'advanced':
        return plan == 'advanced'; // only advanced subjects
      case 'basic':
        return plan == 'free'; // only free subjects
      case 'free':
        return plan == 'free'; // only free subjects
      default:
        return plan == 'free';
    }
  }

  factory Subject.fromFirestore(Map<String, dynamic> data, String id) {
    return Subject(
      id:    id,
      name:  data['name']  ?? '',
      emoji: data['emoji'] ?? '📖',
      color: Color(int.parse(data['color'] ?? '0xFF4ECDC4')),
      plan:  data['plan']  ?? 'free',
    );
  }
}