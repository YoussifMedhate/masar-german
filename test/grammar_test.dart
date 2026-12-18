import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/exercises.dart';
import 'package:masar_german/grammar.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// Grammar spaced repetition: one card per rule, scheduled by the same FSRS
/// scheduler the words use, fed only by answers on that rule's items.
void main() {
  final a1 = levelA1;

  Store fresh() => Store(
    MemoryStorage(),
    clock: () => DateTime(2026, 12, 17, 20),
    levels: [a1],
  );

  group('a rule that was never asked', () {
    test('is not due, carries no figure, and says so', () async {
      final store = fresh();
      await store.load();
      final cards = grammarCards(store);
      // Only rules the content can test are listed, and every listed rule has
      // an item behind it.
      expect(cards, isNotEmpty);
      expect(cards.length, lessThanOrEqualTo(grammarRuleIds.length));
      // The list is stable: asking twice never changes which rules appear.
      expect(
        grammarCards(store).map((card) => card.rule).toList(),
        cards.map((card) => card.rule).toList(),
      );
      for (final card in cards) {
        expect(ruleItems(store)[card.rule], isTrue);
        expect(
          rulePractice(a1.lessons, card.rule, max: 1, random: Random(0)),
          isNotEmpty,
        );
        expect(card.measured, isFalse);
        expect(card.due, isFalse);
        expect(card.answers, 0);
        expect(card.status, 'لسه ما اتقاسش');
        expect(card.why, contains('لسه ما اتسألتش'));
      }
      expect(dueGrammarCards(store), isEmpty);
    });
  });

  group('answers on a rule', () {
    test('move its card and no other', () async {
      final store = fresh();
      await store.load();
      await store.answerRule('plural', correct: true);
      await store.answerRule('plural', correct: false);

      final plural = RuleCard(
        rule: 'plural',
        state: store.grammar['plural'],
        now: store.now,
      );
      expect(plural.answers, 2);
      expect(plural.state!.right, 1);
      expect(plural.state!.wrong, 1);
      expect(plural.measured, isTrue);
      expect(plural.card!.reviews, 2);
      expect(plural.why, contains('جاوبت 1 صح و1 غلط'));

      for (final other in grammarCards(store)) {
        if (other.rule == 'plural') continue;
        expect(other.measured, isFalse);
      }
    });

    test('schedule the next review through FSRS, not a fixed gap', () async {
      final store = fresh();
      await store.load();
      await store.answerRule('article', correct: true);
      final first = store.grammar['article']!.card!;
      expect(first.reviews, 1);
      expect(first.due.isAfter(store.now), isTrue);

      // A right answer the day it comes back stretches the gap out.
      await store.answerRule('article', correct: true);
      final second = store.grammar['article']!.card!;
      expect(second.reviews, 2);
      expect(second.stability, greaterThan(first.stability));
      expect(second.due.isAfter(store.now), isTrue);
    });

    test('a miss brings the rule back sooner than a hit', () async {
      final wrong = fresh();
      await wrong.load();
      await wrong.answerRule('verb-forms', correct: false);
      final afterMiss = wrong.grammar['verb-forms']!.card!;

      final right = fresh();
      await right.load();
      await right.answerRule('verb-forms', correct: true);
      final afterHit = right.grammar['verb-forms']!.card!;

      expect(afterMiss.stability, lessThan(afterHit.stability));
      expect(
        afterMiss.due.isBefore(afterHit.due) ||
            afterMiss.due.isAtSameMomentAs(afterHit.due),
        isTrue,
      );
    });

    test('become due when the date arrives, and the card says why', () async {
      var clock = DateTime(2026, 12, 10, 20);
      final store = Store(
        MemoryStorage(),
        clock: () => clock,
        levels: [a1],
      );
      await store.load();
      await store.answerRule('plural', correct: true);
      final card = store.grammar['plural']!.card!;
      final dueAt = card.due;

      final before = RuleCard(rule: 'plural', state: store.grammar['plural'], now: dueAt.subtract(const Duration(days: 1)));
      expect(before.due, isFalse);

      final after = RuleCard(rule: 'plural', state: store.grammar['plural'], now: dueAt.add(const Duration(days: 2)));
      expect(after.due, isTrue);
      expect(after.overdueDays, 2);
      expect(after.why, contains('وفات على معادها يومين'));
      expect(after.status, 'مستحقة');
      clock = dueAt;
    });
  });

  group('which items feed which rule', () {
    test('the exercise kind decides, and word-only items feed nothing', () {
      final words = [
        for (final lesson in a1.lessons) ...lesson.words,
      ];
      final seen = <String>{};
      for (final word in words) {
        for (final exercise in buildPractice(
          a1.lessons.firstWhere((lesson) => lesson.words.contains(word)),
          random: Random(7),
          max: 40,
        )) {
          final rule = ruleOfExercise(exercise);
          if (rule != null) seen.add(rule);
        }
      }
      expect(seen, contains('article'));
      expect(seen, contains('plural'));
      expect(seen, contains('verb-forms'));

      // A meaning prompt is a word question, never a rule question.
      final meaning = buildPractice(a1.lessons.first, random: Random(1), max: 40)
          .firstWhere((exercise) => exercise.kind == ExerciseKind.meaning);
      expect(ruleOfExercise(meaning), isNull);
    });

    test('a rule session only asks that rule\'s items', () {
      final items = rulePractice(a1.lessons, 'plural', random: Random(3));
      expect(items, isNotEmpty);
      for (final item in items) {
        expect(ruleOfExercise(item), 'plural');
      }
    });
  });

  group('persistence', () {
    test('the cards survive a reload', () async {
      final storage = MemoryStorage();
      final first = Store(
        storage,
        clock: () => DateTime(2026, 12, 17, 20),
        levels: [a1],
      );
      await first.load();
      await first.answerRule('plural', correct: true);
      await first.answerRule('plural', correct: true);
      final before = first.grammar['plural']!;

      final second = Store(
        storage,
        clock: () => DateTime(2026, 12, 17, 20),
        levels: [a1],
      );
      await second.load();
      final after = second.grammar['plural'];
      expect(after, isNotNull);
      expect(after!.right, before.right);
      expect(after.wrong, before.wrong);
      expect(after.card!.stability, before.card!.stability);
      expect(after.card!.due, before.card!.due);
      expect(after.card!.reviews, before.card!.reviews);
    });

    test('an older progress file without grammar cards still loads', () async {
      final storage = MemoryStorage();
      final first = Store(
        storage,
        clock: () => DateTime(2026, 12, 17, 20),
        levels: [a1],
      );
      await first.load();
      await first.completeLesson(a1.lessons.first);
      // A file written before grammar cards existed has no 'grammar' key.
      final map = jsonDecode(first.exportJson()) as Map<String, Object?>;
      map.remove('grammar');
      final older = jsonEncode(map);
      final second = Store(
        storage,
        clock: () => DateTime(2026, 12, 17, 20),
        levels: [a1],
      );
      await second.load();
      await second.importJson(older);
      expect(second.isDone(a1.lessons.first.id), isTrue);
      expect(second.grammar, isEmpty);
    });
  });

  group('counted nouns', () {
    test('every count the scheduler can produce reads as Arabic counts it', () {
      String days(int n) => counted(
        n,
        one: 'يوم واحد',
        two: 'يومين',
        few: 'أيام',
        many: 'يومًا',
      );
      expect(days(0), '0 يومًا');
      expect(days(1), 'يوم واحد');
      expect(days(2), 'يومين');
      expect(days(3), '3 أيام');
      expect(days(4), '4 أيام');
      expect(days(10), '10 أيام');
      expect(days(11), '11 يومًا');
      expect(days(30), '30 يومًا');
    });

    test('a card three days late says three days', () async {
      final store = Store(
        MemoryStorage(),
        clock: () => DateTime(2026, 12, 10, 20),
        levels: [a1],
      );
      await store.load();
      await store.answerRule('plural', correct: true);
      final due = store.grammar['plural']!.card!.due;
      final late = RuleCard(
        rule: 'plural',
        state: store.grammar['plural'],
        now: due.add(const Duration(days: 3)),
      );
      expect(late.why, contains('وفات على معادها 3 أيام'));
    });
  });
}
