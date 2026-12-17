import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../exam.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// One sitting of a mock exam: the sections in their real order, each with its
/// own countdown, answers locked when the time is up.
///
/// The clock is never a tick counter. Every second the page works the time left
/// out from the stored start of the section, so sending the app to the
/// background, or killing it outright, cannot buy extra minutes or lose the
/// attempt.
class MockExamPage extends StatefulWidget {
  const MockExamPage(this.store, this.level, {super.key});

  final Store store;
  final Level level;

  @override
  State<MockExamPage> createState() => _MockExamPageState();
}

class _MockExamPageState extends State<MockExamPage> {
  late final ExamPlan plan = ExamPlan.forLevel(widget.level.code);
  late ExamAttempt attempt;
  Timer? ticker;
  int questionIndex = 0;

  @override
  void initState() {
    super.initState();
    attempt = widget.store.examAttempt ?? ExamAttempt.start(plan, widget.store.now);
    widget.store.saveExam(attempt);
    ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  ExamSection get section =>
      plan.sections[attempt.sectionIndex.clamp(0, plan.sections.length - 1)];

  /// The questions of a section, the same on every resume because the seed is
  /// the level and the section, not the clock.
  List<Question> questionsFor(ExamSection section) {
    final index = plan.sections.indexOf(section);
    final rng = Random(widget.level.code.hashCode + index * 977);
    final words = widget.level.allWords.where((w) => w.ar.trim().isNotEmpty).toList();
    return buildQuestions(
      targets: [for (final word in words) Target(null, word)],
      pool: words,
      max: section.questions,
      random: rng,
    );
  }

  void _tick() {
    if (!mounted) return;
    final left = attempt.remaining(plan, widget.store.now);
    if (left == Duration.zero) {
      _closeSection();
      return;
    }
    setState(() {});
  }

  Future<void> _closeSection() async {
    final questions = questionsFor(section);
    var right = 0;
    var asked = 0;
    for (var i = 0; i < questions.length; i++) {
      final picked = attempt.answers['${attempt.sectionIndex}:$i'];
      asked++;
      if (picked != null && picked == questions[i].answer) right++;
    }
    attempt.scores[section.id] = [right, asked];
    attempt.sectionIndex += 1;
    attempt.sectionStartedAt = widget.store.now;
    questionIndex = 0;
    await widget.store.saveExam(attempt);
    if (mounted) setState(() {});
  }

  Future<void> _answer(int option) async {
    attempt.answers['${attempt.sectionIndex}:$questionIndex'] = option;
    await widget.store.saveExam(attempt);
    if (mounted) setState(() {});
  }

  Future<void> _next() async {
    final questions = questionsFor(section);
    if (questionIndex + 1 < questions.length) {
      setState(() => questionIndex += 1);
      return;
    }
    await _closeSection();
  }

  String _clock(Duration left) {
    final minutes = left.inMinutes.toString().padLeft(2, '0');
    final seconds = (left.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    if (attempt.sectionIndex >= plan.sections.length) return _result(context);
    final questions = questionsFor(section);
    final question = questions[questionIndex.clamp(0, questions.length - 1)];
    final left = attempt.remaining(plan, widget.store.now);
    final picked = attempt.answers['${attempt.sectionIndex}:$questionIndex'];
    final low = left.inSeconds <= 60;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'امتحان ${plan.levelCode} التجريبي · ${section.title}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: low ? m.warnSoft : m.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _clock(left),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: low ? m.warn : m.accentInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'الجزء ${attempt.sectionIndex + 1} من ${plan.sections.length} · '
            'سؤال ${questionIndex + 1} من ${questions.length} · '
            '${section.minutes} دقيقة للجزء ده',
            style: TextStyle(fontSize: 11.5, color: m.faint),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اختار المعنى',
                  style: TextStyle(fontSize: 12, color: m.muted),
                ),
                const SizedBox(height: 8),
                MixedText(
                  question.prompt,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < question.options.length; i++) ...[
            Panel(
              onTap: () => _answer(i),
              color: picked == i ? m.accentSoft : m.card,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      question.options[i],
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.6,
                        fontWeight: picked == i
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                  if (picked == i)
                    Icon(Icons.check_circle_rounded, size: 18, color: m.accentInk),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
          MasarButton(
            questionIndex + 1 >= questions.length
                ? 'خلص الجزء ده'
                : 'السؤال اللي بعده',
            icon: Icons.arrow_back_rounded,
            expand: true,
            onPressed: _next,
          ),
          const SizedBox(height: 10),
          Text(
            'الوقت بيقف لما الجزء يخلص، والإجابات بتتقفل لوحدها. لو خرجت من التطبيق ورجعت، الوقت بيكمل من مكانه.',
            style: TextStyle(fontSize: 11.5, height: 1.7, color: m.faint),
          ),
        ],
      ),
    );
  }

  Widget _result(BuildContext context) {
    final m = context.c;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'نتيجة الامتحان التجريبي',
            line: attempt.passed
                ? 'بالنتيجة دي هتعدّي: ${attempt.right} من ${attempt.asked}'
                : 'محتاج ${(ExamPlan.passShare * 100).round()}% على الأقل: ${attempt.right} من ${attempt.asked}',
            eyebrow: 'امتحان ${plan.levelCode}',
          ),
          const SizedBox(height: 12),
          for (final section in plan.sections) ...[
            Panel(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      section.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                  Num(
                    '${attempt.scores[section.id]?[0] ?? 0} / ${attempt.scores[section.id]?[1] ?? 0}',
                    style: TextStyle(fontSize: 13, color: m.accentInk),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          Text(
            'النجاح من ${(ExamPlan.passShare * 100).round()}%، وده نفس شرط امتحان المستوى في التطبيق.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 14),
          MasarButton(
            'خلصت — ارجع للمستوى',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () async {
              await widget.store.clearExam();
              if (context.mounted) Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
