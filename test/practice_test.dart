import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/exercises.dart';
import 'package:masar_german/pages/practice_page.dart';
import 'package:masar_german/store.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  test('practice draws production exercises from the lesson words', () {
    final lesson = levelA1.lessons.firstWhere(
      (lesson) => lesson.words.where((w) => w.plural != null).length >= 4,
    );
    final exercises = buildPractice(lesson, random: Random(1), max: 10);

    expect(exercises, isNotEmpty);
    expect(exercises.length, lessThanOrEqualTo(10));
    for (final exercise in exercises) {
      expect(lesson.words.contains(exercise.word), isTrue);
      expect(exercise.answer.trim(), isNotEmpty);
      switch (exercise.kind) {
        case ExerciseKind.article:
          expect(const ['der', 'die', 'das'], contains(exercise.answer));
          expect(exercise.word.wordType, 'noun');
        case ExerciseKind.plural:
          expect(exercise.answer, exercise.word.plural);
        case ExerciseKind.conjugate:
          expect(exercise.answer, exercise.word.verb!.present3);
        case ExerciseKind.cloze:
          expect(exercise.prompt, contains('…'));
        case ExerciseKind.order:
          expect(exercise.tiles.length, greaterThanOrEqualTo(3));
        case ExerciseKind.dictation:
          expect(exercise.spoken, exercise.word.example);
        case ExerciseKind.meaning:
          expect(exercise.answer, exercise.word.de);
      }
    }
    final kinds = {for (final exercise in exercises) exercise.kind};
    expect(kinds.length, greaterThan(1),
        reason: 'a session mixes exercise types');
  });

  test('every lesson can produce a practice session', () {
    for (final lesson in levelA1.lessons) {
      final exercises = buildPractice(lesson, random: Random(2), max: 8);
      expect(exercises, isNotEmpty, reason: lesson.id);
    }
  });

  test('answer matching tolerates case, umlaut spelling and punctuation', () {
    expect(answerMatches('Der Tisch', 'der Tisch'), isTrue);
    expect(answerMatches('fuer', 'für'), isTrue);
    expect(answerMatches('Danke!', 'danke'), isTrue);
    expect(answerMatches('Tische', 'die Tische'), isFalse);
    expect(answerMatches('  ich   bin  ', 'ich bin'), isTrue);
  });

  testWidgets('the practice page asks, checks and closes the session', (
    tester,
  ) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final lesson = levelA1.lessons[2];
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: masarTheme(Brightness.light),
        home: PracticePage(store, lesson, random: Random(3)),
      ),
    );
    await tester.pumpAndSettle();

    final exercises = buildPractice(lesson, random: Random(3));
    final first = exercises.first;
    expect(find.text(first.kind.instruction), findsOneWidget);

    if (first.isChoice) {
      await tester.tap(find.text(first.answer).first);
    } else if (first.isOrdering) {
      for (final tile in first.tiles) {
        await tester.tap(find.text(tile).first);
        await tester.pumpAndSettle();
      }
    } else {
      await tester.enterText(find.byType(TextField), first.answer);
    }
    await tester.pumpAndSettle();
    await tester.tap(find.text('تحقق'));
    await tester.pumpAndSettle();

    expect(find.textContaining('صح'), findsWidgets);
    expect(store.trackedWords, 0, reason: 'nothing is recorded before التالي');

    await tester.tap(find.text(first.answer.isEmpty ? 'التالي' : 'التالي'));
    await tester.pumpAndSettle();
    expect(store.trackedWords, 1, reason: 'the answer reached the schedule');
    expect(store.words[Store.wordKey(first.word)]!.right, 1);
  });
}
