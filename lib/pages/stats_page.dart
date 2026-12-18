import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../xp.dart';
import '../store.dart';

/// What the app has actually recorded: days, words, answers, mistakes, and
/// what is coming due in the next week. No invented numbers.
class StatsPage extends StatelessWidget {
  const StatsPage(this.store, {super.key});

  final Store store;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    var right = 0;
    var wrong = 0;
    for (final state in store.words.values) {
      right += state.right;
      wrong += state.wrong;
    }
    final today = DateTime.now();
    final forecast = <String, int>{};
    for (var i = 0; i < 7; i++) {
      final day = DateTime(
        today.year,
        today.month,
        today.day,
      ).add(Duration(days: i));
      forecast[_day(day)] = 0;
    }
    for (final state in store.words.values) {
      final key = _day(state.due);
      if (forecast.containsKey(key)) forecast[key] = forecast[key]! + 1;
    }
    final answers = right + wrong;
    final share = answers == 0 ? 0 : (right * 100 / answers).round();

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: m.inkColor),
            ),
          ),
          Num(value, style: TextStyle(fontSize: 13, color: m.accentInk)),
        ],
      ),
    );

    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'إحصائياتي',
            line: 'أرقام مسار بيسجلها من شغلك فعلاً، مش تقديرات',
            eyebrow: store.streak == 0
                ? 'لسه محتاج أول يوم'
                : counted(
                    store.streak,
                    one: 'يوم واحد ورا بعضه',
                    two: 'يومين ورا بعض',
                    few: 'أيام ورا بعض',
                    many: 'يوم ورا بعض',
                  ),
          ),
          const SizedBox(height: 12),
          SectionHead('XP والمستوى', caption: Xp.rule),
          const SizedBox(height: 18),
          const SectionHead(
            'الأيام والمراجعة',
            caption: 'اليوم بيتحسب لو خلصت حصة أو جاوبت سؤال. فتح التطبيق لوحده مش يوم شغل.',
          ),
          const SizedBox(height: 6),
          Panel(
            child: Column(
              children: [
                row(
                  'أيام درست فيها',
                  '${store.studyDays.length}',
                ),
                row(
                  'أيام ورا بعض فيها شغل',
                  counted(
                    store.streak,
                    one: 'يوم واحد',
                    two: 'يومين',
                    few: 'أيام',
                    many: 'يوم',
                  ),
                ),
                row('إجمالي XP', '${store.xp}'),
                row('المستوى', '${store.xpLevel}'),
                row('المستوى الجاي', Xp.nextLine(store.xp)),
                row(
                  'كلمات في جدول المراجعة',
                  '${store.trackedWords}',
                ),
                row(
                  'كلمات ثبتت (مرحلة 3 وأكتر)',
                  '${store.settledWords}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionHead('الإجابات'),
          const SizedBox(height: 6),
          Panel(
            child: Column(
              children: [
                row('إجابات صح', '$right'),
                row('إجابات غلط', '$wrong'),
                row('نسبة الصح', answers == 0 ? '—' : '$share%'),
                row(
                  'غلطات مسجلة للتحليل',
                  '${store.mistakes.length}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionHead(
            'اللي جاي في 7 أيام',
            caption: 'عدد الكروت اللي هتستحق كل يوم',
          ),
          const SizedBox(height: 6),
          Panel(
            child: Column(
              children: [
                for (final entry in forecast.entries)
                  row(
                    entry.key == _day(today) ? 'النهارده' : entry.key,
                    '${entry.value}',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const SectionHead('الدروس والمفضلة'),
          const SizedBox(height: 6),
          Panel(
            child: Column(
              children: [
                row(
                  'دروس خلصتها',
                  '${store.doneLessons.length} من ${store.reviewLessons.length}',
                ),
                row(
                  'كلمات في المفضلة',
                  counted(
                    store.favouriteCount,
                    one: 'كلمة واحدة',
                    two: 'كلمتين',
                    few: 'كلمات',
                    many: 'كلمة',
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
