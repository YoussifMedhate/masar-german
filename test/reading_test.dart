import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/reading.dart';
import 'package:masar_german/store.dart';

/// The graded texts are shipped content, so the test reads the same file the
/// app reads and checks the things a broken text would break: a question whose
/// answer is not one of its choices, two identical choices, a missing reason.
void main() {
  final raw = jsonDecode(File('assets/content/reading.json').readAsStringSync())
      as Map<String, Object?>;

  List<ReadingText> textsOf(String level) => [
    for (final text in (raw[level] as List<Object?>))
      ReadingText.fromJson(text as Map<String, Object?>),
  ];

  group('the shipped texts', () {
    test('every level has reading and listening texts', () {
      for (final level in ['a1', 'a2', 'b1']) {
        final texts = textsOf(level);
        expect(texts, isNotEmpty, reason: level);
        expect(texts.any((text) => !text.isListening), isTrue, reason: level);
        expect(texts.any((text) => text.isListening), isTrue, reason: level);
        for (final text in texts) {
          expect(text.questions, isNotEmpty, reason: text.id);
          expect(text.lines, isNotEmpty, reason: text.id);
          expect(text.levelCode, level.toUpperCase(), reason: text.id);
        }
      }
    });

    test('every question has a right answer among its choices', () {
      for (final level in ['a1', 'a2', 'b1']) {
        for (final text in textsOf(level)) {
          for (final question in text.questions) {
            expect(question.options.length, greaterThanOrEqualTo(2));
            expect(question.answer, inInclusiveRange(0, question.options.length - 1));
            expect(
              question.options.toSet().length,
              question.options.length,
              reason: '${text.id}: ${question.question}',
            );
            expect(question.why.trim(), isNotEmpty, reason: text.id);
          }
        }
      }
    });
  });

  group('scoring', () {
    final at = DateTime(2026, 12, 17);
    test('the pass mark is 60% of the questions', () {
      expect(ReadingResult(correct: 2, total: 3, at: at).passed, isTrue);
      expect(ReadingResult(correct: 1, total: 3, at: at).passed, isFalse);
      expect(ReadingResult(correct: 0, total: 3, at: at).passed, isFalse);
      expect(ReadingResult(correct: 3, total: 5, at: at).passed, isTrue);
      expect(ReadingResult(correct: 2, total: 5, at: at).passed, isFalse);
    });

    test('a result reads as correct out of total', () {
      expect(ReadingResult(correct: 3, total: 4, at: at).label, '3 من 4');
    });
  });

  group('results are kept', () {
    test('a recorded result survives a reload', () async {
      final storage = MemoryStorage();
      final store = Store(
        storage,
        clock: () => DateTime(2026, 12, 17, 20),
        levels: [],
      );
      await store.load();
      await store.recordReading('a1-lesen-1', correct: 3, total: 3);
      final again = Store(storage, clock: () => DateTime(2026, 12, 18, 9), levels: []);
      await again.load();
      expect(again.reading['a1-lesen-1']?.correct, 3);
      expect(again.reading['a1-lesen-1']?.total, 3);
      expect(again.reading['a1-lesen-1']?.passed, isTrue);
    });

    test('an older progress file without results still loads', () async {
      final storage = MemoryStorage(
        jsonEncode({
          'v': 8,
          'done': ['a1-l1'],
          'words': <String, Object?>{},
        }),
      );
      final store = Store(storage, clock: () => DateTime(2026, 12, 17), levels: []);
      await store.load();
      expect(store.reading, isEmpty);
      expect(store.doneLessons, contains('a1-l1'));
    });
  });
}
