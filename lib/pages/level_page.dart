import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../store.dart';
import 'lesson_page.dart';
import 'level_check_page.dart';

class LevelPage extends StatelessWidget {
  const LevelPage(this.store, this.level, {super.key});

  final Store store;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final content = level.lessons;
    final done = store.doneCount(content);
    final next = store.nextLesson(content);
    final progress = content.isEmpty ? 0.0 : done / content.length;
    return Scaffold(
      appBar: masarBar(),
      body: ListView.builder(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        itemCount: level.lessons.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  level.title,
                  line: level.line,
                  eyebrow: '$done من ${content.length} دروس خلصتها',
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
                              next == null
                                  ? 'خلصت المستوى. راجع كلماتك.'
                                  : 'اللي بعده: ${next.number} — ${next.title}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: m.inkColor,
                              ),
                            ),
                          ),
                          Num(
                            '${(progress * 100).round()}%',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: m.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Bar(progress, height: 7),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.workspace_premium_outlined,
                            size: 19,
                            color: m.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: MixedText(
                              'امتحان المستوى',
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: m.inkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '12 سؤال من كل دروس ${level.code}، كلمة من كل درس. من غير ما يغير جدول مراجعتك.',
                        style: TextStyle(
                          fontSize: 12.3,
                          height: 1.7,
                          color: m.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      MasarButton(
                        'ابدأ امتحان المستوى',
                        icon: Icons.play_arrow_rounded,
                        expand: true,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LevelCheckPage(store, level),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHead(
                  'الدروس',
                  caption: 'بالترتيب، والدرس مبني على اللي قبله',
                ),
                const SizedBox(height: 10),
              ],
            );
          }
          if (index == level.lessons.length + 1) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Panel(
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: m.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${level.code} فيها ${level.lessons.length} درس و${level.videoCount} فيديو. اللي نزل شغال كامل.',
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
            );
          }
          final lesson = level.lessons[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _LessonTile(
              store: store,
              lesson: lesson,
              isNext: next?.id == lesson.id,
            ),
          );
        },
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.store,
    required this.lesson,
    required this.isNext,
  });

  final Store store;
  final Lesson lesson;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final done = store.isDone(lesson.id);
    return Panel(
      onTap: () => openLesson(context, store, lesson),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: done ? m.accentSoft : m.cardAlt,
              borderRadius: BorderRadius.circular(9),
            ),
            child: done
                ? Icon(Icons.check_rounded, size: 18, color: m.accentInk)
                : Num(
                    lesson.number,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: m.inkColor,
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MixedText(
                  lesson.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  lesson.subtitle,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 12, color: m.muted),
                ),
                const SizedBox(height: 5),
                Text(
                  '${lesson.videos.length} فيديو · ${lesson.length} · ${lesson.words.length} كلمة',
                  style: TextStyle(fontSize: 11.5, color: m.faint),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (done)
            const Pill('خلصته', tone: Tone.done, dense: true)
          else if (isNext)
            const Pill('اللي بعده', tone: Tone.accent, dense: true)
          else
            const Pill('لسه', dense: true),
        ],
      ),
    );
  }
}
