import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/exam.dart';
import 'package:masar_german/store.dart';
import 'package:masar_german/xp.dart';

import 'helpers.dart';

/// XP and levels.
///
/// XP pays for work only, once per piece of work, and never goes down.
void main() {
  Store storeWith(MemoryStorage storage, DateTime when) => Store(
    storage,
    clock: () => when,
    levels: [levelA1],
  );

  group('what pays', () {
    test('a correct answer pays 2, a wrong one pays nothing and never subtracts',
        () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      final word = levelA1.lessons.first.words.first;
      await store.review(word, correct: true);
      expect(store.xp, Xp.answer);
      final afterRight = store.xp;
      await store.review(word, correct: false);
      expect(store.xp, afterRight, reason: 'a wrong answer never takes XP');
      expect(Xp.answer, 2);
    });

    test('finishing a lesson pays 10, once', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      final lesson = levelA1.lessons.first;
      await store.completeLesson(lesson);
      expect(store.xp, Xp.lesson);
      await store.completeLesson(lesson);
      expect(store.xp, Xp.lesson, reason: 'the same lesson cannot pay twice');
      expect(Xp.lesson, 10);
    });

    test('a graded text pays 10 only when it reaches the pass mark', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      await store.recordReading('a1-lesen-1', correct: 1, total: 3);
      expect(store.xp, 0, reason: '33% is under the 60% mark');
      await store.recordReading('a1-lesen-1', correct: 2, total: 3);
      expect(store.xp, Xp.reading);
      await store.recordReading('a1-lesen-1', correct: 3, total: 3);
      expect(store.xp, Xp.reading, reason: 'the same text cannot pay twice');
    });

    test('a checkpoint with answers pays 25, once', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      final level = levelA1;
      final unit = level.units.first;
      final result = CheckpointResult({
        'reading': [6, 8],
      }, DateTime(2026, 12, 17));
      await store.saveCheckpoint(level.code, unit, result);
      expect(store.xp, Xp.checkpoint);
      await store.saveCheckpoint(level.code, unit, result);
      expect(store.xp, Xp.checkpoint);
      expect(Xp.checkpoint, 25);
    });

    test('a mock exam pays 25 only when it has answers in it', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      final plan = ExamPlan.forLevel('A1');
      await store.startExam(plan);
      await store.saveExam(store.examAttempt!);
      expect(store.xp, 0, reason: 'an exam with no answers is not work yet');
      final answered = store.examAttempt!..answers['q1'] = 1;
      await store.saveExam(answered);
      expect(store.xp, Xp.checkpoint);
      await store.saveExam(answered);
      expect(store.xp, Xp.checkpoint);
    });

    test('opening the app pays nothing', () async {
      final storage = MemoryStorage();
      final store = storeWith(storage, DateTime(2026, 12, 17, 9));
      await store.load();
      await store.setAppearance('dark');
      await store.setVideoWatched(levelA1.lessons.first.id, 'v1', true);
      expect(store.xp, 0);
      final again = storeWith(storage, DateTime(2026, 12, 18, 9));
      await again.load();
      expect(again.xp, 0);
    });
  });

  group('no double pay', () {
    test('the same exercise answered right twice pays once', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      final word = levelA1.lessons.first.words.first;
      await store.review(word, correct: true, kind: 'article');
      await store.review(word, correct: true, kind: 'article');
      expect(store.xp, Xp.answer);
      // A different exercise on the same word is a different piece of work.
      await store.review(word, correct: true, kind: 'meaning');
      expect(store.xp, Xp.answer * 2);
    });

    test('XP survives a reload and is not paid again', () async {
      final storage = MemoryStorage();
      final store = storeWith(storage, DateTime(2026, 12, 17, 9));
      await store.load();
      await store.completeLesson(levelA1.lessons.first);
      expect(store.xp, Xp.lesson);
      final again = storeWith(storage, DateTime(2026, 12, 18, 9));
      await again.load();
      expect(again.xp, Xp.lesson);
      await again.completeLesson(levelA1.lessons.first);
      expect(again.xp, Xp.lesson, reason: 'a reload cannot make work pay twice');
    });

    test('importing an older progress file keeps the XP it has', () async {
      final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
      await store.load();
      await store.completeLesson(levelA1.lessons.first);
      final exported = store.exportJson();
      final other = storeWith(MemoryStorage(), DateTime(2026, 12, 18, 9));
      await other.load();
      await other.importJson(exported);
      expect(other.xp, Xp.lesson);
    });

    test('a progress file from before XP loads with zero', () async {
      final storage = MemoryStorage(
        jsonEncode({'v': 8, 'done': ['a1-l1'], 'words': <String, Object?>{}}),
      );
      final store = storeWith(storage, DateTime(2026, 12, 17));
      await store.load();
      expect(store.xp, 0);
      expect(store.xpLevel, 1);
    });
  });

  group('levels', () {
    test('each level costs more than the one before', () {
      final gaps = <int>[];
      for (var i = 1; i < Xp.thresholds.length; i++) {
        gaps.add(Xp.thresholds[i] - Xp.thresholds[i - 1]);
      }
      for (var i = 1; i < gaps.length; i++) {
        expect(gaps[i], greaterThan(gaps[i - 1]), reason: 'level $i is not steeper');
      }
    });

    test('the level follows the total', () {
      expect(Xp.levelFor(0), 1);
      expect(Xp.levelFor(99), 1);
      expect(Xp.levelFor(100), 2);
      expect(Xp.levelFor(249), 2);
      expect(Xp.levelFor(250), 3);
      expect(Xp.levelFor(3200), 10);
      expect(Xp.levelFor(99999), Xp.thresholds.length);
    });

    test('the next level line says how much is left', () {
      expect(Xp.nextLine(0), contains('100 XP'));
      expect(Xp.nextLine(40), contains('60 XP'));
      expect(Xp.nextLine(100), contains('150 XP'));
      expect(Xp.nextLine(5000), 'وصلت لآخر مستوى في مسار.');
    });

    test('progress runs from the current level to the next', () {
      expect(Xp.progress(0), 0);
      expect(Xp.progress(100), 0);
      expect(Xp.progress(175), closeTo(0.5, 0.01));
      expect(Xp.progress(5000), 1);
    });
  });
}
