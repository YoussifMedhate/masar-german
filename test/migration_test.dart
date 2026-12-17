import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The scheduler changed under him. A progress file written before FSRS has to
/// load with the same due words, in the same order, and a card in the middle of
/// its ladder must not be pushed back to the start.
void main() {
  final level = loadLevel('a1');
  final lessons = level.lessons;
  final wordA = lessons[0].words[0];
  final wordB = lessons[0].words[1];
  final wordC = lessons[1].words[0];

  final clock = DateTime(2026, 12, 17, 20);

  /// A progress file exactly as the version before FSRS wrote it: stages, due
  /// dates and counts, and no FSRS block anywhere.
  String oldFile() => jsonEncode({
    'v': 5,
    'appearance': 'system',
    'activeLevel': 'A1',
    'done': [lessons[0].id, lessons[1].id],
    'days': ['2026-12-15', '2026-12-16'],
    'videos': <String>[],
    'sessions': <String>[],
    'words': {
      // Due now, stage 3: the one he is about to review.
      Store.wordKey(wordA): {
        'stage': 3,
        'due': DateTime(2026, 12, 17, 9).toIso8601String(),
        'right': 3,
        'wrong': 1,
      },
      // Due tomorrow, stage 2.
      Store.wordKey(wordB): {
        'stage': 2,
        'due': DateTime(2026, 12, 18, 9).toIso8601String(),
        'right': 2,
        'wrong': 0,
      },
      // Due next week, stage 5: the furthest along.
      Store.wordKey(wordC): {
        'stage': 5,
        'due': DateTime(2026, 12, 24, 9).toIso8601String(),
        'right': 5,
        'wrong': 0,
      },
    },
    'notes': {lessons[0].id: 'ملاحظة قديمة'},
    'skills': {'production': 4},
    'startLessons': {'A1': lessons[0].id},
    'checkpoints': <String, Object?>{},
    'mistakes': <Object?>[],
  });

  Store open(String raw) => Store(
    MemoryStorage(raw),
    clock: () => clock,
    levels: [level],
  );

  test('the due words and their order survive the change to FSRS', () async {
    final store = open(oldFile());
    await store.load();

    final due = store.dueQueue(store.reviewLessons);
    final dueWords = due.map((entry) => entry.word.de).toList();
    // Only the one whose date has arrived; tomorrow's card is not due yet.
    expect(dueWords, [wordA.de]);

    // Everything the old file carried is still there.
    expect(store.isDone(lessons[0].id), isTrue);
    expect(store.isDone(lessons[1].id), isTrue);
    expect(store.note(lessons[0].id), 'ملاحظة قديمة');
    expect(store.skill('production'), 4);
    expect(store.startLessons['A1'], lessons[0].id);
  });

  test('a card mid-ladder keeps its stage and its date until it is answered',
      () async {
    final store = open(oldFile());
    await store.load();

    final before = store.words[Store.wordKey(wordB)]!;
    expect(before.stage, 2);
    expect(before.due, DateTime(2026, 12, 18, 9));
    // No FSRS block was written by the old version, so nothing pretends to
    // know its stability yet.
    expect(before.card, isNull);

    // Opening the app does not touch the schedule.
    final reopened = open(store.exportJson());
    await reopened.load();
    final after = reopened.words[Store.wordKey(wordB)]!;
    expect(after.stage, 2);
    expect(after.due, DateTime(2026, 12, 18, 9));

    // The furthest-along card is not dragged back either.
    final far = reopened.words[Store.wordKey(wordC)]!;
    expect(far.stage, 5);
    expect(far.due, DateTime(2026, 12, 24, 9));
  });

  test('answering an old card builds its FSRS state without a reset', () async {
    final store = open(oldFile());
    await store.load();
    final key = Store.wordKey(wordA);
    final stageBefore = store.words[key]!.stage;

    await store.review(wordA, correct: true);
    final state = store.words[key]!;
    expect(state.card, isNotNull);
    expect(state.card!.reviews, greaterThan(0));
    // The stage label keeps counting up from where it was, not from zero.
    expect(state.stage, stageBefore + 1);
    expect(state.due.isAfter(clock), isTrue);
    // Its stability starts from the gap it was already on, so the word is not
    // treated as brand new.
    expect(state.card!.stability, greaterThan(1));
  });

  test('a wrong answer is logged with the pattern it belongs to', () async {
    final store = open(oldFile());
    await store.load();
    await store.review(wordA, correct: false, kind: 'practice');

    expect(store.mistakes, isNotEmpty);
    final mistake = store.mistakes.last;
    expect(mistake.german, wordA.de);
    expect(mistake.kind, 'practice');
    // The pattern comes from what the content says about the word, and stays
    // null when the word carries no such fact.
    expect(mistake.pattern, Store.patternOf(wordA));

    // It survives a save and a reload, so the analysis can read history.
    final reopened = open(store.exportJson());
    await reopened.load();
    expect(reopened.mistakes.length, store.mistakes.length);
    expect(reopened.mistakes.last.german, wordA.de);
    expect(reopened.mistakes.last.pattern, mistake.pattern);
  });

  test('a right answer writes no mistake', () async {
    final store = open(oldFile());
    await store.load();
    await store.review(wordA, correct: true);
    expect(store.mistakes, isEmpty);
  });
}
