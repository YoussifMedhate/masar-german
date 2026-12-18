import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../store.dart';
import 'lesson_page.dart';
import 'practice_page.dart';
import 'review_page.dart';
import 'tasks_page.dart';

/// A plan for the time he actually has: pick 25, 45 or 60 minutes and the app
/// lays out what to do in that order, review first.
class DailyPlanPage extends StatefulWidget {
  const DailyPlanPage(this.store, {super.key});

  final Store store;

  @override
  State<DailyPlanPage> createState() => _DailyPlanPageState();
}

class _DailyPlanPageState extends State<DailyPlanPage> {
  int minutes = 25;

  Store get store => widget.store;

  Lesson? get nextLesson {
    final level = store.activeLevelData;
    if (level == null) return null;
    return store.nextLesson(level.lessons) ?? level.lessons.firstOrNull;
  }

  int get due => store.dueCount(store.reviewLessons);

  List<({String title, String line, IconData icon, Widget Function() open})>
  get plan {
    final items = <({
      String title,
      String line,
      IconData icon,
      Widget Function() open,
    })>[];

    // 1. Review what is due, always first.
    if (due > 0) {
      items.add((
        title: 'مراجعة ${counted(due, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}',
        line: 'الكلمات المستحقة النهاردة، قبل أي حاجة جديدة.',
        icon: Icons.style_outlined,
        open: () => ReviewPage(store),
      ));
    }

    // 2. The next lesson.
    final lesson = nextLesson;
    if (lesson != null) {
      items.add((
        title: 'الدرس ${lesson.number} — ${lesson.title}',
        line: '${lesson.videos.length} فيديو · ${lesson.length}',
        icon: Icons.play_circle_outline_rounded,
        open: () => LessonPage(store, lesson),
      ));
    }

    // 3. Production practice, from 45 minutes up.
    if (minutes >= 45 && lesson != null) {
      items.add((
        title: 'تمرين إنتاج',
        line: 'اكتب وسمّع كلمات الدرس (10 تمارين).',
        icon: Icons.edit_outlined,
        open: () => PracticePage(store, lesson),
      ));
    }

    // 4. Speaking and writing, at 60 minutes.
    if (minutes >= 60 && lesson != null) {
      items.add((
        title: 'مهمة كلام وكتابة',
        line: '30 ثانية كلام بمؤقت + 3 جمل كتابة.',
        icon: Icons.record_voice_over_outlined,
        open: () => LessonTasksPage(lesson),
      ));
    }

    return items;
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final items = plan;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'خطة النهاردة',
            line: 'اختار وقتك، وإحنا نرتب اللي هتعمله',
            eyebrow: '${counted(items.length, one: 'خطوة واحدة', two: 'خطوتين', few: 'خطوات', many: 'خطوة')} · حوالي ${counted(minutes, one: 'دقيقة واحدة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة')}',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final choice in const [25, 45, 60]) ...[
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: OutlinedButton(
                      onPressed: () => setState(() => minutes = choice),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                        backgroundColor: minutes == choice
                            ? m.accentSoft
                            : Colors.transparent,
                        side: BorderSide(
                          color: minutes == choice ? m.accent : m.border,
                        ),
                      ),
                      child: Text(
                        counted(choice, one: 'دقيقة واحدة', two: 'دقيقتين', few: 'دقائق', many: 'دقيقة'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: minutes == choice ? m.accentInk : m.inkColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < items.length; i++) ...[
            Panel(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => items[i].open()),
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
                    child: Num(
                      '${i + 1}',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: m.accentInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(items[i].icon, size: 17, color: m.accent),
                            const SizedBox(width: 6),
                            Expanded(
                              child: MixedText(
                                items[i].title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: m.inkColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        MixedText(
                          items[i].line,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: m.muted,
                          ),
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
          if (items.isEmpty)
            const EmptyPanel(
              'مفيش حاجة النهاردة',
              'مفيش مراجعة مستحقة ومفيش درس جاي. ارتاح، أو افتح أي درس تحبه.',
              icon: Icons.beach_access_outlined,
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
