import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The extra vocabulary packs: 1,249 words grouped by theme, reviewable, and
/// never counted in lesson progress.
void main() {
  final words =
      (jsonDecode(File('assets/content/extra_words.json').readAsStringSync())
              as Map<String, Object?>)['words']
          as List<Object?>;

  List<Lesson> packsFor(String levelCode) {
    final byTheme = <String, List<Word>>{};
    for (final entry in words.cast<Map<String, Object?>>()) {
      if ('${entry['level']}' != levelCode) continue;
      final theme = '${entry['theme']}';
      byTheme.putIfAbsent(theme, () => []).add(Word.fromJson(entry));
    }
    return [
      for (final entry in byTheme.entries)
        Lesson(
          id: 'extra-${levelCode.toLowerCase()}',
          number: 0,
          title: entry.key,
          subtitle: '',
          goal: '',
          videos: const [],
          notes: const [],
          words: entry.value,
        ),
    ];
  }

  test('the pack file holds 1,249 words, every one with both examples', () {
    expect(words.length, 1249);
    final levels = <String, int>{};
    for (final entry in words.cast<Map<String, Object?>>()) {
      levels['${entry['level']}'] = (levels['${entry['level']}'] ?? 0) + 1;
      expect(entry['de'], isNotNull);
      expect(entry['ar'], isNotNull);
      expect(entry['example'], isNotNull, reason: '${entry['de']}');
      expect(entry['exampleAr'], isNotNull, reason: '${entry['de']}');
      expect(entry['theme'], isNotNull);
    }
    expect(levels, {'A1': 170, 'A2': 330, 'B1': 749});
  });

  test('pack words are reviewable but never count as lessons', () async {
    var now = DateTime(2026, 12, 17, 20);
    final store = Store(
      MemoryStorage(),
      clock: () => now,
      levels: [levelA1],
    );
    await store.load();
    store.levels.first.packs.addAll(packsFor('A1'));
    final pack = store.packLessons.first;

    expect(store.packLessons, isNotEmpty);
    expect(
      store.reviewLessons.length,
      store.lessons.length + store.packLessons.length,
    );
    // Lesson progress ignores packs entirely.
    expect(store.doneCount(store.lessons), 0);
    expect(store.progress(store.lessons), 0);

    final word = pack.words.first;
    await store.review(word, correct: false);
    expect(store.weakWords().any((entry) => entry.word.de == word.de), isTrue);
    expect(store.trackedWords, 1);
    expect(store.dueCount(store.reviewLessons), 0, reason: 'back in 6 hours');

    // Seven hours later the same word is due, and the lesson maths still ignores
    // it.
    now = DateTime(2026, 12, 18, 3);
    expect(store.dueCount(store.reviewLessons), 1);
    expect(
      store.dueQueue(store.reviewLessons).any((e) => e.word.de == word.de),
      isTrue,
    );
    expect(store.progress(store.lessons), 0);
  });

  test('every pack word parses into the same Word shape as lesson words', () {
    for (final level in ['A1', 'A2', 'B1']) {
      for (final pack in packsFor(level)) {
        for (final word in pack.words) {
          expect(word.de.trim(), isNotEmpty);
          expect(word.ar.trim(), isNotEmpty);
          expect(word.speakable, isNotEmpty);
        }
      }
    }
  });
}
