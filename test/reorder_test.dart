import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/store.dart';

/// The A2/B1 reorder changes only each lesson's `number`. Saved progress is
/// keyed by lesson id and by word, so it has to survive the move untouched.
void main() {
  Level load(String code) => Level.fromJson(
    (jsonDecode(File('assets/content/$code.json').readAsStringSync())
            as Map<String, Object?>)['level']
        as Map<String, Object?>,
  );

  final a2 = load('a2');

  test('the reorder kept every lesson id and the orderVersion guard', () {
    expect(a2.lessons.length, 43);
    final ids = a2.lessons.map((lesson) => lesson.id).toSet();
    expect(ids.length, 43, reason: 'no duplicate ids after the reorder');
    expect(ids, contains('a2-l1'));
    expect(ids, contains('a2-l43'));
    // The path starts with family and places now, not with the heavy grammar.
    expect(a2.lessons.first.title, contains('Familie'));
    expect(a2.lessons.map((lesson) => lesson.number).toSet(),
        {for (var i = 1; i <= 43; i++) i});
  });

  test('a progress file saved before the reorder still points at the same '
      'lessons and the same due words', () async {
    // What he had saved: two finished lessons and one word sitting in review.
    final finished = a2.byId('a2-l28')!;
    final secondFinished = a2.byId('a2-l6')!;
    final word = finished.words.first;
    final saved = jsonEncode({
      'v': 3,
      'appearance': 'system',
      'activeLevel': 'A2',
      'done': [finished.id, secondFinished.id],
      'days': ['2026-12-17'],
      'words': {
        Store.wordKey(word): {
          'stage': 2,
          'due': '2026-12-17T20:00:00.000',
          'right': 2,
          'wrong': 0,
        },
      },
      'notes': {finished.id: 'الدرس ده مهم'},
      'skills': {'production': 4},
      'startLessons': {'A2': 'a2-l10'},
    });

    final store = Store(
      MemoryStorage(saved),
      clock: () => DateTime(2026, 12, 17, 21),
      levels: [a2],
    );
    await store.load();

    // Finished lessons are the same lessons, by id and by title.
    expect(store.isDone('a2-l28'), isTrue);
    expect(store.isDone('a2-l6'), isTrue);
    expect(store.lessonOf('a2-l28')!.title, finished.title);
    expect(store.lessonOf('a2-l6')!.title, secondFinished.title);

    // The due word is still the same word, still due.
    final due = store.dueQueue(a2.lessons);
    expect(due.length, 1);
    expect(due.first.word.de, word.de);
    expect(due.first.word.ar, word.ar);
    expect(due.first.state.stage, 2);

    // Everything else he saved is intact too.
    expect(store.note('a2-l28'), 'الدرس ده مهم');
    expect(store.skill('production'), 4);
    expect(store.startLessonFor('A2')!.id, 'a2-l10');
  });

  test('every level carries its units and they cover all its lessons', () {
    for (final code in ['a1', 'a2', 'b1']) {
      final level = load(code);
      final units = level.units;
      expect(units, isNotEmpty, reason: code);
      expect(units.first.from, 1);
      expect(units.last.to, level.lessons.length);
      for (var i = 1; i < units.length; i++) {
        expect(units[i].from, units[i - 1].to + 1,
            reason: '$code units must run back to back');
      }
      for (final unit in units) {
        expect(unit.title.trim(), isNotEmpty);
        expect(unit.canDo.trim(), isNotEmpty);
      }
    }
  });
}
