import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// A check across the whole level: one random word from every lesson, shuffled,
/// twelve of them asked. The result is not just a score: the words he missed go
/// back into the review schedule and the screen names the lessons to revisit.
class LevelCheckPage extends StatelessWidget {
  const LevelCheckPage(this.store, this.level, {this.random, super.key});

  final Store store;
  final Level level;

  /// Only tests pass this, to make the questions reproducible.
  final Random? random;

  static const maxQuestions = 12;

  /// One random word from every lesson in the level, shuffled, twelve asked.
  static List<Question> buildCheck(Level level, {Random? random}) {
    final rng = random ?? Random();
    final targets = <Target>[
      for (final lesson in level.lessons)
        if (lesson.words.isNotEmpty)
          Target(lesson, lesson.words[rng.nextInt(lesson.words.length)]),
    ];
    return buildQuestions(
      targets: targets,
      pool: level.allWords,
      max: maxQuestions,
      random: rng,
    );
  }

  @override
  Widget build(BuildContext context) {
    final questions = buildCheck(level, random: random ?? Random());
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — ارجع للمستوى',
        summaryExtra: (right, missed) => _WeakLessons(missed),
        onDone: (right, missed) async {
          for (final question in right) {
            await store.review(question.word, correct: true);
          }
          for (final question in missed) {
            await store.review(question.word, correct: false);
          }
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}

/// Which lessons the missed questions came from, worst first.
class _WeakLessons extends StatelessWidget {
  const _WeakLessons(this.missed);

  final List<Question> missed;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    if (missed.isEmpty) return const SizedBox.shrink();
    final counts = <String, ({String title, int number, int count})>{};
    for (final question in missed) {
      final lesson = question.target.lesson;
      final id = lesson?.id ?? '?';
      final existing = counts[id];
      counts[id] = (
        title: lesson?.title ?? '',
        number: lesson?.number ?? 0,
        count: (existing?.count ?? 0) + 1,
      );
    }
    final rows = counts.entries.toList()
      ..sort((a, b) => b.value.count.compareTo(a.value.count));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHead(
          'نقاط الضعف',
          caption: rows.length == 1
              ? 'درس واحد محتاج مراجعة'
              : '${counted(rows.length, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')} محتاجين مراجعة',
        ),
        const SizedBox(height: 10),
        for (final row in rows) ...[
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Pill('${row.value.count}', dense: true),
                const SizedBox(width: 10),
                Expanded(
                  child: MixedText(
                    'الدرس ${row.value.number} — ${row.value.title}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: m.inkColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 6),
        Text(
          'الكلمات اللي غلطت فيها رجعت لأول الجدول، وهنقابلك تاني قريب.',
          style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
        ),
      ],
    );
  }
}
