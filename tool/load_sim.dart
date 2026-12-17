// ignore_for_file: avoid_print
import 'package:masar_german/fsrs.dart';

/// What the review load looks like when a pile of new cards enters the
/// schedule, at a few different daily caps.
void main() {
  const fsrs = Fsrs();
  final start = DateTime(2026, 12, 18, 20);
  for (final cap in [10, 15, 25, 40, 2440]) {
    final cards = <FsrsCard>[];
    var added = 0;
    final answeredPerDay = <int>[];
    for (var day = 0; day < 7; day++) {
      final today = start.add(Duration(days: day));
      var answered = 0;
      for (var i = 0; i < cards.length; i++) {
        if (cards[i].due.isAfter(today)) continue;
        cards[i] = fsrs.answer(cards[i], Grade.good, now: today);
        answered++;
      }
      for (var n = 0; n < cap && added < 2440; n++) {
        cards.add(
          fsrs.answer(
            FsrsCard(stability: 0, difficulty: 0, due: today, reviews: 0),
            Grade.good,
            now: today,
          ),
        );
        added++;
      }
      answeredPerDay.add(answered);
    }
    print(
      'cap ${cap == 2440 ? "no cap" : "$cap/day"}: '
      'cards learned in the first week ${cards.length}, '
      'reviews answered each day $answeredPerDay',
    );
  }
}
