import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design.dart';
import '../model.dart';
import '../speech.dart';
import '../store.dart';
import 'practice_page.dart';
import 'tasks_page.dart';
import 'recall_page.dart';

void openLesson(BuildContext context, Store store, Lesson lesson) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => LessonPage(store, lesson)),
  );
}

/// The videos open in the YouTube app, where the learner already watches them.
Future<void> openVideo(BuildContext context, String url) async {
  try {
    final opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      toast(context, 'مقدرناش نفتح يوتيوب على الجهاز.');
    }
  } catch (_) {
    if (context.mounted) toast(context, 'مقدرناش نفتح يوتيوب على الجهاز.');
  }
}

class LessonPage extends StatelessWidget {
  const LessonPage(this.store, this.lesson, {super.key});

  final Store store;
  final Lesson lesson;

  /// His own notes on this lesson, kept with his progress.
  Future<void> _openNotes(BuildContext context) async {
    final controller = TextEditingController(text: store.note(lesson.id));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHead(
                'ملاحظاتي',
                caption: 'أي حاجة عايز تفتكرها من الدرس ده',
              ),
              const SizedBox(height: 10),
              TextField(
                controller: controller,
                minLines: 3,
                maxLines: 8,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'مثال: الفرق بين sein و haben لسه بيلخبطني.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              MasarButton(
                'احفظ الملاحظة',
                icon: Icons.check_rounded,
                expand: true,
                onPressed: () async {
                  await store.setNote(lesson.id, controller.text);
                  if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _recall(BuildContext context) async {
    final finished = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => RecallPage(store, lesson)),
    );
    if (finished == true && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final done = store.isDone(lesson.id);
    final unseen = store.newWordsOf(lesson).length;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            lesson.title,
            line: lesson.goal,
            eyebrow: 'الدرس ${lesson.number} · ${lesson.subtitle}',
          ),
          const SizedBox(height: 14),
          SectionHead(
            'الفيديو',
            caption: '${lesson.videos.length} فيديو · ${lesson.length} من الشرح',
          ),
          const SizedBox(height: 10),
          _VideoPanel(video: lesson.mainVideo, primary: true),
          for (final video in lesson.videos.skip(1)) ...[
            const SizedBox(height: 8),
            _VideoPanel(video: video, primary: false),
          ],
          const SizedBox(height: 20),
          const SectionHead(
            'قواعد الدرس',
            caption: 'بالعربي، والألماني زي ما هو',
          ),
          const SizedBox(height: 10),
          for (final note in lesson.notes) ...[
            _NotePanel(note: note),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          SectionHead(
            'كلمات الدرس',
            caption: unseen == 0
                ? '${lesson.words.length} كلمة — كلهم دخلوا المراجعة'
                : '${lesson.words.length} كلمة · $unseen لسه جديدة',
          ),
          const SizedBox(height: 10),
          for (final word in lesson.words) ...[
            _WordRow(word: word),
            const SizedBox(height: 6),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _openNotes(context),
            icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
            label: Text(
              store.note(lesson.id).isEmpty
                  ? 'ملاحظاتي على الدرس'
                  : 'ملاحظاتي على الدرس (مكتوبة)',
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => PracticePage(store, lesson),
              ),
            ),
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: const Text('تمرين إنتاج — اكتب وسمّع'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<bool>(
                builder: (_) => LessonTasksPage(lesson, store: store),
              ),
            ),
            icon: const Icon(Icons.record_voice_over_outlined, size: 18),
            label: const Text('مهمة الكلام والكتابة'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
          ),
          const SizedBox(height: 10),
          MasarButton(
            !done
                ? 'خلصت الدرس — اختبرني'
                : unseen > 0
                ? 'اختبرني على $unseen كلمة جديدة'
                : 'اختبرني على كلمات الدرس تاني',
            icon: Icons.checklist_rounded,
            expand: true,
            onPressed: () => _recall(context),
          ),
          const SizedBox(height: 8),
          Text(
            !done
                ? 'الاختبار 8 أسئلة عشوائية من كلمات الدرس. اللي تجاوب عليه صح بيدخل جدول المراجعة، واللي ما اتسألش بيفضل جديد.'
                : unseen > 0
                ? 'لسه $unseen كلمة ما اتسألتش. اختبرهم عشان يدخلوا جدول المراجعة.'
                : 'الدرس متسجل إنك خلصته. الاختبار بيعيد ترتيب مواعيد كلماته.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _VideoPanel extends StatelessWidget {
  const _VideoPanel({required this.video, required this.primary});

  final Video video;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      onTap: () => openVideo(context, video.url),
      color: primary ? m.cardAlt : m.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: primary ? m.accent : m.card,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 22,
                  color: primary ? m.onAccent : m.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MixedText(
                      video.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.6,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Pill(
                          primary ? 'الفيديو الأساسي' : 'فيديو إضافي',
                          tone: primary ? Tone.accent : Tone.plain,
                          dense: true,
                        ),
                        const SizedBox(width: 6),
                        Num(
                          video.length,
                          style: TextStyle(fontSize: 11.5, color: m.faint),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              MasarButton(
                'اتفرج على يوتيوب',
                icon: Icons.open_in_new_rounded,
                small: true,
                kind: primary ? ButtonKind.primary : ButtonKind.ghost,
                onPressed: () => openVideo(context, video.url),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotePanel extends StatelessWidget {
  const _NotePanel({required this.note});

  final Note note;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            note.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: m.accentInk,
            ),
          ),
          const SizedBox(height: 6),
          for (final line in note.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(top: 9, left: 8),
                    decoration: BoxDecoration(
                      color: m.borderStrong,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: MixedText(
                      line,
                      style: TextStyle(
                        fontSize: 12.8,
                        height: 1.85,
                        color: m.inkColor,
                      ),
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

class _WordRow extends StatelessWidget {
  const _WordRow({required this.word});

  final Word word;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              IconButton(
                onPressed: () async {
                  final spoke = await Speech.say(word.speakable);
                  if (!spoke && context.mounted) {
                    toast(context, 'مفيش صوت ألماني على الجهاز ده.');
                  }
                },
                icon: Icon(Icons.volume_up_rounded, size: 18, color: m.accent),
                tooltip: 'اسمع النطق',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ],
          ),
          if (word.example != null) ...[
            const SizedBox(height: 5),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                word.example!,
                textAlign: TextAlign.left,
                style: TextStyle(fontSize: 12, color: m.accentInk),
              ),
            ),
            if (word.exampleAr != null)
              Text(
                word.exampleAr!,
                style: TextStyle(fontSize: 11.5, height: 1.6, color: m.faint),
              ),
          ],
          for (final detail in word.details) ...[
            const SizedBox(height: 3),
            MixedText(
              detail,
              style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
            ),
          ],
          for (final phrase in word.redemittel) ...[
            const SizedBox(height: 3),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                phrase,
                textAlign: TextAlign.left,
                style: TextStyle(fontSize: 11.5, color: m.faint),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
