import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../exercises.dart';
import '../grammar.dart';
import '../model.dart';
import '../speech.dart';
import '../store.dart';

/// Production practice for one lesson: he types, orders and fills in German
/// instead of only recognising it. Every answer feeds the same review schedule
/// the recall check uses.
class PracticePage extends StatefulWidget {
  const PracticePage(this.store, this.lesson, {this.random, super.key});

  final Store store;
  final Lesson lesson;

  /// Only tests pass this, so the exercises stay reproducible.
  final Random? random;

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  late final List<Exercise> exercises = buildPractice(
    widget.lesson,
    random: widget.random ?? Random(),
  );
  final typed = TextEditingController();
  final ordered = <String>[];
  int index = 0;
  bool? correct;
  bool showModel = false;
  bool finished = false;
  int right = 0;

  @override
  void dispose() {
    typed.dispose();
    super.dispose();
  }

  Exercise get current => exercises[index];

  void _check() {
    if (correct != null) return;
    final answer = current.isOrdering ? ordered.join(' ') : typed.text;
    final ok = answerMatches(answer, current.answer);
    setState(() {
      correct = ok;
      if (ok) right++;
    });
  }

  Future<void> _next() async {
    final exercise = current;
    await widget.store.review(
      exercise.word,
      correct: correct ?? false,
    );
    await widget.store.bumpSkill(
      exercise.kind == ExerciseKind.dictation ? 'listening' : 'production',
    );
    // The rule this item tests gets the answer too, so a grammar card is
    // scheduled from the items that belong to it.
    final rule = ruleOfExercise(exercise);
    if (rule != null) {
      await widget.store.answerRule(rule, correct: correct ?? false);
    }
    if (!mounted) return;
    if (index + 1 >= exercises.length) {
      setState(() => finished = true);
      return;
    }
    setState(() {
      index++;
      correct = null;
      showModel = false;
      typed.clear();
      ordered.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    if (exercises.isEmpty) {
      return Scaffold(
        appBar: masarBar(),
        body: const PageList(
          children: [
            EmptyPanel(
              'مفيش تمرين هنا',
              'الدرس ده مفيهوش كلمات كفاية لتمرين إنتاج.',
              icon: Icons.edit_outlined,
            ),
          ],
        ),
      );
    }
    if (finished) {
      return Scaffold(
        appBar: masarBar(),
        body: PageList(
          children: [
            PageHeader(
              'خلصت تمرين الإنتاج',
              line: 'اللي غلطت فيه رجع لأول الجدول، واللي صح طلع مرحلة.',
              eyebrow: '$right من ${exercises.length} صح',
            ),
            const SizedBox(height: 12),
            Bar(exercises.isEmpty ? 0 : right / exercises.length, height: 8),
            const SizedBox(height: 18),
            MasarButton(
              'خلصت — ارجع للدرس',
              icon: Icons.check_rounded,
              expand: true,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      );
    }
    final exercise = current;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'تمرين ${index + 1} من ${exercises.length}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: m.muted,
                  ),
                ),
              ),
              Num(
                '$right صح',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: m.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Bar((index + (correct == null ? 0 : 1)) / exercises.length, height: 6),
          const SizedBox(height: 16),
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              children: [
                Text(
                  exercise.kind.instruction,
                  style: TextStyle(fontSize: 12.5, color: m.muted),
                ),
                const SizedBox(height: 10),
                if (exercise.prompt != null)
                  Directionality(
                    textDirection: exercise.promptIsGerman
                        ? TextDirection.ltr
                        : TextDirection.rtl,
                    child: Text(
                      exercise.prompt!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: exercise.promptIsGerman ? 17 : 22,
                        height: 1.5,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                if (exercise.kind == ExerciseKind.dictation) ...[
                  const SizedBox(height: 8),
                  MasarButton(
                    'اسمع تاني',
                    icon: Icons.volume_up_rounded,
                    expand: false,
                    onPressed: () async {
                      final spoke = await Speech.say(exercise.spoken ?? '');
                      if (!spoke && context.mounted) {
                        toast(context, 'مفيش صوت ألماني على الجهاز ده.');
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (exercise.isChoice)
            for (final option in exercise.options) ...[
              _Tile(
                label: option,
                german: true,
                state: correct == null
                    ? OptionState.idle
                    : answerMatches(option, exercise.answer)
                    ? OptionState.correct
                    : answerMatches(option, typed.text)
                    ? OptionState.wrong
                    : OptionState.idle,
                onTap: () {
                  if (correct != null) return;
                  typed.text = option;
                  _check();
                },
              ),
              const SizedBox(height: 8),
            ],
          if (exercise.isOrdering) ...[
            Panel(
              padding: const EdgeInsets.all(12),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final word in ordered)
                      ActionChip(
                        label: Text(word),
                        onPressed: correct == null
                            ? () => setState(() => ordered.remove(word))
                            : null,
                      ),
                    if (ordered.isEmpty)
                      Text(
                        'دوس الكلمات بالترتيب',
                        style: TextStyle(fontSize: 12, color: m.faint),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final word in exercise.tiles)
                    if (!ordered.contains(word))
                      ActionChip(
                        label: Text(word),
                        onPressed: correct == null
                            ? () => setState(() => ordered.add(word))
                            : null,
                      ),
                ],
              ),
            ),
          ],
          if (exercise.needsTyping) ...[
            TextField(
              controller: typed,
              enabled: correct == null,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              autofocus: false,
              decoration: InputDecoration(
                hintText: exercise.kind == ExerciseKind.dictation
                    ? 'اكتب الجملة اللي سمعتها'
                    : 'اكتب بالألماني',
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _check(),
            ),
          ],
          const SizedBox(height: 12),
          if (correct == null)
            MasarButton(
              'تحقق',
              icon: Icons.check_rounded,
              expand: true,
              onPressed: _check,
            )
          else ...[
            Panel(
              color: correct! ? m.doneBg : m.warnSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MixedText(
                    correct! ? 'صح' : 'غلط — الصح: ${exercise.answer}',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: correct! ? m.doneFg : m.warn,
                    ),
                  ),
                  if (exercise.word.details.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    for (final detail in exercise.word.details)
                      MixedText(
                        detail,
                        style: TextStyle(fontSize: 12, color: m.muted),
                      ),
                  ],
                  if ((exercise.word.example ?? '').isNotEmpty) ...[
                    const SizedBox(height: 10),
                    if (showModel) ...[
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          exercise.word.example!,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                      ),
                      if ((exercise.word.exampleAr ?? '').isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          exercise.word.exampleAr!,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.6,
                            color: m.muted,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        'واحدة من إجابات كتير — مش لازم تكتب نفس الجملة.',
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.6,
                          color: m.faint,
                        ),
                      ),
                    ] else
                      TextButton.icon(
                        onPressed: () => setState(() => showModel = true),
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('شوف إجابة نموذجية'),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            MasarButton(
              index + 1 >= exercises.length ? 'شوف النتيجة' : 'التالي',
              icon: Icons.arrow_back_rounded,
              expand: true,
              onPressed: _next,
            ),
          ],
        ],
      ),
    );
  }
}

enum OptionState { idle, correct, wrong }

class _Tile extends StatelessWidget {
  const _Tile({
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
      ),
    );
  }
}
