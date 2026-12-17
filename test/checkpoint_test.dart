import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/pages/checkpoint_page.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The unit checkpoint asks the four skills from the unit's own content, and
/// keeps the score with his progress.
void main() {
  final a1 = loadLevel('a1');
  final unit = a1.units.first;
  final unitWords = {
    for (final lesson in a1.lessonsOf(unit))
      for (final word in lesson.words) word.de,
  };

  test('a unit checkpoint is built only from that unit and its own words', () {
    final plan = CheckpointPlan.build(a1, unit, random: Random(7));
    expect(plan.isEmpty, isFalse);
    expect(plan.listen.length, lessThanOrEqualTo(CheckpointPlan.listenCount));
    expect(plan.read.length, lessThanOrEqualTo(CheckpointPlan.readCount));
    expect(plan.write.length, lessThanOrEqualTo(CheckpointPlan.writeCount));
    expect(plan.speak.length, lessThanOrEqualTo(CheckpointPlan.speakCount));

    for (final item in plan.listen) {
      expect(unitWords, contains(item.word.de));
      expect(item.options.length, 3);
      expect(item.options[item.answer], item.word.ar);
    }
    for (final item in plan.read) {
      expect(unitWords, contains(item.word.de));
      expect(item.word.example, isNotNull);
      expect(item.options[item.answer], item.word.exampleAr);
    }
    for (final item in plan.write) {
      expect(unitWords, contains(item.word.de));
    }
    for (final item in plan.speak) {
      expect(item.phrase.trim(), isNotEmpty);
    }
    // No word is asked twice in the same skill.
    expect(plan.listen.map((i) => i.word.de).toSet().length, plan.listen.length);
    expect(plan.write.map((i) => i.word.de).toSet().length, plan.write.length);
  });

  test('typing is marked fairly: article optional, umlauts either way', () {
    final item = CheckpointWriteItem(
      const Word('die Übung', 'التمرين', plural: 'die Übungen'),
    );
    expect(item.matches('die Übung'), isTrue);
    expect(item.matches('Übung'), isTrue);
    expect(item.matches('  uebung '), isTrue);
    expect(item.matches('die Uebung.'), isTrue);
    expect(item.matches('der Übung'), isFalse);
    expect(item.matches(''), isFalse);

    final phrase = CheckpointWriteItem(
      const Word('sich freuen', 'يفرح'),
    );
    expect(phrase.matches('sich freuen'), isTrue);
    expect(phrase.matches('freuen'), isFalse, reason: 'the verb is two words');
  });

  test('a saved checkpoint survives export and import', () async {
    final store = Store(MemoryStorage(), levels: [a1]);
    await store.load();
    expect(store.checkpointOf(a1.code, unit), isNull);
    await store.saveCheckpoint(
      a1.code,
      unit,
      CheckpointResult({
        'hoeren': [3, 4],
        'lesen': [4, 4],
        'schreiben': [2, 3],
        'sprechen': [3, 3],
      }, DateTime(2026, 12, 17)),
    );
    final saved = store.checkpointOf(a1.code, unit)!;
    expect(saved.right, 12);
    expect(saved.total, 14);
    expect(saved.rightOf('lesen'), 4);

    final reopened = Store(MemoryStorage(store.exportJson()), levels: [a1]);
    await reopened.load();
    final again = reopened.checkpointOf(a1.code, unit)!;
    expect(again.right, 12);
    expect(again.total, 14);
    expect(again.rightOf('schreiben'), 2);
    expect(again.at, DateTime(2026, 12, 17));
  });

  test('a version 4 progress file loads with no checkpoints', () async {
    final saved = jsonEncode({
      'v': 4,
      'appearance': 'system',
      'activeLevel': 'A1',
      'done': <String>[],
      'days': <String>[],
      'videos': ['a1-l1|abc'],
      'sessions': ['a1-l1|0'],
      'words': <String, Object?>{},
      'notes': <String, Object?>{},
      'skills': <String, Object?>{},
      'startLessons': <String, Object?>{},
    });
    final store = Store(MemoryStorage(saved), levels: [a1]);
    await store.load();
    expect(store.checkpoints, isEmpty);
    expect(store.watchedVideos, contains('a1-l1|abc'));
    expect(store.doneSessions, contains('a1-l1|0'));
    expect((jsonDecode(store.exportJson()) as Map<String, Object?>)['v'], 8);
  });
}
