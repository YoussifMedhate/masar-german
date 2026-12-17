import 'dart:convert';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'helpers.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/pages/level_check_page.dart';
import 'package:masar_german/pages/recall_page.dart';
import 'package:masar_german/pages/review_page.dart';
import 'package:masar_german/quiz.dart';
import 'package:masar_german/store.dart';

/// Proofs for the five learning-loop fixes of v1.4.0.
void main() {
  final clock = DateTime(2026, 12, 17, 20);
  final first = levelA1.lessons[0];

  Store fresh({String? seed}) =>
      Store(MemoryStorage(seed), clock: () => clock, levels: [levelA1]);

  Set<String> askedWords(List<Question> questions) =>
      {for (final question in questions) question.word.de};

  // MixedText wraps its value, so exact text matching misses Arabic headings.
  Finder mixed(String value) => find.byWidgetPredicate(
        (widget) => widget is MixedText && widget.value == value,
      );

  test('1. the lesson check draws from every word, not the first five', () {
    final targets = [for (final word in first.words) Target(first, word)];
    expect(first.words.length, greaterThan(8), reason: 'lesson is longer than one check');

    final firstFive = {for (final word in first.words.take(5)) word.de};
    final asked = <Set<String>>{};
    for (var seed = 0; seed < 20; seed++) {
      asked.add(askedWords(buildQuestions(
        targets: targets,
        pool: levelA1.allWords,
        max: RecallPage.maxQuestions,
        random: Random(seed),
      )));
    }

    // The check moves around: no single fixed five.
    expect(asked.length, greaterThan(1));
    // And it reaches past the first five words of the lesson.
    expect(asked.any((set) => set.difference(firstFive).isNotEmpty), isTrue);
    // Every question comes from the lesson itself.
    final lessonWords = {for (final word in first.words) word.de};
    for (final set in asked) {
      expect(set.difference(lessonWords), isEmpty);
      expect(set.length, RecallPage.maxQuestions);
    }
  });

  test('2. only asked-and-correct words enter the schedule; the rest stay new',
      () async {
    final store = fresh();
    await store.load();
    final right = [first.words[0], first.words[2]];
    final wrong = [first.words[1]];
    await store.completeLesson(first, correct: right, missed: wrong);

    expect(store.words.keys.toSet(), {
      for (final word in [...right, ...wrong]) Store.wordKey(word),
    });
    final neverAsked = first.words[3];
    expect(store.words.containsKey(Store.wordKey(neverAsked)), isFalse);
    expect(
      store.newWordsOf(first).map((word) => word.de),
      contains(neverAsked.de),
    );
    // The lesson is still finished: finishing and learning words are separate.
    expect(store.isDone(first.id), isTrue);
  });

  testWidgets(
      '3. the review page never shows the word or its meaning before he answers',
      (tester) async {
    final store = fresh();
    await store.load();
    await store.completeLesson(first, missed: first.words.take(3));
    final due = store.dueQueue(store.lessons);
    expect(due.length, 3);

    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: Scaffold(body: ReviewPage(store)),
      ),
    );
    await tester.pumpAndSettle();

    for (final entry in due) {
      expect(find.text(entry.word.de), findsNothing,
          reason: 'the German word must be hidden before the session');
      expect(find.text(entry.word.ar), findsNothing,
          reason: 'the Arabic meaning must be hidden before the session');
    }
    expect(find.text('ابدأ المراجعة'), findsOneWidget);
  });

  test('3b. a session asks every due word, not the first twelve', () async {
    final longest = levelA1.lessons
        .reduce((a, b) => b.words.length > a.words.length ? b : a);
    final unique = {for (final word in longest.words) Store.wordKey(word)};
    expect(unique.length, greaterThan(12),
        reason: 'a long lesson is where the old twelve-word cap showed');

    final store = fresh();
    await store.load();
    await store.completeLesson(longest, missed: longest.words);

    expect(store.dueQueue(levelA1.lessons).length, unique.length);
    expect(store.dueCount(levelA1.lessons), unique.length);
  });

  test('4. the level check draws from the whole level and varies each run', () {
    final runs = <Set<String>>{};
    var deepestLesson = 0;
    for (var seed = 0; seed < 8; seed++) {
      final questions = LevelCheckPage.buildCheck(levelA1, random: Random(seed));
      expect(questions.length, LevelCheckPage.maxQuestions);
      runs.add(askedWords(questions));
      for (final question in questions) {
        final number = question.target.lesson!.number;
        if (number > deepestLesson) deepestLesson = number;
      }
    }
    expect(runs.length, greaterThan(1), reason: 'questions vary between runs');
    expect(deepestLesson, greaterThan(12),
        reason: 'it is not stuck on the first twelve lessons');
  });

  testWidgets('4b. the level check records misses and names the weak lessons',
      (tester) async {
    final store = fresh();
    await store.load();
    const seed = 11;
    final questions = LevelCheckPage.buildCheck(levelA1, random: Random(seed));

    // A phone-sized viewport: the default 800x600 test window is too short for
    // a question, four options and the feedback panel at once.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: LevelCheckPage(store, levelA1, random: Random(seed)),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> scrollTo(Finder finder) async {
      for (var i = 0; i < 15 && finder.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -300));
        await tester.pumpAndSettle();
      }
      expect(finder, findsWidgets);
    }

    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      final wrong = question.options.firstWhere((o) => o != question.correct);
      await scrollTo(find.text(wrong));
      await tester.tap(find.text(wrong).first);
      await tester.pumpAndSettle();
      final next = find.text(
        i + 1 < questions.length ? 'التالي' : 'شوف النتيجة',
      );
      await scrollTo(next);
      await tester.tap(next.first);
      await tester.pumpAndSettle();
    }

    // The result page is a lazy list, so scroll it into view first.
    for (var i = 0; i < 12 && mixed('نقاط الضعف').evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    expect(mixed('نقاط الضعف'), findsOneWidget);
    for (var i = 0;
        i < 12 && find.text('خلصت — ارجع للمستوى').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('خلصت — ارجع للمستوى'));
    await tester.pumpAndSettle();

    for (final question in questions) {
      final state = store.words[Store.wordKey(question.word)];
      expect(state, isNotNull, reason: 'a missed word enters the schedule');
      expect(state!.wrong, greaterThan(0));
      expect(state.due.isAfter(clock), isTrue, reason: 'it comes back soon');
    }
  });

  test('5. the same word in two lessons is one card with one schedule', () async {
    final word = levelA1.allWords.firstWhere((candidate) {
      final holders = levelA1.lessons.where((lesson) => lesson.words.any(
            (other) => other.de == candidate.de && other.ar == candidate.ar,
          ));
      return holders.length > 1;
    });
    final holders = levelA1.lessons
        .where((lesson) => lesson.words.any(
              (other) => other.de == word.de && other.ar == word.ar,
            ))
        .toList();
    expect(holders.length, greaterThan(1));

    final store = fresh();
    await store.load();
    await store.completeLesson(holders[0], correct: [word]);
    final cardsAfterFirst = store.words.length;
    await store.completeLesson(holders[1], correct: [word]);

    expect(store.words.length, cardsAfterFirst,
        reason: 'the second lesson must not create a second card');
    expect(store.trackedWords, 1, reason: 'one word, one card');
    expect(store.words[Store.wordKey(word)]!.right, 2);
  });

  test('6. weak words are the ones he got wrong, worst first', () async {
    final store = fresh();
    await store.load();
    final first = levelA1.lessons[0].words[0];
    final second = levelA1.lessons[0].words[1];
    final untouched = levelA1.lessons[0].words[2];
    await store.review(first, correct: false);
    await store.review(first, correct: false);
    await store.review(second, correct: false);

    final weak = store.weakWords();
    expect(weak.length, 2);
    expect(weak.first.word.de, first.de);
    expect(weak.first.state.wrong, 2);
    expect(weak.map((entry) => entry.word.de), isNot(contains(untouched.de)));
  });

  test('5c. one spelling, two words: sein and ihr do not share a card', () async {
    final groups = <String, List<Word>>{};
    for (final word in levelA1.allWords) {
      groups.putIfAbsent(word.de, () => []).add(word);
    }
    final splits = groups.entries
        .where((entry) => entry.value.map((word) => word.ar).toSet().length > 1)
        .toList();
    expect(splits, isNotEmpty);
    expect(splits.map((entry) => entry.key), contains('sein'));
    expect(splits.map((entry) => entry.key), contains('ihr'));

    for (final entry in splits) {
      final keys = {for (final word in entry.value) Store.wordKey(word)};
      expect(keys.length, entry.value.map((word) => word.ar).toSet().length,
          reason: '${entry.key} needs one card per meaning, not per spelling');
    }

    // Reviewing the verb sein must not move the possessive sein.
    final sein = groups['sein']!;
    final verb = sein.firstWhere((word) => word.ar.contains('يكون'));
    final possessive = sein.firstWhere((word) => word.ar != verb.ar);
    final store = fresh();
    await store.load();
    await store.review(verb, correct: true);
    expect(store.words.containsKey(Store.wordKey(verb)), isTrue);
    expect(store.words.containsKey(Store.wordKey(possessive)), isFalse);
    expect(store.trackedWords, 1);
  });

  test('5b. version 1 progress migrates onto the word identity', () async {
    final word = first.words.first;
    final legacy = jsonEncode({
      'v': 1,
      'appearance': 'system',
      'activeLevel': 'A1',
      'done': [first.id],
      'days': ['2026-12-17'],
      'words': {
        '${first.id}|${word.de}': {
          'stage': 2,
          'due': '2026-12-20T20:00:00.000',
          'right': 2,
          'wrong': 0,
        },
      },
    });
    final store = fresh(seed: legacy);
    await store.load();

    final state = store.words[Store.wordKey(word)];
    expect(state, isNotNull);
    expect(state!.stage, 2);
    expect(state.due, DateTime(2026, 12, 20, 20));
    expect(store.isDone(first.id), isTrue);
  });
}
