import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/fsrs.dart';

/// FSRS is the scheduler now, so its numbers have to behave like FSRS and not
/// like a hand-rolled ladder: grades spread out, successes stretch the interval,
/// a lapse pulls it back in.
void main() {
  const fsrs = Fsrs();
  final now = DateTime(2026, 12, 17, 20);

  FsrsCard fresh() => FsrsCard(
    stability: 0,
    difficulty: 0,
    due: now,
    reviews: 0,
  );

  test('the first answer sets stability in the published order', () {
    final again = fsrs.answer(fresh(), Grade.again, now: now);
    final hard = fsrs.answer(fresh(), Grade.hard, now: now);
    final good = fsrs.answer(fresh(), Grade.good, now: now);
    final easy = fsrs.answer(fresh(), Grade.easy, now: now);
    expect(again.stability, lessThan(hard.stability));
    expect(hard.stability, lessThan(good.stability));
    expect(good.stability, lessThan(easy.stability));
    // The published first weights, so a change in the table is visible here.
    expect(good.stability, closeTo(3.173, 1e-9));
    expect(easy.stability, closeTo(15.69105, 1e-9));
  });

  test('difficulty rises when he forgets and falls when it is easy', () {
    final start = fsrs.answer(fresh(), Grade.good, now: now);
    final forgot = fsrs.answer(start, Grade.again, now: now.add(const Duration(days: 3)));
    final easy = fsrs.answer(start, Grade.easy, now: now.add(const Duration(days: 3)));
    expect(forgot.difficulty, greaterThan(start.difficulty));
    expect(easy.difficulty, lessThan(start.difficulty));
    expect(forgot.difficulty, lessThanOrEqualTo(Fsrs.maximumDifficulty));
    expect(easy.difficulty, greaterThanOrEqualTo(Fsrs.minimumDifficulty));
  });

  test('a word he keeps getting right stretches out to weeks', () {
    var card = fsrs.answer(fresh(), Grade.good, now: now);
    final gaps = <int>[];
    var day = now;
    for (var i = 0; i < 5; i++) {
      final gap = card.due.difference(day).inDays;
      gaps.add(gap);
      day = card.due;
      card = fsrs.answer(card, Grade.good, now: day);
    }
    expect(gaps.first, greaterThanOrEqualTo(1));
    for (var i = 1; i < gaps.length; i++) {
      expect(gaps[i], greaterThan(gaps[i - 1]), reason: 'gaps: $gaps');
    }
    // By the fifth review he is weeks out, not days.
    expect(gaps.last, greaterThan(14), reason: 'gaps: $gaps');
  });

  test('a lapse pulls the card back to days', () {
    var card = fsrs.answer(fresh(), Grade.good, now: now);
    for (var i = 0; i < 4; i++) {
      card = fsrs.answer(card, Grade.good, now: card.due);
    }
    final longGap = card.due.difference(card.lastReview!).inDays;
    final lapsed = fsrs.answer(card, Grade.again, now: card.due);
    final shortGap = lapsed.due.difference(card.due).inDays;
    expect(lapsed.lapses, 1);
    expect(shortGap, lessThan(longGap));
    expect(shortGap, lessThanOrEqualTo(5));
  });

  test('retrievability is 0.9 at the scheduled interval', () {
    final card = fsrs.answer(fresh(), Grade.good, now: now);
    final elapsed = card.due.difference(now).inDays.toDouble();
    expect(fsrs.retrievability(elapsed, card.stability), closeTo(0.9, 0.02));
    expect(fsrs.retrievability(0, card.stability), closeTo(1, 0.001));
    expect(
      fsrs.retrievability(elapsed * 3, card.stability),
      lessThan(0.8),
    );
  });

  test('an interval is never shorter than a day or longer than the ceiling', () {
    expect(fsrs.intervalDays(0.01), 1);
    expect(const Fsrs(maximumInterval: 30).intervalDays(10000), 30);
  });

  test('a card survives a round trip through the progress file', () {
    final card = fsrs.answer(fresh(), Grade.good, now: now);
    final back = FsrsCard.fromJson(card.toJson());
    expect(back.stability, card.stability);
    expect(back.difficulty, card.difficulty);
    expect(back.due, card.due);
    expect(back.reviews, 1);
    expect(back.lastReview, card.lastReview);
  });
}
