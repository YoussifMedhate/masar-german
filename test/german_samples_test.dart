import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The German the app shows as a hint, a placeholder or an example.
///
/// Every string here is read out of the source and checked, so a wrong sentence
/// cannot slip back in: one shipped sentence said «Der Zug fährt von Bahnhof
/// drei», which is missing both the contraction and the separable verb.
void main() {
  final sources = {
    'my words example': File('lib/pages/my_words_page.dart').readAsStringSync(),
    'speaking task hint': File('lib/pages/tasks_page.dart').readAsStringSync(),
  };

  /// German sample sentences, as they appear in the source.
  final samples = {
    'my words example': 'Der Zug fährt um drei Uhr vom Bahnhof ab.',
    'speaking task hint': 'Ich heiße ... Ich komme aus ...',
  };

  test('every shipped German sample is in the source', () {
    for (final entry in samples.entries) {
      expect(
        sources[entry.key],
        contains(entry.value),
        reason: '${entry.key} changed; check the German before updating this test',
      );
    }
  });

  test('a place after a preposition carries its article', () {
    // «von Bahnhof», «zu Schule», «in Kino» are the mistakes this catches.
    final bare = RegExp(
      r'\b(von|zu|in|auf|bei|an)\s+(Bahnhof|Schule|Arzt|Kino|Supermarkt|Büro|Praxis)\b',
    );
    for (final entry in samples.entries) {
      expect(bare.hasMatch(entry.value), isFalse, reason: entry.key);
    }
  });

  test('the example is a whole sentence', () {
    final sentence = samples['my words example']!;
    expect(sentence.endsWith('.'), isTrue);
    expect(sentence.split(' ').length, greaterThanOrEqualTo(4));
    // The separable verb's prefix sits at the end, where it belongs.
    expect(sentence.trimRight().endsWith('ab.'), isTrue);
  });

  test('no German sample is left in the sources that the test does not know', () {
    // Any capitalised German run with a full stop in the UI files has to be
    // listed above, so this test fails when someone adds one unvetted.
    final germanSentence = RegExp(r"'([A-ZÄÖÜ][^']{12,}\.)'");
    for (final entry in sources.entries) {
      for (final match in germanSentence.allMatches(entry.value)) {
        final text = match.group(1)!;
        // Arabic text is not German; only Latin-only runs are checked.
        if (RegExp(r'[\u0600-\u06FF]').hasMatch(text)) continue;
        expect(
          samples.values.any((sample) => sample == text),
          isTrue,
          reason: 'unvetted German sentence in ${entry.key}: $text',
        );
      }
    }
  });
}
