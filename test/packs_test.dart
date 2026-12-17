import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/content_loader.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// Two numbers and one id that have to be right: the review counter must count
/// words, not places a word appears, and a topic pack must keep its id when the
/// pack file is rebuilt.
void main() {
  final extraRaw = File('assets/content/extra_words.json').readAsStringSync();

  List<Level> allLevels() {
    final levels = [loadLevel('a1'), loadLevel('a2'), loadLevel('b1')];
    for (final level in levels) {
      level.packs.addAll(buildPacks(level.code, extraRaw));
    }
    return levels;
  }

  test('the review counter counts words, not appearances', () async {
    final levels = allLevels();
    final store = Store(MemoryStorage(), levels: levels);
    await store.load();

    var appearances = 0;
    final cards = <String>{};
    for (final lesson in store.reviewLessons) {
      for (final word in lesson.words) {
        appearances++;
        cards.add(Store.wordKey(word));
      }
    }

    expect(appearances, 2793, reason: 'the old denominator summed these');
    expect(cards.length, 2534, reason: 'the real number of word cards');
    expect(store.reviewWordCount, 2534);
    expect(store.reviewWordCount, cards.length);
  });

  test('topic pack ids do not move when the file is rebuilt or reordered',
      () async {
    final first = buildPacks('a1', extraRaw);
    final second = buildPacks('a1', extraRaw);
    expect(first.map((p) => p.id).toList(), second.map((p) => p.id).toList());

    // Same words, reversed order in the file: the ids must not change.
    final data =
        jsonDecode(extraRaw) as Map<String, Object?>;
    final words = (data['words'] as List<Object?>).reversed.toList();
    final reordered = buildPacks(
      'a1',
      jsonEncode({'words': words}),
    );
    expect(
      reordered.map((p) => p.id).toSet(),
      first.map((p) => p.id).toSet(),
      reason: 'an id must come from the theme, not from the position',
    );
    for (final pack in reordered) {
      final same = first.firstWhere((p) => p.id == pack.id);
      expect(pack.title, same.title);
      expect(pack.words.length, same.words.length);
    }
  });

  test('every pack id in every level is unique', () {
    final ids = <String>[];
    for (final level in allLevels()) {
      ids.addAll(level.packs.map((pack) => pack.id));
    }
    expect(ids.length, ids.toSet().length);
    expect(ids.every((id) => id.startsWith('extra-')), isTrue);
  });
}
