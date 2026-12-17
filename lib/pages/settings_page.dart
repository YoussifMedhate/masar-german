import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../store.dart';
import 'lesson_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage(this.store, {super.key});

  final Store store;

  Future<void> _appearance(BuildContext context) async {
    await masarSheet<void>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHead('مظهر التطبيق', caption: 'زي مسار: فاتح أو داكن'),
          const SizedBox(height: 8),
          for (final entry in const {
            'system': 'حسب الجهاز',
            'light': 'فاتح',
            'dark': 'داكن',
          }.entries)
            ListTile(
              title: Text(entry.value),
              trailing: store.appearance == entry.key
                  ? const Icon(Icons.check_circle_outline)
                  : null,
              onTap: () {
                store.setAppearance(entry.key);
                Navigator.pop(sheet);
              },
            ),
        ],
      ),
    );
  }

  Future<void> _reset(BuildContext context) async {
    final sure = await masarSheet<bool>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHead('تمسح تقدمك؟'),
          const SizedBox(height: 8),
          const Text(
            'كل الدروس اللي خلصتها وكل الكلمات اللي في المراجعة هيروحوا. مش بيرجع.',
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(sheet, true),
            child: const Text('امسح كل حاجة'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(sheet, false),
            child: const Text('لا، سيبها'),
          ),
        ],
      ),
    );
    if (sure == true) {
      await store.reset();
      if (context.mounted) toast(context, 'اتمسح. تبدأ من أول درس تاني.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final lessons = store.lessons;
    return PageList(
      children: [
        const SizedBox(height: 4),
        const PageHeader(
          'الإعدادات',
          line: 'المظهر، تقدمك، والمصادر',
          eyebrow: 'مسار ألماني',
        ),
        const SizedBox(height: 16),
        const SectionHead('المظهر'),
        const SizedBox(height: 10),
        Panel(
          onTap: () => _appearance(context),
          child: Row(
            children: [
              Icon(Icons.dark_mode_outlined, size: 19, color: m.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  switch (store.appearance) {
                    'dark' => 'داكن',
                    'light' => 'فاتح',
                    _ => 'حسب الجهاز',
                  },
                  style: TextStyle(fontSize: 14, color: m.inkColor),
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 20, color: m.faint),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead('تقدمك'),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            children: [
              _row(
                context,
                'دروس خلصتها',
                '${store.doneCount(lessons)}/${lessons.length}',
              ),
              _row(context, 'كلمات في المراجعة', '${store.trackedWords}'),
              _row(context, 'كلمات ثابتة', '${store.settledWords}'),
              _row(context, 'سلسلة أيام', '${store.streak}'),
              const SizedBox(height: 6),
              MasarButton(
                'امسح تقدمي',
                icon: Icons.delete_outline_rounded,
                kind: ButtonKind.danger,
                expand: true,
                onPressed: () => _reset(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead(
          'المصادر',
          caption: 'كل الدروس من شرح عربي على يوتيوب',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MixedText(
                'فيديوهات A1 من بلاي ليست Shehata Deutsch — محمد شحاته، شرح عربي من الصفر.',
                style: TextStyle(fontSize: 12.8, height: 1.8, color: m.inkColor),
              ),
              const SizedBox(height: 10),
              MasarButton(
                'افتح بلاي ليست A1',
                icon: Icons.open_in_new_rounded,
                kind: ButtonKind.ghost,
                onPressed: () => openVideo(
                  context,
                  'https://www.youtube.com/playlist?list=PLOLEcgfCxrf-_aFPd2gnBsHfA066_Ka0M',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead('عن التطبيق'),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'مسار ألماني — النسخة الأولى',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'التطبيق فيه ${store.levels.length} مستويات: ${store.levels.map((l) => l.code).join(' / ')}. كل مستوى دروسه وكلماته لوحده. الشكل واللغة من تطبيق مسار.',
                style: TextStyle(fontSize: 12.3, height: 1.8, color: m.muted),
              ),
              const SizedBox(height: 6),
              Text(
                'الإصدار 1.2.1',
                style: TextStyle(fontSize: 11.5, color: m.faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    final m = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: m.muted),
            ),
          ),
          Num(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: m.inkColor,
            ),
          ),
        ],
      ),
    );
  }
}
