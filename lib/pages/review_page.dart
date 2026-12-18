import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../quiz.dart';
import '../grammar.dart';
import '../store.dart';
import 'grammar_page.dart';

class ReviewPage extends StatelessWidget {
  const ReviewPage(this.store, {this.random, super.key});

  final Store store;

  /// Only tests pass this, so the session's questions stay reproducible.
  final Random? random;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final dueAll = store.dueQueue(store.reviewLessons);
    final due = dueAll.length > store.sessionCap
        ? dueAll.take(store.sessionCap).toList()
        : dueAll;
    final fresh = store.newQueue(store.reviewLessons);
    final tracked = store.trackedWords;
    final next = store.nextDue(store.reviewLessons);
    return PageList(
      children: [
        const SizedBox(height: 4),
        PageHeader(
          'المراجعة',
          line: 'الكلمات بترجعلك قبل ما تنساها',
          eyebrow: dueAll.isEmpty
              ? 'مفيش حاجة مستحقة'
              : counted(
                  dueAll.length,
                  one: 'كلمة واحدة مستحقة',
                  two: 'كلمتين مستحقين',
                  few: 'كلمات مستحقة',
                  many: 'كلمة مستحقة',
                ),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: m.accentSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.style_outlined,
                      size: 21,
                      color: m.accentInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          due.isEmpty
                              ? 'كل حاجة في ميعادها'
                              : due.length == 1
                              ? 'عندك كلمة واحدة مستحقة النهاردة'
                              : due.length == 2
                              ? 'عندك كلمتين مستحقين النهاردة'
                              : 'عندك ${counted(due.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} مستحقة النهاردة',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          due.isEmpty
                              ? (tracked == 0
                                    ? 'خلص أول درس، وكلماته هتدخل الجدول.'
                                    : 'اللي جاي: ${next == null ? 'مفيش' : _when(next, store.now)}')
                              : 'كل إجابة بتحدد ميعاد الكلمة الجاي.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.7,
                            color: m.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (due.isNotEmpty) ...[
                const SizedBox(height: 14),
                MasarButton(
                  'ابدأ المراجعة',
                  icon: Icons.play_arrow_rounded,
                  expand: true,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReviewSessionPage(
                        store,
                        due,
                        random: random,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // Grammar cards sit beside the word queue: a rule comes back on its own
        // schedule, and the card carries the reason it is due.
        const SizedBox(height: 16),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.rule_outlined, size: 18, color: m.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'قواعد مستحقة',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                  MixedText(
                    dueGrammarCards(store).isEmpty
                        ? 'مفيش قاعدة مستحقة'
                        : counted(dueGrammarCards(store).length, one: 'قاعدة واحدة', two: 'قاعدتين', few: 'قواعد', many: 'قاعدة'),
                    style: TextStyle(fontSize: 12, color: m.muted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'كل قاعدة ليها كارت بيتجدول من إجاباتك على تمارينها، والكارت بيقول '
                'سبب استحقاقه.',
                style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
              ),
              const SizedBox(height: 10),
              MasarButton(
                'افتح قواعد المراجعة',
                icon: Icons.arrow_back_rounded,
                kind: ButtonKind.ghost,
                expand: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => GrammarPage(store),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (fresh.isNotEmpty) ...[
          const SizedBox(height: 16),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome_outlined, size: 18, color: m.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'كلمات جديدة النهاردة',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                    ),
                    // Two numbers around an Arabic word: each one is isolated
                    // by the mixed-text helper, or they swap places on screen.
                    MixedText(
                      '${fresh.length} من ${store.newCardsPerDay}',
                      style: TextStyle(fontSize: 12, color: m.muted),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'حد ${counted(store.newCardsPerDay, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} جديدة في اليوم، عشان الجلسة تفضل قصيرة. تقدر تغيّره من الإعدادات.',
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
                const SizedBox(height: 10),
                MasarButton(
                  'ابدأ بـ${counted(fresh.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} جديدة',
                  icon: Icons.add_rounded,
                  kind: ButtonKind.ghost,
                  expand: true,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReviewSessionPage(
                        store,
                        [...due, ...fresh],
                        random: random,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (due.isNotEmpty) ...[
          const SizedBox(height: 20),
          SectionHead(
            'المستحق النهاردة',
            caption: 'من غير ما تبانلك الإجابة',
          ),
          const SizedBox(height: 10),
          for (final row in _grouped(due)) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Pill('${row.count}', dense: true),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MixedText(
                      'الدرس ${row.number} — ${row.title}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 4),
          Text(
            'الكلمات نفسها مخفية لحد ما تبدأ الجلسة، عشان تفتكرها من دماغك مش من الشاشة.',
            style: TextStyle(fontSize: 12, height: 1.7, color: m.faint),
          ),
        ],
        const SizedBox(height: 16),
        const SectionHead(
          'إزاي ميعاد كل كلمة بيتحدد',
          caption: 'مفيش جدول واحد للكل — كل كلمة ليها ميعادها',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in const [
                'كل كلمة بتاخد ميعادها لوحدها على حسب إجاباتك عليها.',
                'كلمة بتجاوب عليها صح كل مرة بتبعد: بكرة، بعدين كام يوم، بعدين أسابيع.',
                'كلمة صعبة عليك بتفضل قريبة، لحد ما تثبت.',
                'لو غلطت في كلمة، بترجعلك في نفس الجلسة بعد 10 دقايق.',
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.circle, size: 6, color: m.faint),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          line,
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
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// The due words grouped by lesson. Only the lesson and the count are shown,
  /// never the word, so the page cannot spoil the answers.
  static List<({int number, String title, int count})> _grouped(
    List<DueWord> due,
  ) {
    final byLesson = <String, ({int number, String title, int count})>{};
    for (final entry in due) {
      final id = entry.lesson.id;
      final existing = byLesson[id];
      byLesson[id] = (
        number: entry.lesson.number,
        title: entry.lesson.title,
        count: (existing?.count ?? 0) + 1,
      );
    }
    return byLesson.values.toList()..sort((a, b) => a.number - b.number);
  }

  static String _when(DateTime date, DateTime now) {
    final days = DateTime(date.year, date.month, date.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    if (days <= 0) return 'النهاردة';
    if (days == 1) return 'بكرة';
    if (days == 2) return 'بعد بكرة';
    return 'بعد ${counted(days, one: 'يوم واحد', two: 'يومين', few: 'أيام', many: 'يومًا')}';
  }
}

class ReviewSessionPage extends StatelessWidget {
  const ReviewSessionPage(this.store, this.due, {this.random, super.key});

  final Store store;
  final List<DueWord> due;

  /// Only tests pass this, so the questions stay reproducible.
  final Random? random;

  @override
  Widget build(BuildContext context) {
    final questions = buildQuestions(
      targets: [for (final entry in due) Target(entry.lesson, entry.word)],
      pool: [for (final lesson in store.reviewLessons) ...lesson.words],
      max: due.length,
      random: random ?? Random(),
    );
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — رجعني',
        onDone: (right, missed) async {
          for (final question in right) {
            await store.review(question.word, correct: true);
          }
          for (final question in missed) {
            await store.review(question.word, correct: false);
          }
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}
