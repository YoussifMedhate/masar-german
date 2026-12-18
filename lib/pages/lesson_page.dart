import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../design.dart';
import '../model.dart';
import '../store.dart';
import 'book_pages_page.dart';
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


/// The lesson's own pages in the printed book of its level.
class _BookPanel extends StatelessWidget {
  const _BookPanel({
    required this.levelCode,
    required this.book,
    required this.onOpen,
  });

  final String levelCode;
  final BookRange book;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      onTap: onOpen,
      child: Row(
        children: [
          Icon(Icons.menu_book_rounded, size: 20, color: m.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'الحصة في كتاب $levelCode المطبوع',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${book.label} · افتحها من هنا',
                  style: TextStyle(fontSize: 11.5, color: m.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_left_rounded, size: 20, color: m.faint),
        ],
      ),
    );
  }
}

class LessonPage extends StatefulWidget {
  const LessonPage(this.store, this.lesson, {super.key});

  final Store store;
  final Lesson lesson;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  late int _session;

  Store get store => widget.store;
  Lesson get lesson => widget.lesson;

  @override
  void initState() {
    super.initState();
    _session = lesson.firstOpenSession(store.doneSessions);
  }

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
    final sessions = lesson.sessions;
    final split = sessions.length > 1;
    final current = sessions[_session.clamp(0, sessions.length - 1)];
    final watched = store.watchedCountOf(lesson);
    final sessionsDone = store.sessionsDoneOf(lesson);
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            lesson.title,
            line: lesson.goal,
            eyebrow: 'الدرس ${lesson.number} · ${lesson.subtitle}',
          ),
          if (lesson.book case final book?) ...[
            const SizedBox(height: 12),
            _BookPanel(
              levelCode: lesson.id.split('-').first.toUpperCase(),
              book: book,
              onOpen: () => openBookPages(
                context,
                levelCode: lesson.id.split('-').first.toUpperCase(),
                range: book,
              ),
            ),
          ],
          if (split) ...[
            const SizedBox(height: 12),
            _SessionStrip(
              sessions: sessions,
              current: current.index,
              isDone: (index) => store.sessionDone(lesson.id, index),
              onPick: (index) => setState(() => _session = index),
            ),
            const SizedBox(height: 8),
            Text(
              'الدرس مقسوم ${sessions.length == 2 ? 'حصتين' : '${sessions.length} حصص'}، '
              'كل حصة لحد $sessionMinutesLabel. '
              '${sessionsDone == 0 ? 'لسه ما خلصتش ولا حصة.' : 'خلصت $sessionsDone من ${sessions.length}.'}',
              style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
            ),
          ],
          const SizedBox(height: 14),
          if (current.videos.isNotEmpty) ...[
            SectionHead(
              'الفيديو',
              caption:
                  '${counted(current.videos.length, one: 'فيديو واحد', two: 'فيديوهين', few: 'فيديوهات', many: 'فيديو')} · '
                  '${_minutesOf(current)} من الشرح · '
                  'شفت $watched من ${lesson.videos.length}',
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < current.videos.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _VideoPanel(
                video: current.videos[i],
                primary: current.videos[i].id == lesson.mainVideo.id,
                watched: store.videoWatched(lesson.id, current.videos[i].id),
                onToggle: () => store.setVideoWatched(
                  lesson.id,
                  current.videos[i].id,
                  !store.videoWatched(lesson.id, current.videos[i].id),
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
          if (current.notes.isNotEmpty) ...[
            SectionHead(
              'قواعد الدرس',
              caption: split
                  ? 'بالعربي، والألماني زي ما هو · ${current.notes.length} من ${lesson.notes.length}'
                  : 'بالعربي، والألماني زي ما هو',
            ),
            const SizedBox(height: 10),
            for (final note in current.notes) ...[
              _NotePanel(note: note),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 12),
          ],
          if (current.words.isNotEmpty) ...[
            SectionHead(
              'كلمات الدرس',
              caption: split
                  ? '${current.words.length} من ${lesson.words.length} كلمة في الحصة ديه'
                  : unseen == 0
                  ? '${lesson.words.length} كلمة — كلهم دخلوا المراجعة'
                  : '${lesson.words.length} كلمة · $unseen لسه جديدة',
            ),
            const SizedBox(height: 10),
            for (final word in current.words) ...[
              _WordRow(word: word, store: widget.store),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 16),
          ],
          if (split) ...[
            MasarButton(
              store.sessionDone(lesson.id, current.index)
                  ? 'الحصة ديه خلصت'
                  : 'خلصت الحصة ديه',
              icon: store.sessionDone(lesson.id, current.index)
                  ? Icons.check_circle_rounded
                  : Icons.done_all_rounded,
              kind: store.sessionDone(lesson.id, current.index)
                  ? ButtonKind.ghost
                  : ButtonKind.primary,
              expand: true,
              onPressed: store.sessionDone(lesson.id, current.index)
                  ? null
                  : () async {
                      final index = current.index;
                      await store.markSessionDone(lesson.id, index);
                      if (!context.mounted) return;
                      if (index < sessions.length - 1) {
                        setState(() => _session = index + 1);
                        toast(
                          context,
                          'الحصة ${index + 1} خلصت. الجاية الحصة ${index + 2}.',
                        );
                      } else {
                        toast(context, 'خلصت كل حصص الدرس.');
                      }
                    },
            ),
            const SizedBox(height: 16),
          ],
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

/// The sitting length the split aims for, written once so the copy and the
/// split can never drift apart.
final sessionMinutesLabel = '${Lesson.sessionTarget} دقيقة';

String _minutesOf(LessonSession session) {
  final seconds = session.videos.fold(0, (sum, video) => sum + video.seconds);
  return '${(seconds / 60).round()} دقيقة';
}

/// The sittings of a long lesson, as chips he can jump between.
class _SessionStrip extends StatelessWidget {
  const _SessionStrip({
    required this.sessions,
    required this.current,
    required this.isDone,
    required this.onPick,
  });

  final List<LessonSession> sessions;
  final int current;
  final bool Function(int) isDone;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final session in sessions)
          MasarButton(
            'الحصة ${session.index + 1}',
            icon: isDone(session.index) ? Icons.check_rounded : null,
            small: true,
            kind: session.index == current
                ? ButtonKind.primary
                : ButtonKind.ghost,
            onPressed: () => onPick(session.index),
          ),
      ],
    );
  }
}

class _VideoPanel extends StatelessWidget {
  const _VideoPanel({
    required this.video,
    required this.primary,
    required this.watched,
    required this.onToggle,
  });

  final Video video;
  final bool primary;
  final bool watched;
  final VoidCallback onToggle;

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
                  watched ? Icons.check_rounded : Icons.play_arrow_rounded,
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
                        if (watched) ...[
                          const SizedBox(width: 6),
                          const Pill('شفت الفيديو', tone: Tone.done, dense: true),
                        ],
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
              const SizedBox(width: 8),
              MasarButton(
                watched ? 'شيل علامة المشاهدة' : 'علّم إنك شفته',
                icon: watched
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                small: true,
                kind: watched ? ButtonKind.quiet : ButtonKind.ghost,
                onPressed: onToggle,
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
              fontWeight: FontWeight.w700,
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
  const _WordRow({required this.word, required this.store});

  final Word word;
  final Store store;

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
              SpeakButton(word.de),
              IconButton(
                onPressed: () => store.toggleFavourite(word),
                tooltip: store.isFavourite(word)
                    ? 'شيلها من المفضلة'
                    : 'ضيفها للمفضلة',
                visualDensity: VisualDensity.compact,
                iconSize: 19,
                icon: Icon(
                  store.isFavourite(word)
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: store.isFavourite(word) ? m.accent : m.muted,
                ),
              ),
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
