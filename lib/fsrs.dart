import 'dart:math';

/// FSRS-5, the scheduler behind the review cards.
///
/// A card keeps two memory numbers: stability (how many days until it is about
/// to be forgotten) and difficulty (how hard this particular word is for him).
/// Each answer updates both, and the next review date comes from the stability
/// and the retention we aim for. That is why a word he keeps getting right
/// stretches out to weeks, and a word he forgets comes back tomorrow.
///
/// The formulas and the default weights are the published FSRS-5 ones
/// (open-spaced-repetition, ts-fsrs 4.7.0); nothing here is invented.
class Fsrs {
  const Fsrs({this.desiredRetention = 0.9, this.maximumInterval = 36500});

  /// How much of what he learned we want him to still remember at review time.
  final double desiredRetention;

  /// A ceiling so a very easy word cannot be scheduled years away.
  final int maximumInterval;

  /// The published default weights (19 of them, FSRS-5).
  static const List<double> defaultWeights = [
    0.40255, 1.18385, 3.173, 15.69105, 7.1949, 0.5345, 1.4604, 0.0046,
    1.54575, 0.1192, 1.01925, 1.9395, 0.11, 0.29605, 2.2698, 0.2315,
    2.9898, 0.51655, 0.6621,
  ];

  static const double decay = -0.5;
  static const double factor = 19 / 81;
  static const double minimumStability = 0.1;
  static const double minimumDifficulty = 1;
  static const double maximumDifficulty = 10;

  List<double> get _w => defaultWeights;

  static double _clamp(double value, double low, double high) =>
      value < low ? low : (value > high ? high : value);

  /// Stability after the very first answer.
  double initialStability(Grade grade) =>
      max(_w[grade.index], minimumStability);

  /// Difficulty after the very first answer.
  double initialDifficulty(Grade grade) =>
      _clamp(_w[4] - (grade.index - 3) * _w[5], minimumDifficulty, maximumDifficulty);

  /// How likely he still remembers it after [elapsedDays].
  double retrievability(double elapsedDays, double stability) {
    if (stability <= 0) return 0;
    final days = max(elapsedDays, 0.0);
    return pow(1 + factor * days / stability, decay).toDouble();
  }

  double nextDifficulty(double difficulty, Grade grade) {
    final delta = difficulty - _w[6] * (grade.index - 3);
    final reverted = _w[7] * initialDifficulty(Grade.easy) + (1 - _w[7]) * delta;
    return _clamp(reverted, minimumDifficulty, maximumDifficulty);
  }

  double nextStability({
    required double difficulty,
    required double stability,
    required double recall,
    required Grade grade,
  }) {
    if (grade == Grade.again) {
      return max(
        _w[11] *
            pow(difficulty, -_w[12]) *
            (pow(stability + 1, _w[13]) - 1) *
            exp((1 - recall) * _w[14]),
        minimumStability,
      );
    }
    final hardPenalty = grade == Grade.hard ? _w[15] : 1.0;
    final easyBonus = grade == Grade.easy ? _w[16] : 1.0;
    return max(
      stability *
          (1 +
              exp(_w[8]) *
                  (11 - difficulty) *
                  pow(stability, -_w[9]) *
                  (exp((1 - recall) * _w[10]) - 1) *
                  hardPenalty *
                  easyBonus),
      minimumStability,
    );
  }

  /// The number of days to wait before asking again.
  int intervalDays(double stability) {
    final raw = stability /
        factor *
        (pow(desiredRetention, 1 / decay) - 1);
    final days = raw.round();
    if (days < 1) return 1;
    if (days > maximumInterval) return maximumInterval;
    return days;
  }

  /// Applies one answer to a card and returns the card after it.
  FsrsCard answer(FsrsCard card, Grade grade, {required DateTime now}) {
    if (card.reviews == 0) {
      final stability = initialStability(grade);
      final difficulty = initialDifficulty(grade);
      return card.copyWith(
        stability: stability,
        difficulty: difficulty,
        reviews: 1,
        lapses: grade == Grade.again ? 1 : 0,
        lastReview: now,
        due: now.add(Duration(days: intervalDays(stability))),
        lastGrade: grade,
      );
    }
    final elapsed = now.difference(card.lastReview ?? now).inHours / 24;
    final recall = retrievability(elapsed <= 0 ? 0.01 : elapsed, card.stability);
    final stability = nextStability(
      difficulty: card.difficulty,
      stability: card.stability,
      recall: recall,
      grade: grade,
    );
    final difficulty = nextDifficulty(card.difficulty, grade);
    return card.copyWith(
      stability: stability,
      difficulty: difficulty,
      reviews: card.reviews + 1,
      lapses: card.lapses + (grade == Grade.again ? 1 : 0),
      lastReview: now,
      due: now.add(Duration(days: intervalDays(stability))),
      lastGrade: grade,
    );
  }
}

/// The four answers a card can get, in FSRS's own order (1 to 4).
enum Grade {
  again,
  hard,
  good,
  easy;

  /// The app only knows right and wrong, so a correct answer is "good" and a
  /// wrong one is "again". The two middle grades exist for later fine tuning.
  static Grade of({required bool correct}) => correct ? Grade.good : Grade.again;
}

/// One card's memory state. [stage] is kept for the screens that still speak in
/// stages; the schedule itself comes from [stability] and [difficulty].
class FsrsCard {
  const FsrsCard({
    required this.stability,
    required this.difficulty,
    required this.due,
    this.reviews = 0,
    this.lapses = 0,
    this.lastReview,
    this.lastGrade,
  });

  factory FsrsCard.fromJson(Map<String, Object?> json) => FsrsCard(
    stability: (json['s'] as num?)?.toDouble() ?? 0,
    difficulty: (json['d'] as num?)?.toDouble() ?? 0,
    due: DateTime.tryParse('${json['due']}') ?? DateTime(2000),
    reviews: (json['n'] as num?)?.toInt() ?? 0,
    lapses: (json['l'] as num?)?.toInt() ?? 0,
    lastReview: DateTime.tryParse('${json['last']}'),
  );

  final double stability;
  final double difficulty;
  final DateTime due;
  final int reviews;
  final int lapses;
  final DateTime? lastReview;
  final Grade? lastGrade;

  bool get isNew => reviews == 0;

  FsrsCard copyWith({
    double? stability,
    double? difficulty,
    DateTime? due,
    int? reviews,
    int? lapses,
    DateTime? lastReview,
    Grade? lastGrade,
  }) => FsrsCard(
    stability: stability ?? this.stability,
    difficulty: difficulty ?? this.difficulty,
    due: due ?? this.due,
    reviews: reviews ?? this.reviews,
    lapses: lapses ?? this.lapses,
    lastReview: lastReview ?? this.lastReview,
    lastGrade: lastGrade ?? this.lastGrade,
  );

  Map<String, Object?> toJson() => {
    's': stability,
    'd': difficulty,
    'due': due.toIso8601String(),
    'n': reviews,
    'l': lapses,
    if (lastReview != null) 'last': lastReview!.toIso8601String(),
  };
}
