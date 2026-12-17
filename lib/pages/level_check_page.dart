import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// A check across the whole level: one word from every lesson, so it walks the
/// path from the alphabet to the exam writing block instead of one topic.
class LevelCheckPage extends StatelessWidget {
  const LevelCheckPage(this.store, this.level, {super.key});

  final Store store;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final lessons = level.lessons;
    final targets = <Target>[];
    for (var i = 0; i < lessons.length; i++) {
      final lesson = lessons[i];
      if (lesson.words.isEmpty) continue;
      targets.add(Target(lesson, lesson.words[i % lesson.words.length]));
    }
    final questions = buildQuestions(
      targets: targets,
      pool: level.allWords,
      max: 12,
    );
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — ارجع للمستوى',
        onDone: (right, missed) => Navigator.of(context).pop(),
      ),
    );
  }
}
