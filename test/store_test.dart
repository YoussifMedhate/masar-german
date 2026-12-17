import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'helpers.dart';
import 'package:masar_german/quiz.dart';
import 'package:masar_german/store.dart';

void main() {
  DateTime clock = DateTime(2026, 12, 17, 20);

  Store fresh({String? seed}) {
    clock = DateTime(2026, 12, 17, 20);
    final store = Store(
      MemoryStorage(seed),
      clock: () => clock,
      levels: [levelA1],
    );
    return store;
  }

  final first = levelA1.lessons[0];
  final second = levelA1.lessons[1];

  test('a finished lesson seeds the schedule from the words the check asked',
      () async {
    final store = fresh();
    await store.load();
    final right = second.words[0];
    final missed = second.words[1];
    await store.completeLesson(second, correct: [right], missed: [missed]);

    expect(store.isDone(second.id), isTrue);
    expect(store.doneCount(levelA1.lessons), 1);
    expect(store.words.length, 2, reason: 'only the two asked words get a card');

    final rightState = store.words[Store.wordKey(right)]!;
    expect(rightState.stage, 1);
    expect(rightState.due, DateTime(2026, 12, 18, 20));

    final missedState = store.words[Store.wordKey(missed)]!;
    expect(missedState.stage, 0);
    expect(missedState.due, DateTime(2026, 12, 17, 20));
    expect(store.dueCount(levelA1.lessons), 1);
  });

  test('a right answer moves the word to the next gap', () async {
    final store = fresh();
    await store.load();
    final word = first.words.first;
    await store.completeLesson(first, correct: [word]);

    final state = store.words[Store.wordKey(word)]!;
    expect(state.stage, 1);

    clock = DateTime(2026, 12, 18, 20);
    await store.review(word, correct: true);
    expect(state.stage, 2);
    // FSRS decides the date now: it is ahead of today, and the memory state
    // moved with it.
    expect(state.due.isAfter(DateTime(2026, 12, 18, 20)), isTrue);
    final firstGap = state.due.difference(DateTime(2026, 12, 18, 20)).inDays;
    expect(state.card, isNotNull);
    expect(state.card!.reviews, greaterThan(0));

    clock = state.due;
    await store.review(word, correct: true);
    expect(state.stage, 3);
    final secondGap = state.due.difference(clock).inDays;
    // A word he keeps getting right stretches out, which is the whole point.
    expect(secondGap, greaterThanOrEqualTo(firstGap));
  });

  test('a wrong answer sends the word back to the start', () async {
    final store = fresh();
    await store.load();
    final word = first.words.first;
    await store.completeLesson(first, correct: [word]);
    final state = store.words[Store.wordKey(word)]!;

    clock = DateTime(2026, 12, 20, 20);
    await store.review(word, correct: true);
    await store.review(word, correct: false);

    expect(state.stage, 0);
    expect(state.wrong, 1);
    // It comes back in the same sitting, not tomorrow.
    expect(state.due, DateTime(2026, 12, 20, 20).add(Store.relearnGap));
    expect(state.card!.lapses, 1);
  });

  test('the streak counts days in a row', () async {
    final store = fresh();
    await store.load();
    final word = first.words.first;
    await store.completeLesson(first, correct: [word]);
    expect(store.streak, 1);

    clock = DateTime(2026, 12, 18, 9);
    await store.review(word, correct: true);
    expect(store.streak, 2);

    clock = DateTime(2026, 12, 20, 9);
    await store.review(word, correct: true);
    expect(store.streak, 1);
  });

  test('progress survives a save and a reload', () async {
    final storage = MemoryStorage();
    final store = Store(
      storage,
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.completeLesson(first, correct: first.words);
    await store.setAppearance('dark');

    final again = Store(
      storage,
      clock: () => DateTime(2026, 12, 18, 21),
      levels: [levelA1],
    );
    await again.load();
    expect(again.isDone(first.id), isTrue);
    expect(again.appearance, 'dark');
    expect(again.trackedWords, first.words.length);
    expect(again.dueCount(levelA1.lessons), first.words.length);
  });

  test('export then import restores the same progress', () async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.completeLesson(
      first,
      correct: first.words.take(3),
      missed: [first.words[3]],
    );
    final exported = store.exportJson();

    final other = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await other.load();
    await other.importJson(exported);

    expect(other.isDone(first.id), isTrue);
    expect(other.trackedWords, store.trackedWords);
    expect(other.dueCount(levelA1.lessons), store.dueCount(levelA1.lessons));
  });

  test('import refuses text that is not a progress file', () async {
    final store = fresh();
    await store.load();
    expect(() => store.importJson('hello'), throwsA(isA<FormatException>()));
    expect(
      () => store.importJson('{"v":9,"done":[]}'),
      throwsA(isA<FormatException>()),
    );
  });

  test('a corrupt file does not lock him out', () async {
    final store = fresh(seed: '{not json');
    await store.load();
    expect(store.loaded, isTrue);
    expect(store.doneLessons, isEmpty);
  });

  test('notes, skills and a placement start survive a save and a reload',
      () async {
    final storage = MemoryStorage();
    final store = Store(
      storage,
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.setNote(first.id, 'الفعل بيجي تاني في الجملة');
    await store.bumpSkill('production');
    await store.bumpSkill('production');
    await store.bumpSkill('listening');
    await store.setStartLesson('A1', levelA1.lessons[4]);

    final again = Store(
      storage,
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await again.load();
    expect(again.note(first.id), 'الفعل بيجي تاني في الجملة');
    expect(again.skill('production'), 2);
    expect(again.skill('listening'), 1);
    expect(again.skill('writing'), 0);
    expect(again.startLessonFor('A1')?.number, levelA1.lessons[4].number);

    await again.setNote(first.id, '   ');
    expect(again.note(first.id), '');
    expect(again.notes.containsKey(first.id), isFalse);
  });

  test('a version 2 progress file still loads and gains the new fields',
      () async {
    final legacy = '{"v":2,"appearance":"dark","activeLevel":"A1",'
        '"done":["${first.id}"],"days":["2026-12-17"],"words":{}}';
    final store = Store(
      MemoryStorage(legacy),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    expect(store.appearance, 'dark');
    expect(store.isDone(first.id), isTrue);
    expect(store.notes, isEmpty);
    expect(store.skills, isEmpty);
  });

  test('the recall check asks four-option questions with one right answer', () {
    final questions = buildQuestions(
      targets: [for (final word in first.words) Target(first, word)],
      pool: levelA1.allWords,
      random: Random(3),
    );
    expect(questions.length, 5);
    for (final question in questions) {
      expect(question.options[question.answer], question.correct);
      expect(question.options.toSet().length, question.options.length);
      expect(question.options.length, 4);
    }
  });
}
