import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/exam.dart';
import 'package:masar_german/passport.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The passport may only print what the app measured. These tests pin that:
/// an empty store yields no figure anywhere, a saved checkpoint yields exactly
/// its own numbers, review accuracy counts the unit's own words and nothing
/// else, and a skill the app cannot measure never gains a figure.
void main() {
  final a1 = levelA1;
  final a2 = loadLevel('a2');
  final b1 = loadLevel('b1');

  Store fresh() => Store(
    MemoryStorage(),
    clock: () => DateTime(2026, 12, 17, 20),
    levels: [a1, a2, b1],
  );

  group('empty store', () {
    test('19 units, and not one figure anywhere', () async {
      final store = fresh();
      await store.load();
      final passport = Passport.of(store);
      expect(passport.unitCount, 19);
      expect(passport.measuredUnits, 0);
      expect(passport.checkpoints, 0);
      expect(passport.measuredRows, 0);
      expect(passport.exams, isEmpty);
      for (final unit in passport.units) {
        expect(unit.checkpoint, isEmpty);
        expect(unit.review, isNull);
        expect(unit.anyMeasured, isFalse);
      }
    });
  });

  group('unit checkpoint', () {
    test('only the skills the checkpoint asked, at their own numbers', () async {
      final store = fresh();
      await store.load();
      final unit = a1.units.first;
      await store.saveCheckpoint(
        'A1',
        unit,
        CheckpointResult({
          'hoeren': [4, 5],
          'lesen': [3, 5],
          'schreiben': [2, 4],
          // The checkpoint asks him to rate his own speaking answer. A
          // self-rating is not a measurement, so it must not reach the page.
          'sprechen': [7, 9],
          // A skill that was never asked stores a zero total.
          'extra': [0, 0],
        }, DateTime(2026, 12, 12)),
      );

      final evidence = unitEvidence(store, a1, unit);
      expect(evidence.checkpoint.keys, containsAll(['hoeren', 'lesen', 'schreiben']));
      expect(evidence.checkpoint.containsKey('sprechen'), isFalse);
      expect(evidence.checkpoint['hoeren']!.right, 4);
      expect(evidence.checkpoint['hoeren']!.asked, 5);
      expect(evidence.checkpoint['hoeren']!.share, 80);
      expect(evidence.checkpoint['hoeren']!.at, DateTime(2026, 12, 12));
      expect(evidence.measuredSkills, 3);

      // The other units stay empty: a checkpoint is the unit's own result.
      final other = unitEvidence(store, a1, a1.units[1]);
      expect(other.anyMeasured, isFalse);
    });
  });

  group('review accuracy', () {
    test('counts the unit\'s own words only', () async {
      final store = fresh();
      await store.load();
      final first = a1.units.first;
      final second = a1.units[1];
      final wordInFirst = a1.lessonsOf(first).first.words.first;
      final wordInSecond = a1.lessonsOf(second).first.words.first;

      await store.review(wordInFirst, correct: true);
      await store.review(wordInFirst, correct: true);
      await store.review(wordInFirst, correct: false);
      await store.review(wordInSecond, correct: true);

      final evidence = unitEvidence(store, a1, first);
      expect(evidence.review, isNotNull);
      expect(evidence.review!.right, 2);
      expect(evidence.review!.asked, 3);
      expect(evidence.review!.share, 67);
      expect(evidence.review!.at, isNull);

      final other = unitEvidence(store, a1, second);
      expect(other.review!.right, 1);
      expect(other.review!.asked, 1);
    });

    test('a word he never answered is not a zero', () async {
      final store = fresh();
      await store.load();
      final evidence = unitEvidence(store, a1, a1.units.first);
      expect(evidence.review, isNull);
      expect(evidence.anyMeasured, isFalse);
    });
  });

  group('mock exam', () {
    test('a finished exam shows its scored sections, speaking left out', () async {
      final store = fresh();
      await store.load();
      await store.saveExam(
        ExamAttempt(
          levelCode: 'A1',
          sectionIndex: ExamPlan.forLevel('A1').sections.length,
          sectionStartedAt: DateTime(2026, 12, 16),
          scores: {
            'lesen': [13, 15],
            'hoeren': [11, 12],
            'schreiben': [9, 12],
            'sprechen': [7, 9],
          },
        ),
      );

      final exam = examEvidence(store, a1);
      expect(exam, isNotNull);
      expect(exam!.sections.keys, containsAll(['lesen', 'hoeren', 'schreiben']));
      expect(exam.sections.containsKey('sprechen'), isFalse);
      expect(exam.sections['lesen']!.right, 13);
      expect(exam.sections['lesen']!.asked, 15);
      expect(exam.at, DateTime(2026, 12, 16));

      // An exam belongs to its own level, not to the other two.
      expect(examEvidence(store, a2), isNull);
    });

    test('an exam still in progress is not evidence', () async {
      final store = fresh();
      await store.load();
      await store.startExam(ExamPlan.forLevel('A1'));
      expect(examEvidence(store, a1), isNull);
    });
  });

  group('dates', () {
    test('written the way the page prints them', () {
      expect(passportDate(DateTime(2026, 12, 12)), '12 ديسمبر 2026');
      expect(passportDate(DateTime(2027, 1, 3)), '3 يناير 2027');
    });
  });

  group('the lesson count on the card', () {
    test('is the number of lessons the unit page marks done', () async {
      final store = fresh();
      await store.load();
      final unit = a1.units.first;
      final lessons = a1.lessonsOf(unit);

      var evidence = unitEvidence(store, a1, unit);
      expect(evidence.lessonsDone, 0);

      await store.completeLesson(lessons.first);
      await store.completeLesson(lessons[2]);
      evidence = unitEvidence(store, a1, unit);
      expect(evidence.lessonsDone, 2);
      // Same source as the unit page's per-lesson pill: the lessons he finished.
      expect(
        lessons.where((lesson) => store.isDone(lesson.id)).length,
        evidence.lessonsDone,
      );
      expect(evidence.lessonsTotal, lessons.length);
    });
  });
}
