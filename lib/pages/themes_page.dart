import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../quiz.dart';
import '../store.dart';

/// Themed vocabulary packs: extra words grouped by topic, browsable and
/// reviewable like lesson words, but never counted as lesson progress.
class ThemesPage extends StatelessWidget {
  const ThemesPage(this.store, {this.level, super.key});

  final Store store;

  /// Limit to one level; when null every level is shown.
  final Level? level;

  List<Lesson> get packs =>
      level == null ? store.packLessons : level!.packs;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final packs = this.packs;
    final words = packs.fold<int>(0, (sum, pack) => sum + pack.words.length);
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'مواضيع الكلمات',
            line: 'كلمات إضافية متجمّعة بالموضوع، بتدخل نفس جدول المراجعة',
            eyebrow: packs.isEmpty
                ? 'مفيش مواضيع'
                : '${counted(packs.length, one: 'موضوع واحد', two: 'موضوعين', few: 'مواضيع', many: 'موضوعًا')} · ${counted(words, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}',
          ),
          const SizedBox(height: 12),
          if (packs.isEmpty)
            const EmptyPanel(
              'مفيش مواضيع',
              'ملف الكلمات الإضافية مش موجود في النسخة دي.',
              icon: Icons.topic_outlined,
            ),
          for (final pack in packs) ...[
            Panel(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ThemePage(store, pack),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: m.accentSoft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Icon(
                      Icons.topic_outlined,
                      size: 18,
                      color: m.accentInk,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MixedText(
                          pack.title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          counted(pack.words.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة'),
                          style: TextStyle(fontSize: 11.5, color: m.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 20,
                    color: m.faint,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// One theme: its words, and a short check that puts them into the schedule.
class ThemePage extends StatelessWidget {
  const ThemePage(this.store, this.pack, {super.key});

  final Store store;
  final Lesson pack;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            pack.title,
            line: pack.goal,
            eyebrow: counted(pack.words.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة'),
          ),
          const SizedBox(height: 12),
          MasarButton(
            'اختبرني على الموضوع',
            icon: Icons.checklist_rounded,
            expand: true,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: masarBar(),
                  body: QuizRunner(
                    questions: buildQuestions(
                      targets: [
                        for (final word in pack.words) Target(pack, word),
                      ],
                      pool: [
                        for (final lesson in store.reviewLessons)
                          ...lesson.words,
                      ],
                      max: pack.words.length,
                      random: Random(),
                    ),
                    doneLabel: 'خلصت — ارجع للموضوع',
                    onDone: (right, missed) async {
                      for (final question in right) {
                        await store.review(question.word, correct: true);
                      }
                      for (final question in missed) {
                        await store.review(question.word, correct: false);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          for (final word in pack.words) ...[
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            word.de,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: m.inkColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          word.ar,
                          textAlign: TextAlign.left,
                          style: TextStyle(fontSize: 13, color: m.muted),
                        ),
                      ),
                      SpeakButton(word.de),
                    ],
                  ),
                  if ((word.ipa ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: IpaLine(word.ipa),
                    ),
                  ],
                  if (word.example != null) ...[
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        word.example!,
                        textAlign: TextAlign.left,
                        style: TextStyle(fontSize: 11.5, color: m.accentInk),
                      ),
                    ),
                  ],
                  for (final detail in word.details) ...[
                    const SizedBox(height: 3),
                    MixedText(
                      detail,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.6,
                        color: m.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
