import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';
import 'level_check_page.dart';

/// A short placement test: if he already has a base, this finds where to start
/// instead of sending him back to lesson one. It never marks lessons done, it
/// only records the suggested starting lesson.
class PlacementPage extends StatelessWidget {
  const PlacementPage(this.store, this.level, {super.key});

  final Store store;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final questions = LevelCheckPage.buildCheck(level, random: Random());

    /// How far into the level a score of [right] out of the questions points.
    Lesson suggestion(int right) {
      final lessons = level.lessons;
      if (lessons.isEmpty) return level.lessons.first;
      final fraction = questions.isEmpty ? 0.0 : right / questions.length;
      if (fraction < 0.4) return lessons.first;
      final index = (fraction * lessons.length).round().clamp(1, lessons.length);
      return lessons[index - 1];
    }

    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'ابدأ من هنا',
        summaryExtra: (right, missed) {
          final lesson = suggestion(right.length);
          return Panel(
            color: context.c.accentSoft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MixedText(
                  'نقطة البداية المقترحة: الدرس ${lesson.number} — ${lesson.title}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: context.c.accentInk,
                  ),
                ),
                const SizedBox(height: 4),
                MixedText(
                  'مش بنعلّم حاجة عنك. لو حسيت إنك أضعف من كده، ابدأ من درس قبله من قائمة الدروس.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: context.c.muted,
                  ),
                ),
              ],
            ),
          );
        },
        onDone: (right, missed) async {
          await store.setStartLesson(level.code, suggestion(right.length));
          if (context.mounted) Navigator.of(context).pop(true);
        },
      ),
    );
  }
}
