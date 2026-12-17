import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../speech.dart';

/// The two short tasks that turn a lesson into something he said and wrote:
/// a timed speaking task with the model pronunciation, and a small writing task
/// with a word counter and a checklist.
class LessonTasksPage extends StatefulWidget {
  const LessonTasksPage(this.lesson, {super.key});

  final Lesson lesson;

  @override
  State<LessonTasksPage> createState() => _LessonTasksPageState();
}

class _LessonTasksPageState extends State<LessonTasksPage> {
  static const speakSeconds = 30;

  final writing = TextEditingController();
  Timer? timer;
  int left = speakSeconds;
  bool running = false;
  bool? saidIt;

  @override
  void dispose() {
    timer?.cancel();
    writing.dispose();
    super.dispose();
  }

  String get model => widget.lesson.words
      .firstWhere(
        (word) => word.example != null && word.example!.isNotEmpty,
        orElse: () => widget.lesson.words.first,
      )
      .speakable;

  void _start() {
    timer?.cancel();
    setState(() {
      running = true;
      left = speakSeconds;
      saidIt = null;
    });
    timer = Timer.periodic(const Duration(seconds: 1), (tick) {
      if (!mounted) {
        tick.cancel();
        return;
      }
      setState(() {
        left -= 1;
        if (left <= 0) {
          tick.cancel();
          running = false;
          left = 0;
        }
      });
    });
  }

  void _stop() {
    timer?.cancel();
    setState(() {
      running = false;
      if (left == speakSeconds) left = speakSeconds;
    });
  }

  int get wordCount => writing.text
      .split(RegExp(r'\s+'))
      .where((word) => word.trim().isNotEmpty)
      .length;

  List<(String, bool)> get checklist {
    final text = writing.text.trim();
    final sentences = text
        .split(RegExp(r'[.!?]+'))
        .where((part) => part.trim().isNotEmpty)
        .length;
    return [
      ('كتبت 3 جمل على الأقل', sentences >= 3),
      ('الجملة بتبدأ بحرف كبير', text.isNotEmpty && text[0] == text[0].toUpperCase()),
      ('فيها فعل على الأقل 5 كلمات', wordCount >= 5),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final done = checklist.where((item) => item.$2).length;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'مهمة الكلام والكتابة',
            line: 'دقيقتين: قول الجملة بصوت عالي، واكتب 3 جمل.',
            eyebrow: widget.lesson.title,
          ),
          const SizedBox(height: 16),
          const SectionHead('١. الكلام', caption: 'اسمع، قول، وقيّم نفسك'),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    model,
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.5,
                      fontWeight: FontWeight.w700,
                      color: m.inkColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: MasarButton(
                        'اسمع النطق',
                        icon: Icons.volume_up_rounded,
                        expand: true,
                        onPressed: () async {
                          final spoke = await Speech.say(model);
                          if (!spoke && context.mounted) {
                            toast(context, 'مفيش صوت ألماني على الجهاز ده.');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MasarButton(
                        running ? 'وقّف' : 'ابدأ الكلام',
                        icon: running
                            ? Icons.stop_rounded
                            : Icons.mic_none_rounded,
                        expand: true,
                        onPressed: running ? _stop : _start,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Bar(1 - left / speakSeconds, height: 6)),
                    const SizedBox(width: 10),
                    Num(
                      '$left ث',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: m.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'قول الجملة بصوت عالي في الـ30 ثانية. التطبيق مش بيسجّل صوت، بيقيس الوقت وبس.',
                  style: TextStyle(fontSize: 12, height: 1.7, color: m.faint),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => saidIt = true),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                        ),
                        child: const Text('قلتها صح'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => saidIt = false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(42),
                        ),
                        child: const Text('محتاج أعيد'),
                      ),
                    ),
                  ],
                ),
                if (saidIt != null) ...[
                  const SizedBox(height: 8),
                  MixedText(
                    saidIt!
                        ? 'تمام. كررها كمان مرة قبل ما تقفل الدرس.'
                        : 'اسمع النطق تاني، وبعدين جرّب تاني بمؤقت جديد.',
                    style: TextStyle(fontSize: 12, color: m.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHead('٢. الكتابة', caption: '3 جمل بالمصري عن الدرس'),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'اكتب 3 جمل بالألماني عن ${widget.lesson.title}.',
                  style: TextStyle(fontSize: 13, height: 1.7, color: m.inkColor),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: writing,
                  minLines: 4,
                  maxLines: 8,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Ich heiße ... Ich komme aus ...',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$wordCount كلمة',
                        style: TextStyle(fontSize: 12.5, color: m.muted),
                      ),
                    ),
                    MixedText(
                      'اكتمل $done من 3',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: m.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final item in checklist)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Icon(
                          item.$2
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked,
                          size: 17,
                          color: item.$2 ? m.accent : m.faint,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.$1,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: item.$2 ? m.inkColor : m.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          MasarButton(
            'خلصت المهمتين — ارجع للدرس',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
