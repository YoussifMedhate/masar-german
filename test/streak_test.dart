import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// What the app counts as work.
///
/// The rule: a day counts only when he finished a lesson or answered something.
/// Opening the app, leaving it open, or reading a screen must never mark a day,
/// because the streak is printed as work done and has to mean that.
void main() {
  Store storeAt(DateTime when, {MemoryStorage? storage}) {
    final store = Store(
      storage ?? MemoryStorage(),
      clock: () => when,
      levels: [levelA1],
    );
    return store;
  }

  test('opening the app and looking around marks no day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    expect(store.studyDays, isEmpty);
    expect(store.streak, 0);
    // Nothing he can do in the settings or by reading a lesson counts either.
    await store.setAppearance('dark');
    await store.setVideoWatched(levelA1.lessons.first.id, 'v1', true);
    await store.setNote(levelA1.lessons.first.id, 'ملاحظة');
    expect(store.studyDays, isEmpty);
    expect(store.streak, 0);
  });

  test('finishing a lesson marks the day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    await store.completeLesson(levelA1.lessons.first);
    expect(store.studyDays, hasLength(1));
    expect(store.streak, 1);
  });

  test('answering a word in practice marks the day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    final word = levelA1.lessons.first.words.first;
    await store.review(word, correct: true);
    expect(store.studyDays, hasLength(1));
  });

  test('answering a review card marks the day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    final word = levelA1.lessons.first.words.first;
    await store.review(word, correct: true);
    expect(store.studyDays, hasLength(1));
  });

  test('answering a grammar item marks the day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    await store.answerRule('plural', correct: true);
    expect(store.studyDays, hasLength(1));
  });

  test('answering a graded text marks the day', () async {
    final store = storeAt(DateTime(2026, 12, 17, 9));
    await store.load();
    await store.recordReading('a1-lesen-1', correct: 2, total: 3);
    expect(store.studyDays, hasLength(1));
  });

  test('the streak counts work days in a row, and stops at a gap', () async {
    final storage = MemoryStorage();
    final first = storeAt(DateTime(2026, 12, 15, 9), storage: storage);
    await first.load();
    await first.review(levelA1.lessons.first.words.first, correct: true);
    final second = storeAt(DateTime(2026, 12, 16, 9), storage: storage);
    await second.load();
    await second.review(levelA1.lessons.first.words.first, correct: true);
    final third = storeAt(DateTime(2026, 12, 17, 9), storage: storage);
    await third.load();
    await third.review(levelA1.lessons.first.words.first, correct: true);
    expect(third.streak, 3);
    // The next day he only opens the app: no new day is recorded, so the
    // streak still stands at the last day he actually worked.
    final fourth = storeAt(DateTime(2026, 12, 18, 9), storage: storage);
    await fourth.load();
    expect(fourth.studyDays, hasLength(3));
    expect(fourth.streak, 3);
    // Two days of nothing at all, and it is over.
    final fifth = storeAt(DateTime(2026, 12, 19, 9), storage: storage);
    await fifth.load();
    expect(fifth.streak, 0);
  });
}
