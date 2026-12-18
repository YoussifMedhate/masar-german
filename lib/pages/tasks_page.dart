import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../speech.dart';
import '../store.dart';
import '../voice.dart';

/// The two short tasks that turn a lesson into something he said and wrote:
/// a timed speaking task where he hears the model, records himself and plays it
/// back, and a small writing task with a word counter and a checklist.
class LessonTasksPage extends StatefulWidget {
  const LessonTasksPage(this.lesson, {this.voice, this.store, super.key});

  final Lesson lesson;

  /// When given, finishing the tasks counts towards his skill practice.
  final Store? store;

  /// Only tests pass this, to stand in for the microphone.
  final VoiceRecorder? voice;

  @override
  State<LessonTasksPage> createState() => _LessonTasksPageState();
}

class _LessonTasksPageState extends State<LessonTasksPage> {
  static const speakSeconds = 30;

  final writing = TextEditingController();
  late final VoiceRecorder voice = widget.voice ?? VoiceRecorder();
  Timer? timer;
  int left = speakSeconds;
  bool recording = false;
  bool hasRecording = false;
  String? notice;
  bool? saidIt;
  bool showSpeakModel = false;
  bool showWriteModel = false;

  @override
  void dispose() {
    timer?.cancel();
    writing.dispose();
    voice.dispose();
    super.dispose();
  }

  Word get modelWord => widget.lesson.words.firstWhere(
    (word) => word.example != null && word.example!.isNotEmpty,
    orElse: () => widget.lesson.words.first,
  );

  String get model => modelWord.speakable;

  String get modelGloss => modelWord.exampleAr ?? modelWord.ar;

  /// One valid answer to the writing prompt: three real sentences from this
  /// lesson's own words, each with its Arabic meaning.
  List<(String, String)> get writingModel {
    final out = <(String, String)>[];
    for (final word in widget.lesson.words) {
      final example = word.example;
      if (example == null || example.trim().isEmpty) continue;
      out.add((example, word.exampleAr ?? word.ar));
      if (out.length == 3) break;
    }
    return out;
  }

  Future<void> _startRecording() async {
    timer?.cancel();
    final started = await voice.start();
    if (!mounted) return;
    if (!started) {
      setState(() {
        notice = 'مقدرناش نفتح الميكروفون. اتأكد إنك سمحت للتطبيق بالميكروفون.';
        recording = false;
      });
      return;
    }
    setState(() {
      recording = true;
      left = speakSeconds;
      saidIt = null;
      notice = null;
    });
    timer = Timer.periodic(const Duration(seconds: 1), (tick) async {
      if (!mounted) {
        tick.cancel();
        return;
      }
      setState(() => left -= 1);
      if (left <= 0) {
        tick.cancel();
        await _stopRecording();
      }
    });
  }

  Future<void> _stopRecording() async {
    timer?.cancel();
    final path = await voice.stop();
    if (!mounted) return;
    setState(() {
      recording = false;
      if (left < 0) left = 0;
      hasRecording = path != null;
      if (path == null) {
        notice = 'التسجيل ما اتسجلش. جرّب تاني، ولو اتكرر قول لنا.';
      }
    });
  }

  Future<void> _finish() async {
    if (wordCount >= 5) await widget.store?.bumpSkill('writing');
    if (saidIt == true) await widget.store?.bumpSkill('speaking');
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _playback() async {
    final played = await voice.playLast();
    if (!mounted) return;
    if (!played) {
      setState(() => notice = 'مقدرناش نشغّل التسجيل. جرّب تسجّل تاني.');
    }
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
      ('أول جملة بتبدأ بحرف كبير', text.isNotEmpty && text[0] == text[0].toUpperCase()),
      ('الجمل فيها 5 كلمات على الأقل', wordCount >= 5),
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
            line: 'دقيقتين: اسمع الجملة، سجّل نفسك، واكتب 3 جمل.',
            eyebrow: widget.lesson.title,
          ),
          const SizedBox(height: 16),
          const SectionHead('١. الكلام', caption: 'اسمع، سجّل، واسمعه على نفسك'),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSpeakModel) ...[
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
                  const SizedBox(height: 6),
                  Text(
                    modelGloss,
                    style: TextStyle(fontSize: 12.5, height: 1.6, color: m.muted),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'واحدة من إجابات كتير — مش الجملة الوحيدة اللي تنفع.',
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: m.faint),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Text(
                    'اسمع الجملة الأول، قولها بصوت عالي، وبعدين شوف النص وقارن.',
                    style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => showSpeakModel = true),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('شوف إجابة نموذجية'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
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
                        recording
                            ? 'وقّف التسجيل'
                            : hasRecording
                            ? 'سجّل تاني'
                            : 'سجّل نفسك',
                        icon: recording
                            ? Icons.stop_rounded
                            : Icons.mic_none_rounded,
                        expand: true,
                        onPressed: recording
                            ? _stopRecording
                            : _startRecording,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Bar(1 - left / speakSeconds, height: 6)),
                    const SizedBox(width: 10),
                    MixedText(
                      recording
                          ? 'بيسجّل · $left ث'
                          : hasRecording
                          ? 'التسجيل جاهز'
                          : '$left ث',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: recording ? m.accent : m.muted,
                      ),
                    ),
                  ],
                ),
                if (hasRecording) ...[
                  const SizedBox(height: 10),
                  MasarButton(
                    'اسمع تسجيلك',
                    icon: Icons.play_arrow_rounded,
                    expand: true,
                    onPressed: _playback,
                  ),
                ],
                if (notice != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    notice!,
                    style: TextStyle(fontSize: 12, height: 1.7, color: m.warn),
                  ),
                ],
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
                        ? 'تمام. اسمع تسجيلك مرة كمان وقارنه بالنطق الأصلي.'
                        : 'اسمع النطق تاني، وبعدين سجّل من جديد.',
                    style: TextStyle(fontSize: 12, color: m.muted),
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'التسجيل جديد في النسخة دي. لو الميكروفون أو التسجيل مشتغلش عندك، قول لنا وإحنا نصلحه.',
                  style: TextStyle(fontSize: 12, height: 1.7, color: m.faint),
                ),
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
                MixedText(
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
                        counted(wordCount, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة'),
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
                const SizedBox(height: 4),
                if (showWriteModel) ...[
                  for (final line in writingModel) ...[
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        line.$1,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.6,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line.$2,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.6,
                        color: m.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    'واحدة من إجابات كتير — جمل من الدرس ده، ومش لازم تكتب نفسها.',
                    style: TextStyle(fontSize: 11.5, height: 1.6, color: m.faint),
                  ),
                ] else
                  OutlinedButton.icon(
                    onPressed: writingModel.isEmpty
                        ? null
                        : () => setState(() => showWriteModel = true),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('شوف إجابة نموذجية'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(42),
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
            onPressed: _finish,
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
