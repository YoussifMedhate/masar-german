import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../xp.dart';
import '../model.dart';
import '../store.dart';
import 'daily_plan_page.dart';
import 'lesson_page.dart';

class HomePage extends StatelessWidget {
  const HomePage(
    this.store, {
    this.onOpenLevels,
    this.onOpenLevel,
    super.key,
  });

  final Store store;
  final VoidCallback? onOpenLevels;
  final void Function(Level level)? onOpenLevel;

  @override
  Widget build(BuildContext context) {
    final level = store.activeLevelData;
    final lessons = level == null ? const <Lesson>[] : level.lessons;
    final done = store.doneCount(lessons);
    final next = store.nextLesson(lessons);
    return PageList(
      children: [
        const SizedBox(height: 4),
        PageHeader(
          'مسار ألماني',
          line: 'من الصفر لحد B1 — بالعربي، خطوة خطوة',
          eyebrow: level == null
              ? 'مستواك الحالي'
              : 'مستواك الحالي ${level.code}',
        ),
        const SizedBox(height: 14),
        _Hero(
          level: level,
          done: done,
          total: lessons.length,
          next: next,
          onStart: next == null || level == null
              ? null
              : () => openLesson(context, store, next),
        ),
        const SizedBox(height: 12),
        MasarButton(
          'خطة النهاردة',
          icon: Icons.event_available_outlined,
          expand: true,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DailyPlanPage(store),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _ReviewCard(store: store),
        const SizedBox(height: 12),
        _Stats(store: store),
        const SizedBox(height: 12),
        _XpCard(store: store),
        const SizedBox(height: 20),
        const SectionHead(
          'إزاي الكلمات بتثبت',
          caption: 'الكلمة بترجعلك قبل ما تنساها، وكل مرة بعد مدة أطول',
        ),
        const SizedBox(height: 10),
        const _Schedule(),
        const SizedBox(height: 20),
        SectionHead(
          'المستويات',
          caption: 'كل مستوى لوحده، وتقدمك محفوظ في كل واحد',
          action: onOpenLevels == null
              ? null
              : TextButton(
                  onPressed: onOpenLevels,
                  child: const Text('افتح المستويات'),
                ),
        ),
        const SizedBox(height: 10),
        _Levels(store: store, onOpen: onOpenLevel),
        const SizedBox(height: 8),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.level,
    required this.done,
    required this.total,
    required this.next,
    this.onStart,
  });

  final Level? level;
  final int done;
  final int total;
  final Lesson? next;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final progress = total == 0 ? 0.0 : done / total;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: m.hero,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: m.mintColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  level?.code ?? 'A1',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: MixedText(
                  level?.title ?? 'المستوى الأول — البداية',
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Num(
                done,
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6, right: 6),
                child: Text(
                  'من ${counted(total, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')}',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Bar(progress, height: 8, color: m.mintColor),
          const SizedBox(height: 14),
          MixedText(
            next == null
                ? 'خلصت دروس المستوى ده. راجع كلماتك.'
                : 'اللي بعده: الدرس ${next!.number} — ${next!.title}',
            style: const TextStyle(fontSize: 12.5, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          MasarButton(
            next == null ? 'راجع كلماتك' : 'كمّل من الدرس ${next!.number}',
            icon: Icons.play_arrow_rounded,
            expand: true,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final due = store.dueCount(store.reviewLessons);
    final next = store.nextDue(store.reviewLessons);
    final tracked = store.trackedWords;
    final String title;
    final String line;
    final IconData icon;
    if (tracked == 0) {
      title = 'مفيش كلمات لسه';
      line = 'خلص أول درس، والكلمات اللي تجاوب عليها صح هتدخل جدول المراجعة.';
      icon = Icons.auto_awesome_outlined;
    } else if (due == 0) {
      title = 'مفيش مراجعة مستحقة';
      line = next == null
          ? 'كل كلماتك في ميعادها.'
          : 'أقرب مراجعة: ${_when(next, store.now)}';
      icon = Icons.check_circle_outline_rounded;
    } else {
      title = due == 1
          ? 'عندك كلمة واحدة مستحقة'
          : due == 2
          ? 'عندك كلمتين مستحقين'
          : 'عندك $due كلمة مستحقة';
      line = 'المراجعة بتاخد دقيقتين، وبعدها كل كلمة بتاخد ميعاد جديد.';
      icon = Icons.style_outlined;
    }
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: m.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 21, color: m.accentInk),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MixedText(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                MixedText(
                  line,
                  style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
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


/// XP and the level it reaches, with the rule that earns it printed under it.
class _XpCard extends StatelessWidget {
  const _XpCard({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final xp = store.xp;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Pill('المستوى ${store.xpLevel}', tone: Tone.accent),
              const SizedBox(width: 8),
              Text(
                '$xp XP',
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: m.inkColor,
                ),
              ),
              const Spacer(),
              Text(
                Xp.nextLine(xp),
                style: TextStyle(fontSize: 11.5, color: m.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Bar(Xp.progress(xp), height: 7),
          const SizedBox(height: 8),
          Text(
            Xp.rule,
            style: TextStyle(fontSize: 11, height: 1.7, color: m.muted),
          ),
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final content = <Lesson>[for (final level in store.levels) ...level.lessons];
    return Row(
      children: [
        Expanded(
          child: _Stat(
            label: 'دروس',
            value: '${store.doneCount(content)}/${content.length}',
            icon: Icons.menu_book_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Stat(
            label: 'كلمات في المراجعة',
            value: '${store.trackedWords}',
            icon: Icons.style_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _Stat(
            label: 'أيام شغل ورا بعض',
            value: '${store.streak}',
            icon: Icons.local_fire_department_outlined,
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: m.accent),
          const SizedBox(height: 8),
          Num(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: m.inkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: m.muted),
          ),
        ],
      ),
    );
  }
}

class _Schedule extends StatelessWidget {
  const _Schedule();

  static const _steps = [
    ('بعد الدرس', 'اختبار استرجاع سريع على كلمات الدرس'),
    ('بعد يوم', 'أول مراجعة للكلمات'),
    ('بعد 3 أيام', 'المراجعة التانية'),
    ('بعد أسبوع', 'المراجعة التالتة'),
    ('بعد 16 و35 يوم', 'الكلمة بتثبت، وبتفضل ترجع من وقت للتاني'),
  ];

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      child: Column(
        children: [
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          color: i == 0 ? m.accent : m.borderStrong,
                          shape: BoxShape.circle,
                        ),
                      ),
                      if (i < _steps.length - 1)
                        Container(width: 1.5, height: 26, color: m.border),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _steps[i].$1,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                        Text(
                          _steps[i].$2,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: m.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Levels extends StatelessWidget {
  const _Levels({required this.store, this.onOpen});

  final Store store;
  final void Function(Level level)? onOpen;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Column(
      children: [
        for (final level in store.levels) ...[
          Panel(
            onTap: onOpen == null ? null : () => onOpen!(level),
            child: Row(
              children: [
                Pill(
                  level.code,
                  tone: store.activeLevel == level.code ? Tone.accent : Tone.plain,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MixedText(
                        level.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                      Text(
                        '${counted(level.lessons.length, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درسًا')} · ${counted(level.wordCount, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}',
                        style: TextStyle(fontSize: 11.5, color: m.faint),
                      ),
                    ],
                  ),
                ),
                Num(
                  '${(store.progress(level.lessons) * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: m.accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
