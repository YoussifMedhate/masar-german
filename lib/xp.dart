import 'dart:math' as math;

/// Experience: what work pays, and what the levels need.
///
/// XP comes only from work. Opening the app, time in it, and streaks of opens
/// pay nothing, and a wrong answer never takes XP away.
class Xp {
  const Xp._();

  /// A correct answer in a practice or review exercise.
  static const answer = 2;

  /// Finishing a lesson.
  static const lesson = 10;

  /// Submitting a graded text and scoring at least the pass mark.
  static const reading = 10;

  /// Saving a checkpoint or a mock exam that has answers in it.
  static const checkpoint = 25;

  /// Total XP needed to *enter* each level, so each step costs more than the
  /// one before it. Index 0 is level 1, which everyone starts in.
  static const thresholds = [
    0,
    100,
    250,
    450,
    700,
    1000,
    1400,
    1900,
    2500,
    3200,
    4000,
    5000,
  ];

  /// The level a total of [total] XP reaches, counting from 1.
  static int levelFor(int total) {
    var level = 1;
    for (var i = 0; i < thresholds.length; i++) {
      if (total >= thresholds[i]) level = i + 1;
    }
    return level;
  }

  /// The XP the next level needs, or null at the top level.
  static int? nextThreshold(int total) {
    for (final threshold in thresholds) {
      if (total < threshold) return threshold;
    }
    return null;
  }

  /// How far through the current level [total] is, 0 to 1.
  static double progress(int total) {
    final level = levelFor(total);
    final start = thresholds[level - 1];
    final next = nextThreshold(total);
    if (next == null) return 1;
    return ((total - start) / (next - start)).clamp(0, 1);
  }

  /// The line the screens print under the number, so XP is never unexplained.
  static String get rule =>
      'XP من الشغل بس: $answer لكل إجابة صح، $lesson لحصة خلصتها، '
      '$reading لنص قراية أو سمع عدّيته بـ60%، $checkpoint لامتحان أو تشيك بوينت '
      'حليته. الغلط ما بينقصش، وفتح التطبيق لوحده ما بيديش XP.';

  /// «المستوى الجاي بعد 45 XP» or the top-level line.
  static String nextLine(int total) {
    final next = nextThreshold(total);
    if (next == null) return 'وصلت لآخر مستوى في مسار.';
    final left = math.max(0, next - total);
    return 'المستوى الجاي بعد $left XP';
  }
}
