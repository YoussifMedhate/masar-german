import 'dart:convert';
import 'dart:math';

/// One section of a mock exam, timed the way the real Goethe exam times it.
class ExamSection {
  const ExamSection({
    required this.id,
    required this.title,
    required this.minutes,
    required this.questions,
  });

  final String id;
  final String title;
  final int minutes;
  final int questions;

  Duration get limit => Duration(minutes: minutes);
}

/// The three mocks, one per level. The section lengths are the official Goethe
/// ones, read from goethe.de:
/// - A1 (goethe.de/ins/de/de/prf/prf/gzsd1/inf.html): Lesen 25, Schreiben 20,
///   Hören 20, Sprechen 15.
/// - A2 (goethe.de/ins/de/de/prf/prf/gzsd2/wi2.html): Lesen about 30,
///   Schreiben about 30, Hören about 30, Sprechen 15.
/// - B1 (goethe.de/ins/de/prf/prf/gzb1/inf.html): Lesen 65, Schreiben 60,
///   Hören 40, Sprechen about 15.
/// The sections are asked in the order those pages list them. The number of
/// items is ours: the app does not have the official item sheets, so each
/// section asks a question roughly every two minutes of its official time.
class ExamPlan {
  const ExamPlan({required this.levelCode, required this.sections});

  final String levelCode;
  final List<ExamSection> sections;

  static const _a1 = [
    ('lesen', 'القراءة', 25),
    ('schreiben', 'الكتابة', 20),
    ('hoeren', 'السمع', 20),
    ('sprechen', 'الكلام', 15),
  ];
  static const _a2 = [
    ('lesen', 'القراءة', 30),
    ('schreiben', 'الكتابة', 30),
    ('hoeren', 'السمع', 30),
    ('sprechen', 'الكلام', 15),
  ];
  static const _b1 = [
    ('lesen', 'القراءة', 65),
    ('schreiben', 'الكتابة', 60),
    ('hoeren', 'السمع', 40),
    ('sprechen', 'الكلام', 15),
  ];

  /// 60 of 100 is the Goethe pass mark, and it is the rule the level exam in
  /// this app already uses.
  static const passShare = 0.6;

  static ExamPlan forLevel(String code) {
    final rows = switch (code.toUpperCase()) {
      'A2' => _a2,
      'B1' => _b1,
      _ => _a1,
    };
    return ExamPlan(
      levelCode: code.toUpperCase(),
      sections: [
        for (final row in rows)
          ExamSection(
            id: row.$1,
            title: row.$2,
            minutes: row.$3,
            questions: max(4, (row.$3 * 0.6).round()),
          ),
      ],
    );
  }

  int get totalQuestions =>
      sections.fold(0, (sum, section) => sum + section.questions);

  Duration get writtenTime => Duration(
    minutes: sections
        .where((section) => section.id != 'sprechen')
        .fold(0, (sum, section) => sum + section.minutes),
  );
}

/// A running attempt. Everything the timer needs is a stored timestamp, so the
/// clock keeps counting while the app is in the background, and an attempt that
/// was killed comes back with the time it really has left.
class ExamAttempt {
  ExamAttempt({
    required this.levelCode,
    required this.sectionIndex,
    required this.sectionStartedAt,
    Map<String, int>? answers,
    Map<String, List<int>>? scores,
  }) : answers = answers ?? {},
       scores = scores ?? {};

  factory ExamAttempt.start(ExamPlan plan, DateTime now) => ExamAttempt(
    levelCode: plan.levelCode,
    sectionIndex: 0,
    sectionStartedAt: now,
  );

  factory ExamAttempt.fromJson(Map<String, Object?> json) => ExamAttempt(
    levelCode: '${json['level']}',
    sectionIndex: (json['section'] as num?)?.toInt() ?? 0,
    sectionStartedAt:
        DateTime.tryParse('${json['started']}') ?? DateTime(2000),
    answers: {
      for (final entry in (json['answers'] as Map<String, Object?>? ?? {})
          .entries)
        if (entry.value is num) entry.key: (entry.value as num).toInt(),
    },
    scores: {
      for (final entry in (json['scores'] as Map<String, Object?>? ?? {})
          .entries)
        if (entry.value is List && (entry.value as List).length == 2)
          entry.key: [
            ((entry.value as List)[0] as num).toInt(),
            ((entry.value as List)[1] as num).toInt(),
          ],
    },
  );

  final String levelCode;
  int sectionIndex;
  DateTime sectionStartedAt;

  /// Question index (within its section) to the option he picked.
  final Map<String, int> answers;

  /// Section id to [right, asked], written when a section closes.
  final Map<String, List<int>> scores;

  Map<String, Object?> toJson() => {
    'level': levelCode,
    'section': sectionIndex,
    'started': sectionStartedAt.toIso8601String(),
    'answers': answers,
    'scores': scores,
  };

  /// Time left in the current section, worked out from the stored start.
  Duration remaining(ExamPlan plan, DateTime now) {
    final section = plan.sections[sectionIndex.clamp(0, plan.sections.length - 1)];
    final left = sectionStartedAt.add(section.limit).difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  bool get isFinished => sectionIndex >= ExamPlan.forLevel(levelCode).sections.length;

  int get right => scores.values.fold(0, (sum, score) => sum + score[0]);

  int get asked => scores.values.fold(0, (sum, score) => sum + score[1]);

  double get share => asked == 0 ? 0 : right / asked;

  bool get passed => share >= ExamPlan.passShare;

  String encode() => jsonEncode(toJson());
}
