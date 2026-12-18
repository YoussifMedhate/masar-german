import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/exercises.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// Words he adds himself.
///
/// The point of the feature is that his word is not a second-class note: it
/// enters the same review schedule, survives a reload, and leaves the schedule
/// when he removes it. Old progress files must still load.
void main() {
  Store storeWith(MemoryStorage storage, DateTime when) => Store(
    storage,
    clock: () => when,
    levels: [levelA1],
  );

  test('a word he adds is kept and enters the review queue', () async {
    final storage = MemoryStorage();
    final store = storeWith(storage, DateTime(2026, 12, 17, 9));
    await store.load();
    final added = await store.addOwnWord(
      de: 'der Termin',
      ar: 'الميعاد',
      plural: 'die Termine',
      example: 'Ich habe morgen einen Termin.',
    );
    expect(added, isTrue);
    expect(store.ownWords, hasLength(1));

    // It joins the pool as a new word, the same way a lesson word does, and
    // answering it once puts it on a real schedule.
    final fresh = store.newQueue(store.reviewLessons);
    expect(
      fresh.any((entry) => entry.word.de == 'der Termin'),
      isTrue,
      reason: 'his word has to be in the same queue as the lesson words',
    );
    await store.review(store.ownWords.first, correct: true);
    final card = store.words[Store.wordKey(store.ownWords.first)];
    expect(card, isNotNull);
    expect(card!.due.isAfter(store.now), isTrue);

    // And it survives a reload with its fields.
    final again = storeWith(storage, DateTime(2026, 12, 18, 9));
    await again.load();
    expect(again.ownWords, hasLength(1));
    expect(again.ownWords.first.de, 'der Termin');
    expect(again.ownWords.first.ar, 'الميعاد');
    expect(again.ownWords.first.plural, 'die Termine');
    expect(again.ownWords.first.example, 'Ich habe morgen einen Termin.');
  });

  test('the same word is not added twice', () async {
    final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
    await store.load();
    expect(await store.addOwnWord(de: 'die Miete', ar: 'الإيجار'), isTrue);
    expect(await store.addOwnWord(de: 'die Miete', ar: 'الإيجار'), isFalse);
    expect(store.ownWords, hasLength(1));
  });

  test('a word with no German or no Arabic is refused', () async {
    final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
    await store.load();
    expect(await store.addOwnWord(de: '   ', ar: 'الإيجار'), isFalse);
    expect(await store.addOwnWord(de: 'die Miete', ar: '  '), isFalse);
    expect(store.ownWords, isEmpty);
  });

  test('removing a word takes its schedule with it', () async {
    final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
    await store.load();
    await store.addOwnWord(de: 'der Termin', ar: 'الميعاد');
    final word = store.ownWords.first;
    await store.review(word, correct: true);
    expect(store.words.containsKey(Store.wordKey(word)), isTrue);
    await store.removeOwnWord(word);
    expect(store.ownWords, isEmpty);
    expect(store.words.containsKey(Store.wordKey(word)), isFalse);
    // With no words of his own, the extra lesson is not in the pool at all.
    expect(
      store.reviewLessons.any((lesson) => lesson.id == 'own'),
      isFalse,
    );
  });

  test('his own words practise like lesson words', () async {
    final store = storeWith(MemoryStorage(), DateTime(2026, 12, 17, 9));
    await store.load();
    await store.addOwnWord(
      de: 'die Miete',
      ar: 'الإيجار',
      example: 'Die Miete ist hoch.',
    );
    final items = buildPracticeItems(store.ownLesson);
    expect(items, isNotEmpty);
    expect(items.every((item) => item.word.de == 'die Miete'), isTrue);
  });

  test('an older progress file with no own words still loads', () async {
    final storage = MemoryStorage(
      jsonEncode({'v': 8, 'done': ['a1-l1'], 'words': <String, Object?>{}}),
    );
    final store = storeWith(storage, DateTime(2026, 12, 17));
    await store.load();
    expect(store.ownWords, isEmpty);
    expect(store.doneLessons, contains('a1-l1'));
  });
}

/// The exercises a lesson can produce, for the one-word case.
List<Exercise> buildPracticeItems(Lesson lesson) => [
  for (final exercise in buildPractice(lesson))
    if (exercise.word.de == 'die Miete') exercise,
];
