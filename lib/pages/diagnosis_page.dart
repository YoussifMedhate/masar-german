import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../store.dart';
import 'practice_page.dart';

/// What his misses say, read from the mistake log rather than a fresh count.
/// Two rankings: the lessons that produced the misses, and the grammar patterns
/// behind them, each with a way to practise the top one straight away.
class DiagnosisPage extends StatelessWidget {
  const DiagnosisPage(this.store, {super.key});

  final Store store;

  static const patternLabels = {
    'preposition-case': 'حروف الجر والحالة اللي بعدها',
    'plural': 'الجمع',
    'verb-forms': 'تصريف الأفعال',
    'adjective-ending': 'نهاية الصفة',
  };

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final lessons = store.weakLessonsByMistakes();
    final patterns = store.weakPatterns();
    final total = store.mistakes.length;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'تحليل الأخطاء',
            line: total == 0
                ? 'لسه مفيش أخطاء مسجلة. أول ما تغلط في كلمة، بتتسجل هنا.'
                : 'التحليل من ${counted(total, one: 'غلطة واحدة', two: 'غلطتين', few: 'غلطات', many: 'غلطة')} مسجلة، مش من تقدير.',
            eyebrow: 'الدروس والقواعد اللي بتتعبك',
          ),
          const SizedBox(height: 14),
          if (lessons.isNotEmpty) ...[
            const SectionHead(
              'أكتر الدروس اللي بتغلط فيها',
              caption: 'مرتبة بعدد الأخطاء',
            ),
            const SizedBox(height: 10),
            for (final entry in lessons.take(5)) ...[
              Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MixedText(
                            entry.lesson.title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: m.inkColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'الدرس ${entry.lesson.number} · ${counted(entry.count, one: 'غلطة واحدة', two: 'غلطتين', few: 'غلطات', many: 'غلطة')}',
                            style: TextStyle(fontSize: 11.5, color: m.muted),
                          ),
                        ],
                      ),
                    ),
                    MasarButton(
                      'تمرّن',
                      small: true,
                      kind: ButtonKind.ghost,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<bool>(
                          builder: (_) => PracticePage(store, entry.lesson),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 10),
          ],
          if (patterns.isNotEmpty) ...[
            const SectionHead(
              'القواعد اللي بتتكرر فيها',
              caption: 'نفس الغلطة في كلمات مختلفة',
            ),
            const SizedBox(height: 10),
            for (final entry in patterns.take(5)) ...[
              Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        patternLabels[entry.pattern] ?? entry.pattern,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                    ),
                    Pill('${entry.count}', tone: Tone.warn, dense: true),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          if (lessons.isEmpty && patterns.isEmpty) ...[
            const SizedBox(height: 8),
            const EmptyPanel(
              'مفيش تحليل لسه',
              'اختبر نفسك في درس أو في المراجعة، وأي غلطة بتتسجل وتظهر هنا.',
              icon: Icons.insights_outlined,
            ),
          ],
        ],
      ),
    );
  }
}
