import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/exam.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The mock exam's clock comes from stored timestamps, so leaving the app or
/// having it killed can neither steal time nor hand out more.
void main() {
  final level = loadLevel('a1');
  final start = DateTime(2026, 12, 17, 20);

  test('the section times are the official Goethe ones', () {
    List<int> minutes(String code) =>
        [for (final s in ExamPlan.forLevel(code).sections) s.minutes];
    expect(minutes('A1'), [25, 20, 20, 15]);
    expect(minutes('A2'), [30, 30, 30, 15]);
    expect(minutes('B1'), [65, 60, 40, 15]);
    expect(ExamPlan.forLevel('A1').sections.map((s) => s.id).toList(),
        ['lesen', 'schreiben', 'hoeren', 'sprechen']);
  });

  test('the countdown is worked out from the stored start, not a tick count',
      () {
    final plan = ExamPlan.forLevel('A1');
    final attempt = ExamAttempt.start(plan, start);
    expect(attempt.remaining(plan, start), const Duration(minutes: 25));
    expect(
      attempt.remaining(plan, start.add(const Duration(minutes: 5))),
      const Duration(minutes: 20),
    );
    // Away for longer than the section: never negative.
    expect(
      attempt.remaining(plan, start.add(const Duration(minutes: 90))),
      Duration.zero,
    );
  });

  test('a killed attempt resumes with the time it really has left', () async {
    final plan = ExamPlan.forLevel('A1');
    final store = Store(MemoryStorage(), clock: () => start, levels: [level]);
    await store.load();
    await store.startExam(plan);
    // He answers one question, then the phone kills the app for ten minutes.
    store.examAttempt!.answers['0:0'] = 1;
    await store.saveExam(store.examAttempt!);

    final reopened = Store(
      MemoryStorage(store.exportJson()),
      clock: () => start.add(const Duration(minutes: 10)),
      levels: [level],
    );
    await reopened.load();
    final resumed = reopened.examAttempt!;
    expect(resumed.levelCode, 'A1');
    expect(resumed.sectionIndex, 0);
    expect(resumed.answers['0:0'], 1);
    expect(
      resumed.remaining(plan, start.add(const Duration(minutes: 10))),
      const Duration(minutes: 15),
    );
  });

  test('the pass mark is 60 percent, the same rule the level exam uses', () {
    final attempt = ExamAttempt(
      levelCode: 'A1',
      sectionIndex: 4,
      sectionStartedAt: start,
      scores: {
        'lesen': [15, 20],
        'hoeren': [12, 20],
        'schreiben': [10, 20],
        'sprechen': [7, 10],
      },
    );
    // Speaking is left out of the total, so 7/10 never lands here.
    expect(attempt.right, 37);
    expect(attempt.asked, 60);
    expect(attempt.share, closeTo(0.617, 0.001));
    expect(attempt.passed, isTrue);

    final failed = ExamAttempt(
      levelCode: 'A1',
      sectionIndex: 4,
      sectionStartedAt: start,
      scores: {'lesen': [9, 20]},
    );
    expect(failed.passed, isFalse);
  });

  test('the diagnosis ranks lessons and patterns from the mistake log',
      () async {
    final store = Store(MemoryStorage(), clock: () => start, levels: [level]);
    await store.load();
    final first = level.lessons[0];
    final second = level.lessons[1];

    // Three misses in the first lesson, one in the second.
    await store.review(first.words[0], correct: false);
    await store.review(first.words[0], correct: false);
    await store.review(first.words[1], correct: false);
    await store.review(second.words[0], correct: false);

    final lessons = store.weakLessonsByMistakes();
    expect(lessons.first.lesson.id, first.id);
    expect(lessons.first.count, 3);
    expect(lessons[1].lesson.id, second.id);

    final patterns = store.weakPatterns();
    expect(patterns, isNotEmpty);
    expect(patterns.first.count, greaterThanOrEqualTo(patterns.last.count));
    // Every logged mistake that names a pattern is counted.
    final named = store.mistakes.where((m) => m.pattern != null).length;
    expect(patterns.fold<int>(0, (sum, p) => sum + p.count), named);
  });

  test('the speaking section never reaches the total', () {
    final plan = ExamPlan.forLevel('B1');
    expect(plan.sections.length, 4);
    expect(plan.sections.last.id, 'sprechen');
    expect(plan.sections.last.scored, isFalse);
    expect(plan.scoredSections.length, 3);
    expect(plan.speakingTasks, isNotEmpty);

    final attempt = ExamAttempt(
      levelCode: 'B1',
      sectionIndex: 4,
      sectionStartedAt: DateTime(2026, 12, 17, 20),
      scores: {
        'lesen': [40, 65],
        'schreiben': [36, 60],
        'hoeren': [30, 40],
        'sprechen': [0, 9],
      },
    );
    expect(attempt.right, 106);
    expect(attempt.asked, 165);
    expect(attempt.passed, isTrue);
  });
}
