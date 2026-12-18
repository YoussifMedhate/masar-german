import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'design.dart';
import 'model.dart';

/// A word to be tested, with the lesson it came from.
class Target {
  const Target(this.lesson, this.word);

  final Lesson? lesson;
  final Word word;
}

class Question {
  const Question({
    required this.target,
    required this.germanFirst,
    required this.options,
    required this.answer,
  });

  final Target target;
  final bool germanFirst;
  final List<String> options;
  final int answer;

  Word get word => target.word;

  String get prompt => germanFirst ? word.de : word.ar;

  String get correct => germanFirst ? word.ar : word.de;

  bool get optionsGerman => !germanFirst;
}

/// Builds a recall check: questions drawn at random from [targets], German to
/// meaning or meaning to German at random, with three random distractors from
/// [pool]. Pass a seeded [random] to make a test reproducible; the app passes
/// a fresh one so no two checks ask the same questions in the same order.
List<Question> buildQuestions({
  required List<Target> targets,
  required List<Word> pool,
  int max = 5,
  Random? random,
}) {
  final rng = random ?? Random(0);
  final shuffled = [...targets]..shuffle(rng);
  final questions = <Question>[];
  final asked = <String>{};
  for (final target in shuffled) {
    if (questions.length >= max) break;
    final word = target.word;
    if (!asked.add(word.de)) continue;
    final germanFirst = rng.nextBool();
    final correct = germanFirst ? word.ar : word.de;
    final seen = <String>{correct};
    final distractors = <String>[];
    for (final other in pool) {
      final text = germanFirst ? other.ar : other.de;
      if (seen.add(text)) distractors.add(text);
    }
    distractors.shuffle(rng);
    final options = [...distractors.take(3), correct]..shuffle(rng);
    questions.add(
      Question(
        target: target,
        germanFirst: germanFirst,
        options: options,
        answer: options.indexOf(correct),
      ),
    );
  }
  return questions;
}

class QuizRunner extends StatefulWidget {
  const QuizRunner({
    required this.questions,
    required this.onDone,
    this.doneLabel = 'خلصت',
    this.summaryExtra,
    super.key,
  });

  final List<Question> questions;
  final void Function(List<Question> right, List<Question> missed) onDone;
  final String doneLabel;

  /// Extra content for the result screen, such as a weak-lesson breakdown.
  final Widget Function(List<Question> right, List<Question> missed)?
  summaryExtra;

  @override
  State<QuizRunner> createState() => _QuizRunnerState();
}

class _QuizRunnerState extends State<QuizRunner> {
  int index = 0;
  int? picked;
  bool finished = false;
  final right = <Question>[];
  final missed = <Question>[];

  List<Question> get questions => widget.questions;

  void _pick(int value) {
    if (picked != null) return;
    setState(() {
      picked = value;
      final question = questions[index];
      if (value == question.answer) {
        right.add(question);
      } else {
        missed.add(question);
      }
    });
  }

  void _next() {
    if (index + 1 >= questions.length) {
      setState(() => finished = true);
      return;
    }
    setState(() {
      index += 1;
      picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) {
      return const PageList(
        children: [
          EmptyPanel(
            'مفيش أسئلة هنا',
            'ارجع للدروس، والكلمات اللي هتحفظها هي اللي هتتسأل عليها.',
            icon: Icons.quiz_outlined,
          ),
        ],
      );
    }
    if (finished) return _summary(context);
    final m = context.c;
    final question = questions[index];
    return PageList(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'سؤال ${index + 1} من ${questions.length}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: m.muted,
                ),
              ),
            ),
            Num(
              '${right.length} صح',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: m.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Bar((index + (picked == null ? 0 : 1)) / questions.length, height: 6),
        const SizedBox(height: 18),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
          child: Column(
            children: [
              Text(
                question.germanFirst
                    ? 'إيه معنى الكلمة دي؟'
                    : 'إيه الكلمة الألمانية اللي معناها كده؟',
                style: TextStyle(fontSize: 12.5, color: m.muted),
              ),
              const SizedBox(height: 10),
              Directionality(
                textDirection: question.germanFirst
                    ? TextDirection.ltr
                    : TextDirection.rtl,
                child: Text(
                  question.prompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: question.germanFirst ? 26 : 22,
                    height: 1.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < question.options.length; i++) ...[
          _OptionTile(
            label: question.options[i],
            german: question.optionsGerman,
            state: picked == null
                ? OptionState.idle
                : i == question.answer
                ? OptionState.correct
                : i == picked
                ? OptionState.wrong
                : OptionState.idle,
            onTap: () => _pick(i),
          ),
          const SizedBox(height: 8),
        ],
        if (picked != null) ...[
          const SizedBox(height: 6),
          _Feedback(question: question, right: picked == question.answer),
          const SizedBox(height: 14),
          MasarButton(
            index + 1 >= questions.length ? 'شوف النتيجة' : 'التالي',
            icon: Icons.arrow_back_rounded,
            expand: true,
            onPressed: _next,
          ),
        ],
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final m = context.c;
    final total = questions.length;
    return PageList(
      children: [
        const SizedBox(height: 6),
        PageHeader(
          'خلصت الاختبار',
          line: right.length == total
              ? 'كله صح. الكلمات دي هترجعلك بعد يوم.'
              : 'اللي غلطت فيه هيرجعلك قريب، مش بعد يوم.',
          eyebrow: '${right.length} من $total صح',
        ),
        const SizedBox(height: 12),
        Bar(total == 0 ? 0 : right.length / total, height: 8),
        const SizedBox(height: 18),
        if (missed.isNotEmpty) ...[
          SectionHead(
            'الكلمات اللي محتاجة مراجعة',
            caption: counted(missed.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة'),
          ),
          const SizedBox(height: 10),
          for (final question in missed) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        question.word.de,
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      question.word.ar,
                      style: TextStyle(fontSize: 12.5, color: m.muted),
                    ),
                  ),
                  SpeakButton(question.word.de, size: 16),
                ],
              ),
            ),
            if ((question.word.ipa ?? '').isNotEmpty) ...[
              const SizedBox(height: 2),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IpaLine(question.word.ipa),
              ),
            ],
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 12),
        ],
        if (widget.summaryExtra != null) ...[
          widget.summaryExtra!(right, missed),
          const SizedBox(height: 12),
        ],
        MasarButton(
          widget.doneLabel,
          icon: Icons.check_rounded,
          expand: true,
          onPressed: () => widget.onDone(right, missed),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

enum OptionState { idle, correct, wrong }

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.german,
    required this.state,
    required this.onTap,
  });

  final String label;
  final bool german;
  final OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final Color bg;
    final Color border;
    final Color fg;
    switch (state) {
      case OptionState.idle:
        bg = m.card;
        border = m.border;
        fg = m.inkColor;
      case OptionState.correct:
        bg = m.doneBg;
        border = m.accent;
        fg = m.doneFg;
      case OptionState.wrong:
        bg = m.danger.withValues(alpha: 0.12);
        border = m.danger;
        fg = m.danger;
    }
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              if (state == OptionState.correct)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 17,
                    color: m.accent,
                  ),
                )
              else if (state == OptionState.wrong)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Icon(Icons.cancel_rounded, size: 17, color: m.danger),
                ),
              Expanded(
                child: Directionality(
                  textDirection: german ? TextDirection.ltr : TextDirection.rtl,
                  child: Text(
                    label,
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.question, required this.right});

  final Question question;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final word = question.word;
    return Panel(
      color: right ? m.doneBg : m.warnSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                right
                    ? Icons.check_circle_rounded
                    : Icons.error_outline_rounded,
                size: 18,
                color: right ? m.doneFg : m.warn,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MixedText(
                  right ? 'صح' : 'غلط — الصح: ${question.correct}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: right ? m.doneFg : m.warn,
                  ),
                ),
              ),
            ],
          ),
          if (word.example != null) ...[
            const SizedBox(height: 6),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                word.example!,
                textAlign: TextAlign.left,
                style: TextStyle(fontSize: 12.5, color: m.inkColor),
              ),
            ),
            if (word.exampleAr != null)
              Text(
                word.exampleAr!,
                style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
              ),
          ],
        ],
      ),
    );
  }
}
