import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../store.dart';
import 'checkpoint_page.dart';
import 'diagnosis_page.dart';
import 'mock_exam_page.dart';
import 'lesson_page.dart';
import 'level_check_page.dart';
import 'passport_page.dart';
import 'pairs_page.dart';
import 'reading_entry.dart';
import 'shadow_page.dart';
import 'placement_page.dart';
import 'themes_page.dart';

class LevelPage extends StatelessWidget {
  const LevelPage(this.store, this.level, {super.key});

  final Store store;
  final Level level;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final content = level.lessons;
    final done = store.doneCount(content);
    // A placement test can move the "where to continue" point without marking
    // anything done.
    final placed = store.startLessonFor(level.code);
    final next = store.nextLesson(content) ??
        (done == 0 ? placed : null);
    final progress = content.isEmpty ? 0.0 : done / content.length;

    // One flat list of unit headers and their lessons, so the path reads as
    // units with a can-do goal instead of an endless lesson list.
    final rows = <Object>[];
    for (final unit in level.units) {
      rows.add(unit);
      rows.addAll(level.lessonsOf(unit));
    }
    return Scaffold(
      appBar: masarBar(
        actions: [
          // The passport is where the can-do goals meet the figures the app
          // actually measured, so it hangs off the level it belongs to.
          IconButton(
            tooltip: 'جواز التقدم',
            icon: const Icon(Icons.workspace_premium_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PassportPage(store, focus: level.code),
              ),
            ),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        itemCount: rows.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  level.title,
                  line: level.line,
                  eyebrow: '$done من ${counted(content.length, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')} خلصتها',
                ),
                const SizedBox(height: 12),
                ReadingEntry(store: store, levelCode: level.code),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Panel(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const PairsPage()),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.hearing_rounded, size: 18, color: m.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'أزواج متشابهة',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: m.inkColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Panel(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ShadowPage(
                              store: store,
                              levelCode: level.code,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.mic_rounded, size: 18, color: m.accent),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'ترديد',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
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
                              fontWeight: FontWeight.w700,
                              color: m.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Bar(progress, height: 7),
                      if (next != null) ...[
                        const SizedBox(height: 10),
                        MasarButton(
                          'كمّل من الدرس ${next.number}',
                          icon: Icons.play_arrow_rounded,
                          expand: true,
                          onPressed: () => openLesson(context, store, next),
                        ),
                      ],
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
                                fontWeight: FontWeight.w700,
                                color: m.inkColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'امتحان سريع من 12 سؤال، أو محاكاة مؤقتة بأوقات جوته الرسمية للأجزاء اللي ليها درجة (قراءة، كتابة، سمع) مع تدريب كلام من غير درجة. اللي تغلط فيه بيرجع لجدول المراجعة، و«تحليل الأخطاء» بيرتّب أضعف الدروس والمواضيع من سجل غلطاتك.',
                        style: TextStyle(
                          fontSize: 12.3,
                          height: 1.7,
                          color: m.muted,
                        ),
                      ),
                      const SizedBox(height: 10),
                      MasarButton(
                        'امتحان سريع · 12 سؤال',
                        icon: Icons.play_arrow_rounded,
                        expand: true,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LevelCheckPage(store, level),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MockExamPage(store, level),
                          ),
                        ),
                        icon: const Icon(Icons.timer_outlined, size: 18),
                        label: Text('امتحان ${level.code} التجريبي بوقت'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => DiagnosisPage(store),
                          ),
                        ),
                        icon: const Icon(Icons.insights_outlined, size: 18),
                        label: const Text('تحليل الأخطاء'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<bool>(
                            builder: (_) => PlacementPage(store, level),
                          ),
                        ),
                        icon: const Icon(Icons.explore_outlined, size: 18),
                        label: const Text('مش مبتدئ؟ اختبار تحديد المستوى'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ThemesPage(store, level: level),
                    ),
                  ),
                  icon: const Icon(Icons.topic_outlined, size: 18),
                  label: Text(
                    level.packs.isEmpty
                        ? 'مواضيع الكلمات'
                        : 'مواضيع الكلمات (${level.packs.fold<int>(0, (sum, p) => sum + p.words.length)} كلمة)',
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(44),
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHead(
                  'الدروس',
                  caption:
                      'كل الدروس مفتوحة. «مفتوح» معناها إنك لسه ما خلصتهوش، مش مقفول — تقدر تفتح أي درس في أي وقت.',
                ),
                const SizedBox(height: 10),
              ],
            );
          }
          if (index == rows.length + 1) {
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Panel(
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: m.muted),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${level.code} فيها ${counted(level.lessons.length, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')} و${counted(level.videoCount, one: 'فيديو واحد', two: 'فيديوهين', few: 'فيديوهات', many: 'فيديو')}. اللي نزل شغال كامل.',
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
          final row = rows[index - 1];
          if (row is Unit) {
            final inUnit = level.lessonsOf(row);
            final unitDone = store.doneCount(inUnit);
            return Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MixedText(
                          row.title,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                      ),
                      Num(
                        '$unitDone/${inUnit.length}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: m.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  MixedText(
                    'أقدر أعمل: ${row.canDo}',
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
                  ),
                  const SizedBox(height: 6),
                  _CheckpointRow(store: store, level: level, unit: row),
                ],
              ),
            );
          }
          final lesson = row as Lesson;
          final position = rows.indexOf(lesson);
          final previous = position >= 2 ? rows[position - 1] : null;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _LessonTile(
              store: store,
              lesson: lesson,
              isNext: next?.id == lesson.id,
              previousTitle: previous is Lesson ? previous.title : null,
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
    this.previousTitle,
  });

  final Store store;
  final Lesson lesson;
  final bool isNext;

  /// The lesson before this one, so the next lesson says what it builds on.
  final String? previousTitle;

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
                      fontWeight: FontWeight.w700,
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
                  '${counted(lesson.videos.length, one: 'فيديو واحد', two: 'فيديوهين', few: 'فيديوهات', many: 'فيديو')} · ${lesson.length} · ${counted(lesson.words.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}'
                  '${lesson.sessions.length > 1 ? ' · ${lesson.sessions.length} حصص' : ''}',
                  style: TextStyle(fontSize: 11.5, color: m.faint),
                ),
                if (isNext) ...[
                  const SizedBox(height: 6),
                  MixedText(
                    'الهدف: ${lesson.goal}',
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
                  ),
                  if (previousTitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: MixedText(
                        'بعد درس: $previousTitle',
                        style: TextStyle(fontSize: 11.5, color: m.faint),
                      ),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (done)
            const Pill('خلصته', tone: Tone.done, dense: true)
          else if (isNext)
            const Pill('ابدأ من هنا', tone: Tone.accent, dense: true)
          else
            const Pill('مفتوح', dense: true),
        ],
      ),
    );
  }
}

/// The unit checkpoint button, with the last score once there is one.
class _CheckpointRow extends StatelessWidget {
  const _CheckpointRow({
    required this.store,
    required this.level,
    required this.unit,
  });

  final Store store;
  final Level level;
  final Unit unit;

  @override
  Widget build(BuildContext context) {
    final last = store.checkpointOf(level.code, unit);
    return Row(
      children: [
        MasarButton(
          last == null ? 'شيك بوينت الوحدة' : 'شيك بوينت تاني',
          icon: Icons.assignment_turned_in_outlined,
          small: true,
          kind: ButtonKind.ghost,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CheckpointPage(store, level, unit),
            ),
          ),
        ),
        if (last != null) ...[
          const SizedBox(width: 8),
          Pill('آخر نتيجة ${last.right}/${last.total}', tone: Tone.done, dense: true),
        ],
      ],
    );
  }
}
