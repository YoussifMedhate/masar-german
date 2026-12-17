import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../store.dart';
import 'lesson_page.dart';
import 'search_page.dart';
import 'weak_words_page.dart';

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

  Future<void> _export(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: store.exportJson()));
    if (context.mounted) {
      toast(context, 'اتنسخ تقدمك. الصقه في أي مكان تحبه.');
    }
  }

  Future<void> _import(BuildContext context) async {
    final controller = TextEditingController();
    await masarSheet<void>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHead(
            'استيراد تقدم',
            caption: 'الصق النص اللي نسخته من «صدّر تقدمي»',
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.c.warnSoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'الاستيراد بيمسح تقدمك الحالي كله ويحط اللي في النص. مفيش رجوع.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.7,
                color: context.c.warn,
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            maxLines: 6,
            minLines: 4,
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(
              hintText: '{"v":1,"appearance":"system",...}',
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) {
                toast(sheet, 'الصق النص الأول.');
                return;
              }
              try {
                await store.importJson(text);
                if (sheet.mounted) Navigator.pop(sheet);
                if (context.mounted) toast(context, 'اتسجل تقدمك.');
              } on FormatException catch (error) {
                if (sheet.mounted) {
                  toast(sheet, 'النص مش صالح: ${error.message}');
                }
              } catch (_) {
                if (sheet.mounted) toast(sheet, 'النص مش صالح.');
              }
            },
            child: const Text('استورد'),
          ),
          const SizedBox(height: 8),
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
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SearchPage(store),
                  ),
                ),
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('بحث في الكلمات والقواعد'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => WeakWordsPage(store),
                  ),
                ),
                icon: const Icon(Icons.trending_down_rounded, size: 18),
                label: Text(
                  store.weakWords().isEmpty
                      ? 'كلماتي الضعيفة'
                      : 'كلماتي الضعيفة (${store.weakWords().length})',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: MasarButton(
                      'صدّر تقدمي',
                      icon: Icons.upload_outlined,
                      kind: ButtonKind.ghost,
                      small: true,
                      expand: true,
                      onPressed: () => _export(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MasarButton(
                      'استورد',
                      icon: Icons.download_outlined,
                      kind: ButtonKind.ghost,
                      small: true,
                      expand: true,
                      onPressed: () => _import(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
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
                'فيديوهات كل مستوى من بلاي ليست Shehata Deutsch الخاصة بيه — محمد شحاته، شرح عربي من الصفر.',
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
                'الإصدار 1.3.0',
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
