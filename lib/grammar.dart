import 'dart:math';

import 'design.dart';
import 'exercises.dart';
import 'model.dart';
import 'fsrs.dart';
import 'store.dart';

/// Grammar spaced repetition: one card per rule, scheduled from his answers on
/// that rule's items.
///
/// A grammar card is not a word card. The rule is the thing he has to hold, and
/// the evidence is every answer he gave on an item that tests it: the article
/// exercise for «الأداة», the plural exercise for «الجمع», the conjugation
/// exercise for «تصريف الأفعال», and the gap exercises on words that carry a
/// preposition or an adjective for the other two.
///
/// Nothing here invents a schedule: the card goes through the same FSRS-5
/// scheduler the words use, and every figure on the screen comes from the
/// answers actually recorded against that rule.

/// The rules the app can grade today. The ids match the pattern ids the mistake
/// log already uses, so a miss and a card point at the same rule.
const grammarRuleIds = [
  'article',
  'plural',
  'verb-forms',
  'preposition-case',
  'adjective-ending',
];

String grammarRuleLabel(String id) => switch (id) {
  'article' => 'الأداة (der / die / das)',
  'plural' => 'الجمع',
  'verb-forms' => 'تصريف الأفعال',
  'preposition-case' => 'حروف الجر والحالة اللي بعدها',
  'adjective-ending' => 'نهاية الصفة',
  _ => id,
};

/// The rule an exercise actually tests. Null for items that test a word rather
/// than a rule, so they never land on a grammar card.
String? ruleOfExercise(Exercise exercise) => switch (exercise.kind) {
  ExerciseKind.article => 'article',
  ExerciseKind.plural => 'plural',
  ExerciseKind.conjugate => 'verb-forms',
  ExerciseKind.cloze =>
    (exercise.word.preposition ?? '').isNotEmpty
        ? 'preposition-case'
        : (exercise.word.wordType ?? '') == 'adjective'
        ? 'adjective-ending'
        : null,
  _ => null,
};


/// One rule, with whatever the app has recorded about it.
class RuleCard {
  RuleCard({
    required this.rule,
    required this.state,
    required this.now,
  });

  final String rule;
  final GrammarState? state;
  final DateTime now;

  String get label => grammarRuleLabel(rule);

  int get answers => state == null ? 0 : state!.right + state!.wrong;

  bool get measured => answers > 0;

  FsrsCard? get card => state?.card;

  bool get due {
    final card = this.card;
    if (card == null || !measured) return false;
    return !card.due.isAfter(now);
  }

  /// How many whole days past its due date the card is; 0 when it is not due.
  int get overdueDays {
    final card = this.card;
    if (card == null || !due) return 0;
    return now.difference(card.due).inDays;
  }

  /// The gap the schedule set after the last answer, in days.
  int get scheduledDays {
    final card = this.card;
    final last = card?.lastReview;
    if (card == null || last == null) return 0;
    return card.due.difference(last).inDays;
  }

  /// Why the card is where it is. Every clause is a recorded fact, so the line
  /// can be read back against the answers: counts, the last date, the gap the
  /// scheduler set, and how far past it he is.
  String get why {
    final state = this.state;
    final card = this.card;
    if (state == null || card == null || !measured) {
      return 'لسه ما اتسألتش على القاعدة دي، فمفيش معاد ليها';
    }
    final parts = <String>[
      'جاوبت ${state.right} صح و${state.wrong} غلط',
      if (card.lastReview != null) 'آخر إجابة ${arabicDate(card.lastReview!)}',
      if (card.reviews > 1) 'الجدولة حطت ${counted(scheduledDays, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يومًا')} بين المراجعتين',
      if (due && overdueDays > 0) 'وفات على معادها ${counted(overdueDays, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يومًا')}',
    ];
    return parts.join(' · ');
  }

  /// What the card wants now, in one word for the header pill.
  String get status => !measured
      ? 'لسه ما اتقاسش'
      : due
      ? 'مستحقة'
      : 'مش مستحقة';
}

/// Which rules have items in the content, worked out once per store.
///
/// The probe runs the real exercise builder with a fixed seed, so the answer is
/// the same on every run and matches what a session would actually contain —
/// asking the builder with a random seed made a rule appear and vanish between
/// runs. Cached because building practice for every lesson is not something a
/// page should do on each frame.
final _ruleItems = Expando<Map<String, bool>>('grammarRuleItems');

Map<String, bool> ruleItems(Store store) => _ruleItems[store] ??= {
  for (final rule in grammarRuleIds)
    rule: rulePractice(store.lessons, rule, max: 1, random: Random(0)).isNotEmpty,
};

/// Every rule the content can actually test, in the practice engine's order.
///
/// A rule with no items behind it is left out entirely rather than shown with a
/// dead button: the page only lists rules he can be asked about, and a rule that
/// appears always has a session to open.
List<RuleCard> grammarCards(Store store) {
  final available = ruleItems(store);
  return [
    for (final rule in grammarRuleIds)
      if (available[rule] ?? false)
        RuleCard(rule: rule, state: store.grammar[rule], now: store.now),
  ];
}

/// The due cards, most overdue first, then the ones never asked.
List<RuleCard> dueGrammarCards(Store store) {
  final cards = grammarCards(store);
  final due = [
    for (final card in cards)
      if (card.due) card,
  ];
  due.sort((a, b) => b.overdueDays.compareTo(a.overdueDays));
  return due;
}

/// The items that test [rule], drawn from every lesson he has. A rule session
/// asks only about its own rule, so the card's schedule moves on the answers
/// that actually belong to it.
List<Exercise> rulePractice(
  Iterable<Lesson> lessons,
  String rule, {
  Random? random,
  int max = 10,
}) {
  final rng = random ?? Random();
  final out = <Exercise>[];
  final seen = <String>{};
  for (final lesson in lessons) {
    // Every exercise the lesson can produce, then filter: a small cap per
    // lesson would drop the only item a sparse rule has.
    for (final exercise in buildPractice(lesson, random: rng, max: 1000)) {
      if (ruleOfExercise(exercise) != rule) continue;
      final key = '${exercise.kind}|${exercise.prompt}|${exercise.answer}';
      if (!seen.add(key)) continue;
      out.add(exercise);
      if (out.length >= max) return out;
    }
  }
  return out;
}
