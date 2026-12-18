import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../exam.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';
import '../voice.dart';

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

  /// The speaking section's own tools: record, listen back, and tick off what
  /// he meant to say. None of it is scored.
  /// Built on the first record tap, not in build: the recorder's constructor
  /// talks to a plugin that does not exist in a widget test.
  VoiceRecorder? voice;
  bool recording = false;
  bool hasClip = false;
  final Set<int> selfCheck = {};

  /// Self-assessment for the speaking part. It is never added to the score.
  static const _selfCheckItems = [
    'قلت كل النقاط المطلوبة',
    'استخدمت قواعد المستوى اللي درستها',
    'اتكلمت من غير ما أقرأ من ورقة',
    'مليت الوقت من غير صمت طويل',
  ];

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
    voice?.dispose();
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
    if (!section.scored) {
      // Speaking closes when he has recorded and listened back. No score is
      // written for it at all, so it cannot reach the total.
      attempt.sectionIndex += 1;
      attempt.sectionStartedAt = widget.store.now;
      questionIndex = 0;
      await widget.store.saveExam(attempt);
      if (mounted) setState(() {});
      return;
    }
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

  /// The speaking section: record, listen back, tick off what he meant to say.
  /// Nothing on this screen produces a score.
  Widget _speaking(BuildContext context) {
    final m = context.c;
    final left = attempt.remaining(plan, widget.store.now);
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: m.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  _clock(left),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: m.accentInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Pill('مش بيتقيّم', tone: Tone.warn, dense: true),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'الجزء ${attempt.sectionIndex + 1} من ${plan.sections.length} · '
                  '${counted(section.minutes, one: 'دقيقة واحدة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')} للجزء ده',
                  style: TextStyle(fontSize: 11.5, color: m.faint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اتكلم في النقاط دي',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 6),
                for (final point in plan.speakingTasks)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(
                      '• $point',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.7,
                        color: m.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'سجّل نفسك واسمعها',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الكلام مش بيتقيّم في التطبيق، ومش بيدخل في المجموع. '
                  'الجزء ده بيتقفل لما تسجّل وتسمع نفسك.',
                  style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: MasarButton(
                        recording ? 'وقّف التسجيل' : 'سجّل',
                        icon: recording ? Icons.stop_rounded : Icons.mic_none,
                        kind: recording ? ButtonKind.danger : ButtonKind.ghost,
                        small: true,
                        expand: true,
                        onPressed: () async {
                          if (!recording) {
                            final recorder = voice ??= VoiceRecorder();
                            final started = await recorder.start();
                            if (mounted) setState(() => recording = started);
                            if (!started && context.mounted) {
                              toast(
                                context,
                                'مقدرناش نوصل للمايك. اسمح للتطبيق بالتسجيل.',
                              );
                            }
                            return;
                          }
                          final path = await voice?.stop();
                          if (mounted) {
                            setState(() {
                              recording = false;
                              hasClip = path != null;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MasarButton(
                        'اسمع نفسك',
                        icon: Icons.play_arrow_rounded,
                        small: true,
                        expand: true,
                        onPressed: () async {
                          if (!hasClip) {
                            if (context.mounted) {
                              toast(context, 'لسه مفيش تسجيل. سجّل الأول.');
                            }
                            return;
                          }
                          final played = await voice?.playLast() ?? false;
                          if (!played && context.mounted) {
                            toast(context, 'مفيش تسجيل يتسمع.');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          MasarButton(
            'خلصت الجزء',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () async {
              if (recording) {
                await voice?.stop();
                recording = false;
              }
              await _closeSection();
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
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
    if (!section.scored) return _speaking(context);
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
            '${counted(section.minutes, one: 'دقيقة واحدة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')} للجزء ده',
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
                  if (section.scored)
                    Num(
                      '${attempt.scores[section.id]?[0] ?? 0} / ${attempt.scores[section.id]?[1] ?? 0}',
                      style: TextStyle(fontSize: 13, color: m.accentInk),
                    )
                  else
                    Pill('مش بيتقيّم', tone: Tone.warn, dense: true),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 6),
          Text(
            'المجموع من الأقسام المتقيّمة — الكلام بره الدرجة. '
            'النجاح من ${(ExamPlan.passShare * 100).round()}%، وده نفس شرط امتحان المستوى في التطبيق.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قيّم كلامك بنفسك',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'ده رأيك في نفسك بس. مش داخل الدرجة، ومش بيتحسب في النتيجة.',
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < _selfCheckItems.length; i++)
                  InkWell(
                    onTap: () => setState(() {
                      if (!selfCheck.remove(i)) selfCheck.add(i);
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Icon(
                            selfCheck.contains(i)
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded,
                            size: 19,
                            color: selfCheck.contains(i) ? m.accent : m.faint,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selfCheckItems[i],
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.6,
                                color: m.inkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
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
