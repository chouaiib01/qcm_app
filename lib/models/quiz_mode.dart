import 'package:flutter/material.dart';

/// The type of quiz the user wants to take.
enum QuizMode {
  bac('BAC Preparation', '🎓', 'Exam-style questions for BAC prep', Icons.school_rounded),
  random('Random Mix', '🎲', 'Shuffled questions from all topics', Icons.shuffle_rounded),
  trim1('Trimestre 1', '①', 'First trimester questions', Icons.looks_one_rounded),
  trim2('Trimestre 2', '②', 'Second trimester questions', Icons.looks_two_rounded),
  trim3('Trimestre 3', '③', 'Third trimester questions', Icons.looks_3_rounded),
  perChapter('Per Chapter', '📖', 'Questions grouped by chapter', Icons.menu_book_rounded);

  final String label;
  final String emoji;
  final String description;
  final IconData icon;

  const QuizMode(this.label, this.emoji, this.description, this.icon);
}
