import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// The recall check that closes a lesson: five questions on its own words.
class RecallPage extends StatelessWidget {
  const RecallPage(this.store, this.lesson, {super.key});

  final Store store;
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final questions = buildQuestions(
      targets: [for (final word in lesson.words) Target(lesson, word)],
      pool: [
        ...lesson.words,
        for (final other in store.lessons) ...other.words,
      ],
    );
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — ارجع للدروس',
        onDone: (right, missed) async {
          await store.completeLesson(
            lesson,
            missed: {for (final question in missed) question.word.de},
          );
          if (context.mounted) Navigator.of(context).pop(true);
        },
      ),
    );
  }
}
