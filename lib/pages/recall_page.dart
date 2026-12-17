import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// The recall check that closes a lesson: up to eight questions drawn at random
/// from the lesson's words. On the first pass it asks the words he has not seen
/// yet, so a lesson with more words than the check can hold leaves the rest new
/// for another round instead of marking them learned.
class RecallPage extends StatelessWidget {
  const RecallPage(this.store, this.lesson, {this.random, super.key});

  final Store store;
  final Lesson lesson;

  /// Only tests pass this, to make the questions reproducible.
  final Random? random;

  static const maxQuestions = 8;

  /// The check itself: the lesson's new words first, so a word the check never
  /// asked stays new instead of being marked learned.
  static List<Question> buildCheck(
    Store store,
    Lesson lesson, {
    Random? random,
  }) {
    final unseen = store.newWordsOf(lesson);
    final targets = [
      for (final word in (unseen.isNotEmpty ? unseen : lesson.words))
        Target(lesson, word),
    ];
    return buildQuestions(
      targets: targets,
      pool: [
        ...lesson.words,
        for (final other in store.reviewLessons) ...other.words,
      ],
      max: maxQuestions,
      random: random,
    );
  }

  @override
  Widget build(BuildContext context) {
    final questions = buildCheck(store, lesson, random: random ?? Random());
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — ارجع للدروس',
        onDone: (right, missed) async {
          await store.completeLesson(
            lesson,
            correct: [for (final question in right) question.word],
            missed: [for (final question in missed) question.word],
          );
          if (context.mounted) Navigator.of(context).pop(true);
        },
      ),
    );
  }
}
