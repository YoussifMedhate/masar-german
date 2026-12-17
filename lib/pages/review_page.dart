import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../quiz.dart';
import '../store.dart';

class ReviewPage extends StatelessWidget {
  const ReviewPage(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final due = store.dueQueue(store.lessons);
    final tracked = store.trackedWords;
    final next = store.nextDue(store.lessons);
    return PageList(
      children: [
        const SizedBox(height: 4),
        PageHeader(
          'المراجعة',
          line: 'الكلمات بترجعلك قبل ما تنساها',
          eyebrow: due.isEmpty
              ? 'مفيش حاجة مستحقة'
              : due.length == 1
              ? 'كلمة واحدة مستحقة'
              : '${due.length} كلمات مستحقة',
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
                              : 'عندك ${due.length} كلمة مستحقة النهاردة',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: m.inkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          due.isEmpty
                              ? (tracked == 0
                                    ? 'خلص أول درس، وكلماته هتدخل الجدول.'
                                    : 'اللي جاي: ${next == null ? 'مفيش' : _when(next, store.now)}')
                              : 'المراجعة دقيقتين، وكل إجابة بتحدد ميعاد الكلمة الجاي.',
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
                      builder: (_) => ReviewSessionPage(store, due),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (due.isNotEmpty) ...[
          const SizedBox(height: 20),
          SectionHead(
            'الكلمات المستحقة',
            caption: due.length == 1 ? 'كلمة واحدة' : '${due.length} كلمات',
          ),
          const SizedBox(height: 10),
          for (final entry in due.take(10)) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        entry.word.de,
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
                      entry.word.ar,
                      style: TextStyle(fontSize: 12.5, color: m.muted),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ],
        const SizedBox(height: 16),
        const SectionHead(
          'جدول المراجعة',
          caption: 'كل مرة بتعدي، الميعاد بيبعد',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final step in const [
                ('بعد يوم', 'أول مراجعة'),
                ('بعد 3 أيام', 'المراجعة التانية'),
                ('بعد أسبوع', 'المراجعة التالتة'),
                ('بعد 16 يوم', 'الرابعة'),
                ('بعد 35 يوم', 'بتثبت'),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Pill(step.$1, dense: true),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          step.$2,
                          style: TextStyle(fontSize: 12.5, color: m.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                'لو غلطت في كلمة، بترجع لأول الجدول وتيجي تاني بعد 6 ساعات.',
                style: TextStyle(fontSize: 12, height: 1.7, color: m.faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  static String _when(DateTime date, DateTime now) {
    final days = DateTime(date.year, date.month, date.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    if (days <= 0) return 'النهاردة';
    if (days == 1) return 'بكرة';
    if (days == 2) return 'بعد بكرة';
    return 'بعد $days يوم';
  }
}

class ReviewSessionPage extends StatelessWidget {
  const ReviewSessionPage(this.store, this.due, {super.key});

  final Store store;
  final List<DueWord> due;

  @override
  Widget build(BuildContext context) {
    final questions = buildQuestions(
      targets: [for (final entry in due) Target(entry.lesson, entry.word)],
      pool: [for (final lesson in store.lessons) ...lesson.words],
      max: due.length,
    );
    return Scaffold(
      appBar: masarBar(),
      body: QuizRunner(
        questions: questions,
        doneLabel: 'خلصت — رجعني',
        onDone: (right, missed) async {
          for (final question in right) {
            final lesson = question.target.lesson;
            if (lesson == null) continue;
            await store.review(lesson, question.word, correct: true);
          }
          for (final question in missed) {
            final lesson = question.target.lesson;
            if (lesson == null) continue;
            await store.review(lesson, question.word, correct: false);
          }
          if (context.mounted) Navigator.of(context).pop();
        },
      ),
    );
  }
}
