import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../grammar.dart';
import '../store.dart';
import 'rule_practice_page.dart';

/// Grammar spaced repetition: one card per rule, with the reason it is due on
/// the card itself. A rule he has never answered says so instead of showing a
/// date, and a rule with no items behind it says that too.
class GrammarPage extends StatelessWidget {
  const GrammarPage(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final cards = grammarCards(store);
    final due = dueGrammarCards(store);
    final measured = cards.where((card) => card.measured).length;

    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'قواعد للمراجعة',
            eyebrow: due.isEmpty
                ? 'مفيش قاعدة مستحقة'
                : counted(
                    due.length,
                    one: 'قاعدة واحدة مستحقة',
                    two: 'قاعدتين مستحقين',
                    few: 'قواعد مستحقة',
                    many: 'قاعدة مستحقة',
                  ),
            line: 'كل قاعدة ليها كارت لوحدها، بيتجدول من إجاباتك على تمارينها',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: MixedText(
                        'قواعد فيها إجابات مسجلة',
                        style: TextStyle(fontSize: 12.5, color: m.inkColor),
                      ),
                    ),
                    Num(
                      '$measured / ${cards.length}',
                      style: TextStyle(fontSize: 13, color: m.accentInk),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                MixedText(
                  'القاعدة اللي مالهاش إجابات مش بتتحسب متأخرة، ومش بتاخد رقم من '
                  'غير ما تتسأل.',
                  style: TextStyle(fontSize: 11, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final card in cards) ...[
            _RulePanel(store: store, card: card),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _RulePanel extends StatelessWidget {
  const _RulePanel({required this.store, required this.card});

  final Store store;
  final RuleCard card;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final items = rulePractice(store.lessons, card.rule, max: 10);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: MixedText(
                  card.label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
              Pill(
                card.status,
                tone: !card.measured
                    ? Tone.plain
                    : card.due
                    ? Tone.assess
                    : Tone.done,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Why this card is where it is: the recorded counts, the last answer,
          // the gap the scheduler set, and how far past it he is.
          MixedText(
            card.why,
            style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            MixedText(
              'مفيش تمارين على القاعدة دي في المحتوى اللي عندك دلوقتي.',
              style: TextStyle(fontSize: 11, color: m.muted),
            )
          else
            MasarButton(
              card.due ? 'راجع القاعدة (${counted(items.length, one: 'تمرين واحد', two: 'تمرينين', few: 'تمارين', many: 'تمرينًا')})' : 'تمرين على القاعدة',
              icon: Icons.rule_outlined,
              kind: ButtonKind.ghost,
              small: true,
              expand: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => RulePracticePage(
                    store,
                    card.rule,
                    exercises: items,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
