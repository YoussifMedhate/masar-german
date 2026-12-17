import 'exam.dart';
import 'model.dart';
import 'store.dart';

/// The CEFR progress passport: what the app has actually measured about his
/// German, unit by unit, and nothing else.
///
/// The rule this file exists to keep: a figure is only ever built from a
/// measurement the app really took — a saved unit checkpoint, answers he gave
/// in review, or a finished mock exam. A skill with no measurement is absent
/// here, and the page prints «لسه ما اتقاسش» for it. No zero, no estimate, no
/// average of one thing presented as another.

/// The four skills a unit can talk about, in the order the checkpoint asks them.
const passportSkills = ['hoeren', 'lesen', 'schreiben', 'sprechen'];

/// The skills the app can measure at all. Speaking is not one of them: the
/// speaking step of a checkpoint asks him to say a sentence and then rate his
/// own answer, and a self-rating is not a measurement.
const passportMeasuredSkills = ['hoeren', 'lesen', 'schreiben'];

String passportSkillLabel(String skill) => switch (skill) {
  'hoeren' => 'السمع',
  'lesen' => 'القراءة',
  'schreiben' => 'الكتابة',
  'sprechen' => 'الكلام',
  _ => skill,
};

/// Printed under speaking wherever it appears, so the missing figure is
/// explained instead of looking like a gap in the data.
const speakingWhy = 'مفيش حد بيسمعك في التطبيق، والتقييم الذاتي مش قياس';

/// The month names the passport prints, January first.
const _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

/// A date the way the passport writes it: 12 ديسمبر 2026.
String passportDate(DateTime at) =>
    '${at.day} ${_months[at.month - 1]} ${at.year}';

/// One measured figure, with what produced it and when.
class SkillEvidence {
  const SkillEvidence({
    required this.right,
    required this.asked,
    required this.source,
    this.at,
  });

  final int right;
  final int asked;

  /// The thing that produced the figure, printed under it on the page so the
  /// number can be traced back without trusting the screen.
  final String source;

  /// Null when the measurement has no single date, such as answers collected
  /// over many review sittings.
  final DateTime? at;

  int get share => asked == 0 ? 0 : (right * 100 / asked).round();
}

/// Everything measured for one unit, and nothing that was not.
class UnitEvidence {
  const UnitEvidence({
    required this.level,
    required this.unit,
    required this.lessonsDone,
    required this.lessonsTotal,
    required this.checkpoint,
    required this.review,
  });

  final Level level;
  final Unit unit;
  final int lessonsDone;
  final int lessonsTotal;

  /// Skill to its checkpoint figure. A skill is missing when the unit has no
  /// checkpoint, or the checkpoint asked nothing for it.
  final Map<String, SkillEvidence> checkpoint;

  /// Right and wrong answers across the unit's own words, from review.
  final SkillEvidence? review;

  bool get anyMeasured => checkpoint.isNotEmpty || review != null;

  int get measuredSkills =>
      passportMeasuredSkills.where(checkpoint.containsKey).length;
}

/// The last finished mock exam for a level, split by the sections that carry a
/// score. Speaking is left out on purpose: the exam does not score it either.
class ExamEvidence {
  const ExamEvidence({
    required this.sections,
    required this.right,
    required this.asked,
    required this.passed,
    required this.at,
  });

  final Map<String, SkillEvidence> sections;
  final int right;
  final int asked;
  final bool passed;
  final DateTime at;
}

/// The unit's own saved checkpoint, newest one wins, because the store keeps
/// only the last result per unit.
UnitEvidence unitEvidence(Store store, Level level, Unit unit) {
  final lessons = level.lessonsOf(unit);
  final result = store.checkpointOf(level.code, unit);
  final checkpoint = <String, SkillEvidence>{};
  if (result != null) {
    for (final skill in passportMeasuredSkills) {
      final asked = result.totalOf(skill);
      if (asked <= 0) continue;
      checkpoint[skill] = SkillEvidence(
        right: result.rightOf(skill),
        asked: asked,
        source: 'شيك بوينت الوحدة',
        at: result.at,
      );
    }
  }

  var right = 0;
  var wrong = 0;
  for (final lesson in lessons) {
    for (final word in lesson.words) {
      final state = store.words[Store.wordKey(word)];
      if (state == null) continue;
      right += state.right;
      wrong += state.wrong;
    }
  }

  return UnitEvidence(
    level: level,
    unit: unit,
    lessonsDone: store.doneCount(lessons),
    lessonsTotal: lessons.length,
    checkpoint: checkpoint,
    review: right + wrong == 0
        ? null
        : SkillEvidence(
            right: right,
            asked: right + wrong,
            source: 'إجابات مراجعة كلمات الوحدة',
          ),
  );
}

/// Every unit of a level, in teaching order.
List<UnitEvidence> levelEvidence(Store store, Level level) => [
  for (final unit in level.units) unitEvidence(store, level, unit),
];

/// The last finished mock exam for this level, or null when he has not sat one.
ExamEvidence? examEvidence(Store store, Level level) {
  final attempt = store.examAttempt;
  if (attempt == null || attempt.levelCode != level.code) return null;
  if (!attempt.isFinished) return null;
  final plan = ExamPlan.forLevel(level.code);
  final sections = <String, SkillEvidence>{};
  for (final section in plan.scoredSections) {
    final score = attempt.scores[section.id];
    if (score == null || score.length != 2 || score[1] <= 0) continue;
    sections[section.id] = SkillEvidence(
      right: score[0],
      asked: score[1],
      source: 'امتحان ${level.code} التجريبي — ${section.title}',
      at: attempt.sectionStartedAt,
    );
  }
  if (sections.isEmpty) return null;
  return ExamEvidence(
    sections: sections,
    right: attempt.right,
    asked: attempt.asked,
    passed: attempt.passed,
    at: attempt.sectionStartedAt,
  );
}

/// A whole passport: every level, its units, and its last exam.
class Passport {
  Passport(this.levels, this.units, this.exams);

  factory Passport.of(Store store) {
    final units = <UnitEvidence>[];
    final exams = <String, ExamEvidence>{};
    for (final level in store.levels) {
      units.addAll(levelEvidence(store, level));
      final exam = examEvidence(store, level);
      if (exam != null) exams[level.code] = exam;
    }
    return Passport(store.levels, units, exams);
  }

  final List<Level> levels;
  final List<UnitEvidence> units;
  final Map<String, ExamEvidence> exams;

  int get unitCount => units.length;

  /// Units with at least one figure behind them.
  int get measuredUnits => units.where((unit) => unit.anyMeasured).length;

  /// Saved checkpoints across all units.
  int get checkpoints => units.where((unit) => unit.checkpoint.isNotEmpty).length;

  /// Skill rows that carry a real figure, across all units.
  int get measuredRows => units.fold(
    0,
    (sum, unit) => sum + unit.checkpoint.length + (unit.review == null ? 0 : 1),
  );

  List<UnitEvidence> of(Level level) => [
    for (final unit in units)
      if (unit.level.code == level.code) unit,
  ];
}
