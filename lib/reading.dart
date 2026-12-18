import 'dart:convert';

import 'package:flutter/services.dart';

/// One comprehension question: the question, its choices, and why the right
/// answer is the right one — read off the text, so the feedback teaches instead
/// of only scoring.
class ReadingQuestion {
  const ReadingQuestion({
    required this.question,
    required this.options,
    required this.answer,
    required this.why,
  });

  factory ReadingQuestion.fromJson(Map<String, Object?> json) => ReadingQuestion(
    question: '${json['q']}',
    options: [
      for (final option in (json['options'] as List<Object?>? ?? const []))
        '$option',
    ],
    answer: (json['answer'] as num?)?.toInt() ?? 0,
    why: '${json['why']}',
  );

  final String question;
  final List<String> options;
  final int answer;
  final String why;
}

/// A graded text: reading or listening, at the level it belongs to.
class ReadingText {
  const ReadingText({
    required this.id,
    required this.kind,
    required this.title,
    required this.titleDe,
    required this.lines,
    required this.questions,
  });

  factory ReadingText.fromJson(Map<String, Object?> json) => ReadingText(
    id: '${json['id']}',
    kind: '${json['kind']}',
    title: '${json['title']}',
    titleDe: '${json['titleDe']}',
    lines: [
      for (final line in (json['lines'] as List<Object?>? ?? const []))
        '$line',
    ],
    questions: [
      for (final question in (json['questions'] as List<Object?>? ?? const []))
        ReadingQuestion.fromJson(question as Map<String, Object?>),
    ],
  );

  final String id;

  /// 'lesen' or 'hoeren'.
  final String kind;
  final String title;
  final String titleDe;
  final List<String> lines;
  final List<ReadingQuestion> questions;

  bool get isListening => kind == 'hoeren';

  String get kindLabel => isListening ? 'سمع' : 'قراية';

  String get text => lines.join(' ');

  /// The level this text belongs to, from its id (a1-lesen-1 → A1).
  String get levelCode => id.split('-').first.toUpperCase();
}

/// Loaded once per run: the texts are bundled content, they do not change.
Map<String, List<ReadingText>>? _loaded;

Future<Map<String, List<ReadingText>>> readingTexts() async =>
    _loaded ??= await loadReadingTexts();

/// Every text of every level, keyed by level code.
Future<Map<String, List<ReadingText>>> loadReadingTexts() async {
  try {
    final raw = await rootBundle.loadString('assets/content/reading.json');
    final data = jsonDecode(raw) as Map<String, Object?>;
    return {
      for (final entry in data.entries)
        entry.key.toUpperCase(): [
          for (final text in (entry.value as List<Object?>))
            ReadingText.fromJson(text as Map<String, Object?>),
        ],
    };
  } catch (_) {
    return const {};
  }
}

/// How one attempt went. Kept so the list can show what he has already done
/// without asking him to remember it.
class ReadingResult {
  const ReadingResult({
    required this.correct,
    required this.total,
    required this.at,
  });

  factory ReadingResult.fromJson(Map<String, Object?> json) => ReadingResult(
    correct: (json['correct'] as num?)?.toInt() ?? 0,
    total: (json['total'] as num?)?.toInt() ?? 0,
    at: DateTime.fromMillisecondsSinceEpoch(
      (json['at'] as num?)?.toInt() ?? 0,
    ),
  );

  final int correct;
  final int total;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'correct': correct,
    'total': total,
    'at': at.millisecondsSinceEpoch,
  };

  bool get passed => total > 0 && correct / total >= readingPassMark;

  String get label => '$correct من $total';
}

/// Goethe passes a level's paper at 60%, which is the rule this app scores by.
const readingPassMark = 0.6;

/// The one sentence the score card prints so the mark is never a bare number.
const readingPassRule =
    'النجاح في Goethe من 60% في الورقة، والرقم ده بيتقاس على أسئلة النص ده.';
