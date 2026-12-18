import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../export.dart';
import 'backup_page.dart';
import 'my_words_page.dart';
import '../notifications.dart';
import '../store.dart';
import 'favourites_page.dart';
import 'lesson_page.dart';
import 'search_page.dart';
import 'stats_page.dart';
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

  /// Writes the progress file and hands it to the share sheet, so it can be
  /// saved to Files, Drive, or sent to himself.
  /// Writes the progress file into the phone's Downloads folder through the
  /// app's own small native bridge, so it can be copied off the device without
  /// shipping a sharing library.
  Future<void> _exportFile(BuildContext context) async {
    try {
      final saved = await const MethodChannel('masar/files').invokeMethod<String>(
        'saveProgress',
        {'name': 'masar-german-progress.json', 'text': store.exportJson()},
      );
      if (context.mounted) {
        toast(context, saved == null ? 'مقدرناش نحفظ الملف.' : 'اتحفظ في: $saved');
      }
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نصدّر الملف. جرّب تاني.');
    }
  }

  /// Writes his whole word pool as a file Anki can import.
  Future<void> _exportAnki(BuildContext context) async {
    final notes = ankiNoteCount(store);
    if (notes == 0) {
      toast(context, 'مفيش كلمات تتصدّر لسه.');
      return;
    }
    try {
      final saved = await const MethodChannel('masar/files').invokeMethod<String>(
        'saveProgress',
        {'name': ankiFileName, 'text': ankiExport(store)},
      );
      if (!context.mounted) return;
      toast(
        context,
        saved == null
            ? 'مقدرناش نحفظ ملف Anki.'
            : 'اتحفظ $notes كارت في: $saved',
      );
    } catch (_) {
      if (context.mounted) toast(context, 'مقدرناش نصدّر ملف Anki. جرّب تاني.');
    }
  }

  /// Opens the phone's file picker and imports the chosen progress file.
  Future<void> _importFile(BuildContext context) async {
    String? text;
    try {
      text = await const MethodChannel('masar/files').invokeMethod<String>(
        'openProgress',
      );
    } catch (_) {
      if (context.mounted) {
        toast(context, 'مقدرناش نفتح ملفات الموبايل. الصق النص بدل كده.');
      }
      return;
    }
    if (text == null || text.trim().isEmpty) return;
    final peek = ProgressPeek.of(text);
    if (!context.mounted) return;
    await _import(
      context,
      initial: text,
      caption:
          'الملف فيه ${counted(peek.words, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} '
          'و${counted(peek.lessons, one: 'درس واحد', two: 'درسين', few: 'دروس', many: 'درس')} خلصتها.',
    );
  }

  Future<void> _import(
    BuildContext context, {
    String? initial,
    String? caption,
  }) async {
    final controller = TextEditingController(text: initial ?? '');
    await masarSheet<void>(
      context,
      (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHead(
            'استيراد تقدم',
            caption: caption ?? 'الصق النص اللي نسخته من «صدّر تقدمي»',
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
        const SectionHead(
          'مهاراتك',
          caption: 'كل مهارة لوحدها، مش عدد دروس بس',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            children: [
              _skill(
                context,
                'كلمات في المراجعة',
                store.trackedWords,
                store.reviewWordCount,
              ),
              _skill(
                context,
                'قواعد (دروس خلصتها)',
                store.doneCount(lessons),
                lessons.length,
              ),
              _skill(context, 'إنتاج (تمارين)', store.skill('production'), 0),
              _skill(context, 'استماع (إملاء)', store.skill('listening'), 0),
              _skill(context, 'كتابة (مهام)', store.skill('writing'), 0),
              _skill(context, 'كلام (مهام)', store.skill('speaking'), 0),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead(
          'تذكير المراجعة',
          caption: 'إشعار من أندرويد، بيوصل والتطبيق مقفول',
        ),
        const SizedBox(height: 10),
        const ReminderCard(),
        const SizedBox(height: 18),
        const SectionHead(
          'كلماتي',
          caption: 'كلمات بتضيفها بنفسك وبتدخل المراجعة',
        ),
        const SizedBox(height: 10),
        Panel(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => MyWordsPage(store)),
          ),
          child: Row(
            children: [
              Icon(Icons.playlist_add_rounded, size: 20, color: m.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  store.ownWords.isEmpty
                      ? 'ضيف كلمة من عندك'
                      : 'كلماتك · ${counted(store.ownWords.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 20, color: m.faint),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead(
          'طول جلسة المراجعة',
          caption: 'أقصى عدد كروت في الجلسة الواحدة',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in Store.sessionCapChoices)
                    MasarButton(
                      '$choice',
                      small: true,
                      kind: store.sessionCap == choice
                          ? ButtonKind.primary
                          : ButtonKind.ghost,
                      onPressed: () => store.setSessionCap(choice),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'دلوقتي ${store.sessionCap} كارت في الجلسة. لو المستحق أكتر، الباقي بيستنى في جلسة تانية — مفيش حاجة بتضيع.',
                style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const SectionHead(
          'كلمات جديدة في اليوم',
          caption: 'الحد اللي بيدخل بيه كلام جديد على جدول المراجعة',
        ),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final choice in Store.newCardChoices)
                    MasarButton(
                      '$choice',
                      small: true,
                      kind: store.newCardsPerDay == choice
                          ? ButtonKind.primary
                          : ButtonKind.ghost,
                      onPressed: () => store.setNewCardsPerDay(choice),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'دلوقتي ${counted(store.newCardsPerDay, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} جديدة في اليوم. الكلمات اللي خلصتها من دروس بتدخل الجدول على القديم، والحد ده للكلام الجديد بس.',
                style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
              ),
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
              _row(context, 'أيام شغل ورا بعض', '${store.streak}'),
              _row(
                context,
                'ملاحظات مكتوبة',
                '${store.notes.length}',
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BackupPage(store),
                  ),
                ),
                icon: const Icon(Icons.cloud_outlined, size: 18),
                label: const Text('النسخة الاحتياطية'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => _exportFile(context),
                icon: const Icon(Icons.save_alt_rounded, size: 18),
                label: const Text('صدّر التقدم كملف'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => _exportAnki(context),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: const Text('صدّر الكلمات لـ Anki'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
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
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FavouritesPage(store),
                  ),
                ),
                icon: const Icon(Icons.star_outline_rounded, size: 18),
                label: Text(
                  store.favouriteCount == 0
                      ? 'المفضلة'
                      : 'المفضلة (${store.favouriteCount})',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => StatsPage(store),
                  ),
                ),
                icon: const Icon(Icons.bar_chart_rounded, size: 18),
                label: const Text('إحصائياتي'),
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
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => _importFile(context),
                icon: const Icon(Icons.folder_open_rounded, size: 18),
                label: const Text('استورد من ملف'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(42),
                ),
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
                'الإصدار $appVersion',
                style: TextStyle(fontSize: 11.5, color: m.faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  /// One skill: a count, and a bar when there is a total to compare against.
  Widget _skill(
    BuildContext context,
    String label,
    int value,
    int total,
  ) {
    final m = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 13, color: m.muted),
                ),
              ),
              Num(
                total > 0 ? '$value/$total' : '$value',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 5),
            Bar(total == 0 ? 0 : (value / total).clamp(0, 1), height: 5),
          ],
        ],
      ),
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
              fontWeight: FontWeight.w700,
              color: m.inkColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// The daily reminder, as a real Android notification. Everything on the card
/// is read back from the phone, so it never claims a mode the phone refused.
class ReminderCard extends StatefulWidget {
  const ReminderCard({super.key});

  @override
  State<ReminderCard> createState() => _ReminderCardState();
}

class _ReminderCardState extends State<ReminderCard> {
  ReminderStatus? status;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final next = await Reminders.status();
    if (mounted) setState(() => status = next);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    await action();
    await _load();
    if (mounted) setState(() => busy = false);
  }

  /// Changes the reminder time. The app asks with its own hour and minute
  /// fields instead of the Material dial: on a 24-hour dial the hand can sit on
  /// the inner ring's «19» while the header reads «07», and a control that
  /// disagrees with itself is worse than a plain one.
  Future<void> _pickTime(ReminderStatus state) async {
    final picked = await showModalBottomSheet<({int hour, int minute})>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) => _TimeSheet(
        hour: state.hour,
        minute: state.minute,
      ),
    );
    if (picked == null || !mounted) return;
    await _run(() async {
      await Reminders.setTime(hour: picked.hour, minute: picked.minute);
    });
    if (mounted) {
      toast(
        context,
        'التذكير بقى الساعة '
        '${picked.hour.toString().padLeft(2, '0')}:'
        '${picked.minute.toString().padLeft(2, '0')}.',
      );
    }
  }

  Future<void> _toggle(bool on) async {
    await _run(() async {
      if (!on) {
        await Reminders.disable();
        return;
      }
      final allowed = await Reminders.requestPermission();
      if (!mounted) return;
      if (!allowed) {
        toast(context, 'من غير إذن الإشعارات مفيش تذكير هيوصل. اسمح بيه من هنا.');
        return;
      }
      await Reminders.enable();
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final state = status;
    if (state == null) {
      return const Panel(child: Text('بنجهّز التذكير…'));
    }
    if (!state.available) {
      return Panel(
        child: Text(
          'الإشعارات مش متاحة على النسخة دي من التطبيق. التذكير الجوهري شغال: بطاقة في الرئيسية بعدد الكلمات المستحقة، وأول خطوة في «خطة النهاردة».',
          style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
        ),
      );
    }
    final mode = state.mode;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                state.enabled
                    ? Icons.notifications_active_rounded
                    : Icons.notifications_none_rounded,
                size: 19,
                color: state.enabled ? m.accent : m.muted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: busy ? null : () => _pickTime(state),
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'تذكير يومي الساعة ${state.timeLabel}',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.edit_outlined, size: 15, color: m.accent),
                    ],
                  ),
                ),
              ),
              Switch(value: state.enabled, onChanged: busy ? null : _toggle),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            !state.enabled
                ? 'شغّله وهيوصل إشعار من أندرويد حتى لو التطبيق مقفول.'
                : mode == 'exact'
                ? 'شغال دلوقتي بنظام: دقيق — الإشعار بيوصل في ميعاده.'
                : 'شغال دلوقتي بنظام: تقريبي — أندرويد ممكن يأخّر الإشعار شوية، لأنه مش مسموح بتوقيت دقيق على الجهاز ده.',
            style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 10),
          _ReminderLine(
            label: 'إذن الإشعارات',
            ok: state.permission,
            okText: 'مسموح',
            badText: 'مرفوض',
            action: 'اسمح',
            onPressed: () => _run(() async {
              await Reminders.requestPermission();
            }),
          ),
          _ReminderLine(
            label: 'توقيت دقيق',
            ok: state.exact,
            okText: 'مسموح',
            badText: 'تقريبي بس',
            action: 'اسمح',
            onPressed: () => _run(Reminders.requestExact),
          ),
          _ReminderLine(
            label: 'استثناء من توفير البطارية',
            ok: state.battery,
            okText: 'مستثنى',
            badText: 'لسه',
            action: 'اسمح',
            onPressed: () => _run(Reminders.requestBattery),
          ),
          if (state.enabled) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _run(Reminders.fireNow),
              icon: const Icon(Icons.notifications_active_outlined, size: 18),
              label: const Text('جرّب الإشعار دلوقتي'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(42),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'لو الإشعار مش بيوصل: من إعدادات الموبايل اسمح للتطبيق يشتغل في الخلفية، وشيل عنه توفير البطارية، ولو جهازك شاومي أو هواوي أو سامسونج شوف «Autostart» أو «Sleeping apps» وفعّل التطبيق فيها.',
              style: TextStyle(fontSize: 11.5, height: 1.7, color: m.faint),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReminderLine extends StatelessWidget {
  const _ReminderLine({
    required this.label,
    required this.ok,
    required this.okText,
    required this.badText,
    required this.action,
    required this.onPressed,
  });

  final String label;
  final bool ok;
  final String okText;
  final String badText;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 16,
            color: ok ? m.doneFg : m.warn,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: TextStyle(fontSize: 12.5, color: m.inkColor)),
          ),
          Text(
            ok ? okText : badText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: ok ? m.doneFg : m.warn,
            ),
          ),
          if (!ok) ...[
            const SizedBox(width: 6),
            TextButton(onPressed: onPressed, child: Text(action)),
          ],
        ],
      ),
    );
  }
}


/// A plain hour-and-minute sheet: two lists, no dial, so what is chosen is
/// exactly what is shown.
class _TimeSheet extends StatefulWidget {
  const _TimeSheet({required this.hour, required this.minute});

  final int hour;
  final int minute;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late int hour = widget.hour;
  late int minute = widget.minute;

  String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          const SectionHead(
            'ميعاد التذكير',
            caption: '٢٤ ساعة — الساعة والدقيقة',
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              '${_two(hour)}:${_two(minute)}',
              textDirection: TextDirection.ltr,
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: m.inkColor,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _NumberList(
                  label: 'الساعة',
                  values: [for (var i = 0; i < 24; i++) i],
                  selected: hour,
                  format: _two,
                  onPick: (value) => setState(() => hour = value),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NumberList(
                  label: 'الدقيقة',
                  values: [for (var i = 0; i < 60; i += 5) i],
                  selected: minute,
                  format: _two,
                  onPick: (value) => setState(() => minute = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MasarButton(
            'احفظ الميعاد',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () =>
                Navigator.of(context).pop((hour: hour, minute: minute)),
          ),
          ],
        ),
      ),
    );
  }
}

class _NumberList extends StatelessWidget {
  const _NumberList({
    required this.label,
    required this.values,
    required this.selected,
    required this.format,
    required this.onPick,
  });

  final String label;
  final List<int> values;
  final int selected;
  final String Function(int) format;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: m.muted)),
        const SizedBox(height: 6),
        // Every value is on screen, so the chosen one is always visible and
        // there is nothing to scroll to or misread.
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final value in values)
              InkWell(
                onTap: () => onPick(value),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: value == selected ? m.accent : m.cardAlt,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: value == selected ? m.accent : m.border,
                    ),
                  ),
                  child: Text(
                    format(value),
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: value == selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: value == selected ? m.onAccent : m.inkColor,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
