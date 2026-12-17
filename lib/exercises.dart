import 'dart:math';

import 'model.dart';

/// What a production exercise asks for. Recognition (pick the meaning) is the
/// old recall check; these ask him to produce the German himself.
enum ExerciseKind {
  meaning('اكتب الكلمة بالألماني'),
  article('اختار الأداة الصح'),
  plural('اكتب الجمع'),
  conjugate('صرّف الفعل'),
  order('رتّب الجملة'),
  cloze('كمّل الفراغ'),
  dictation('اكتب اللي سمعته');

  const ExerciseKind(this.instruction);

  final String instruction;
}

/// One production task built from a word and its optional content fields.
class Exercise {
  const Exercise({
    required this.kind,
    required this.word,
    required this.answer,
    this.prompt,
    this.promptIsGerman = false,
    this.options = const [],
    this.tiles = const [],
    this.spoken,
  });

  final ExerciseKind kind;
  final Word word;

  /// What the learner sees: the Arabic meaning, the sentence with a gap, or
  /// the infinitive to conjugate.
  final String? prompt;
  final bool promptIsGerman;

  /// The expected answer, compared after [normalizeAnswer].
  final String answer;

  /// Fixed choices for [ExerciseKind.article].
  final List<String> options;

  /// Shuffled words for [ExerciseKind.order].
  final List<String> tiles;

  /// The German to speak for [ExerciseKind.dictation].
  final String? spoken;

  bool get isChoice => kind == ExerciseKind.article;
  bool get isOrdering => kind == ExerciseKind.order;
  bool get needsTyping => !isChoice && !isOrdering;
}

/// Letters that are easy to type differently on a phone keyboard still count.
String normalizeAnswer(String value) => value
    .toLowerCase()
    .replaceAll('ä', 'ae')
    .replaceAll('ö', 'oe')
    .replaceAll('ü', 'ue')
    .replaceAll('ß', 'ss')
    .replaceAll(RegExp(r'[.,!?;:„“"’' "'" r'()]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

bool answerMatches(String typed, String expected) =>
    normalizeAnswer(typed) == normalizeAnswer(expected);

/// Builds up to [max] production exercises for a lesson, drawn from its words.
/// Each word gives whichever exercise its own data supports: nouns give an
/// article and a plural, verbs give a conjugation, a word with an example gives
/// a gap and a sentence to order, and every word gives a meaning-to-German
/// prompt. [max] keeps a session short enough to finish.
List<Exercise> buildPractice(
  Lesson lesson, {
  Random? random,
  int max = 10,
}) {
  final rng = random ?? Random();
  final exercises = <Exercise>[];
  final words = [...lesson.words]..shuffle(rng);

  List<Exercise> forWord(Word word) {
    final out = <Exercise>[];

    // der / die / das, for nouns with an article.
    final article = _articleOf(word.de);
    if (word.wordType == 'noun' && article != null) {
      out.add(
        Exercise(
          kind: ExerciseKind.article,
          word: word,
          prompt: word.ar,
          answer: article,
          options: const ['der', 'die', 'das'],
        ),
      );
    }

    // The plural, when the pack has one.
    if (word.plural != null && word.plural!.isNotEmpty) {
      out.add(
        Exercise(
          kind: ExerciseKind.plural,
          word: word,
          prompt: '${word.de} — ${word.ar}',
          answer: word.plural!,
        ),
      );
    }

    // A verb form from its paradigm.
    final verb = word.verb;
    if (verb != null && (verb.present3 ?? '').isNotEmpty) {
      out.add(
        Exercise(
          kind: ExerciseKind.conjugate,
          word: word,
          prompt: '${word.de} — ${word.ar} (er / sie / es)',
          answer: verb.present3!,
        ),
      );
    }

    // A gap in the example sentence, and the same sentence to reorder.
    final example = word.example;
    if (example != null && example.isNotEmpty) {
      final gap = _cloze(example, word.de);
      if (gap != null) {
        out.add(
          Exercise(
            kind: ExerciseKind.cloze,
            word: word,
            prompt: gap.$1,
            promptIsGerman: true,
            answer: gap.$2,
          ),
        );
      }
      final tiles = _tilesOf(example);
      if (tiles.length >= 3 && tiles.length <= 9) {
        out.add(
          Exercise(
            kind: ExerciseKind.order,
            word: word,
            prompt: word.ar,
            answer: example,
            tiles: tiles,
          ),
        );
      }
      out.add(
        Exercise(
          kind: ExerciseKind.dictation,
          word: word,
          prompt: null,
          answer: example,
          spoken: example,
        ),
      );
    }

    // Always: produce the German from the Arabic.
    out.add(
      Exercise(
        kind: ExerciseKind.meaning,
        word: word,
        prompt: word.ar,
        answer: word.de,
      ),
    );
    return out;
  }

  for (final word in words) {
    if (exercises.length >= max) break;
    final candidates = forWord(word);
    if (candidates.isEmpty) continue;
    exercises.add(candidates[rng.nextInt(candidates.length)]);
  }
  return exercises;
}

String? _articleOf(String german) {
  for (final article in const ['der ', 'die ', 'das ']) {
    if (german.toLowerCase().startsWith(article)) return article.trim();
  }
  return null;
}

/// "Der Tisch ist groß." with `der Tisch` blanked out, plus the missing text.
(String, String)? _cloze(String sentence, String german) {
  final head = german.split(RegExp(r'\s+')).first.toLowerCase();
  final words = sentence.split(RegExp(r'\s+'));
  for (var i = 0; i < words.length; i++) {
    final clean = words[i]
        .toLowerCase()
        .replaceAll(RegExp(r'[.,!?;:„“"]'), '');
    if (clean == head || clean == german.toLowerCase()) {
      final missing = words[i].replaceAll(RegExp(r'[.,!?;:„“"]'), '');
      final blanked = [...words]..[i] = '…${words[i].substring(missing.length)}';
      return (blanked.join(' '), missing);
    }
  }
  return null;
}

List<String> _tilesOf(String sentence) => [
  for (final word in sentence.split(RegExp(r'\s+')))
    if (word.isNotEmpty) word,
];
