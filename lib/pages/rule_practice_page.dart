import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../exercises.dart';
import '../grammar.dart';
import '../store.dart';

/// One rule's review session. Every answer here moves that rule's card and
/// nothing else, so the schedule on the grammar page is built from the items
/// that actually test the rule.
class RulePracticePage extends StatefulWidget {
  const RulePracticePage(
    this.store,
    this.rule, {
    required this.exercises,
    super.key,
  });

  final Store store;
  final String rule;
  final List<Exercise> exercises;

  @override
  State<RulePracticePage> createState() => _RulePracticePageState();
}

class _RulePracticePageState extends State<RulePracticePage> {
  final typed = TextEditingController();
  int index = 0;
  bool? correct;
  bool finished = false;
  int right = 0;

  @override
  void dispose() {
    typed.dispose();
    super.dispose();
  }

  Exercise get current => widget.exercises[index];

  Future<void> _check() async {
    if (correct != null) return;
    final ok = answerMatches(typed.text, current.answer);
    setState(() {
      correct = ok;
      if (ok) right++;
    });
    await widget.store.answerRule(widget.rule, correct: ok);
  }

  void _next() {
    if (index + 1 >= widget.exercises.length) {
      setState(() => finished = true);
      return;
    }
    setState(() {
      index++;
      correct = null;
      typed.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final card = RuleCard(
      rule: widget.rule,
      state: widget.store.grammar[widget.rule],
      now: widget.store.now,
    );

    if (finished) {
      return Scaffold(
        appBar: masarBar(),
        body: PageList(
          children: [
            PageHeader(
              'خلصت تمرين القاعدة',
              eyebrow: grammarRuleLabel(widget.rule),
              line: 'جاوبت $right من ${widget.exercises.length} صح',
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MixedText(
                    card.why,
                    style: TextStyle(fontSize: 12, height: 1.7, color: m.inkColor),
                  ),
                  const SizedBox(height: 6),
                  MixedText(
                    card.due
                        ? 'الكارت مستحق دلوقتي'
                        : 'الكارت رجع للمراجعة بعد ${counted(card.scheduledDays, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يومًا')}',
                    style: TextStyle(fontSize: 11.5, color: m.muted),
                  ),
                ],
              ),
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
          PageHeader(
            grammarRuleLabel(widget.rule),
            eyebrow: 'تمرين القاعدة · ${index + 1} من ${widget.exercises.length}',
            line: card.measured
                ? card.why
                : 'أول مرة تتسأل على القاعدة دي',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // What the item asks for, the same wording the lesson practice
                // uses: without it the plural item is just a word on screen.
                MixedText(
                  exercise.kind.instruction,
                  style: TextStyle(fontSize: 11.5, color: m.accentInk),
                ),
                const SizedBox(height: 4),
                MixedText(
                  exercise.prompt ?? exercise.answer,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.7,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 10),
                if (exercise.isChoice)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in exercise.options)
                        MasarButton(
                          option,
                          kind: ButtonKind.ghost,
                          small: true,
                          onPressed: () {
                            typed.text = option;
                            _check();
                          },
                        ),
                    ],
                  )
                else
                  TextField(
                    controller: typed,
                    enabled: correct == null,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      hintText: 'اكتب الإجابة',
                    ),
                    onSubmitted: (_) => _check(),
                  ),
                const SizedBox(height: 10),
                if (correct == null)
                  MasarButton(
                    'تحقق',
                    icon: Icons.check_rounded,
                    expand: true,
                    onPressed: _check,
                  )
                else ...[
                  MixedText(
                    correct! ? 'صح' : 'الإجابة: ${exercise.answer}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: correct! ? m.accentInk : m.warn,
                    ),
                  ),
                  const SizedBox(height: 8),
                  MasarButton(
                    index + 1 >= widget.exercises.length
                        ? 'خلص'
                        : 'اللي بعده',
                    icon: Icons.arrow_back_rounded,
                    expand: true,
                    onPressed: _next,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
