import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// New words enter the schedule a few at a time. The cap is what keeps a large
/// vocabulary from landing as a wall of reviews.
void main() {
  final level = loadLevel('a1');
  var clock = DateTime(2026, 12, 17, 20);

  Store open({String? raw}) => Store(
    MemoryStorage(raw),
    clock: () => clock,
    levels: [level],
  );

  test('the default cap is fifteen a day', () async {
    final store = open();
    await store.load();
    expect(store.newCardsPerDay, 15);
    expect(store.newQueue(store.reviewLessons).length, 15);
  });

  test('introducing words uses up the day and resets tomorrow', () async {
    final store = open();
    await store.load();
    final first = store.newQueue(store.reviewLessons);
    expect(first.length, 15);
    for (final entry in first) {
      await store.review(entry.word, correct: true);
    }
    expect(store.newIntroducedToday, 15);
    expect(store.newRoomToday, 0);
    expect(store.newQueue(store.reviewLessons), isEmpty);

    // The next day has its own allowance.
    clock = DateTime(2026, 12, 18, 20);
    expect(store.newIntroducedToday, 0);
    expect(store.newQueue(store.reviewLessons).length, 15);
  });

  test('a card already in the schedule is never offered as new', () async {
    final store = open();
    await store.load();
    final first = store.newQueue(store.reviewLessons).first;
    await store.review(first.word, correct: false);
    final offered = store.newQueue(store.reviewLessons, limit: 500);
    expect(offered.any((entry) => entry.word.de == first.word.de), isFalse);
  });

  test('the cap is his to change and it survives a reload', () async {
    final store = open();
    await store.load();
    await store.setNewCardsPerDay(40);
    expect(store.newCardsPerDay, 40);
    expect(store.newQueue(store.reviewLessons).length, 40);

    final reopened = open(raw: store.exportJson());
    await reopened.load();
    expect(reopened.newCardsPerDay, 40);
    expect(
      (jsonDecode(reopened.exportJson()) as Map<String, Object?>)['v'],
      7,
    );
  });

  test('an older progress file loads with the default cap', () async {
    final raw = jsonEncode({
      'v': 6,
      'appearance': 'system',
      'activeLevel': 'A1',
      'done': <String>[],
      'days': <String>[],
      'words': <String, Object?>{},
      'notes': <String, Object?>{},
      'skills': <String, Object?>{},
      'startLessons': <String, Object?>{},
      'mistakes': <Object?>[],
    });
    final store = open(raw: raw);
    await store.load();
    expect(store.newCardsPerDay, 15);
    expect(store.newQueue(store.reviewLessons).length, 15);
  });
}
