import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../speech.dart';
import '../store.dart';
import '../voice.dart';

/// Shadowing: he hears a sentence, says it out loud, and hears himself next to
/// the original. Nothing is scored — the point is his own ear.
class ShadowPage extends StatefulWidget {
  const ShadowPage({required this.store, required this.levelCode, super.key});

  final Store store;
  final String levelCode;

  @override
  State<ShadowPage> createState() => _ShadowPageState();
}

class _ShadowPageState extends State<ShadowPage> {
  // Made on the first recording, not when the page opens: the recorder needs
  // the phone's microphone plugin, and a page he only reads should not ask for
  // it.
  VoiceRecorder? _recorderInstance;
  VoiceRecorder get _recorder => _recorderInstance ??= VoiceRecorder();
  int? _open;
  bool _recording = false;
  bool _noVoice = false;
  String? _problem;

  /// How many sentences the page offers: enough for a sitting, not the whole
  /// level's 500 examples in one scroll.
  static const _limit = 40;

  /// The sentences he can shadow: one per word that has an example, in order.
  List<({Word word, Lesson lesson})> get _lines {
    final level = widget.store.levelByCode(widget.levelCode);
    final out = <({Word word, Lesson lesson})>[];
    final seen = <String>{};
    for (final lesson in level?.lessons ?? const <Lesson>[]) {
      for (final word in lesson.words) {
        final example = word.example ?? '';
        if (example.trim().isEmpty) continue;
        if (!seen.add(example)) continue;
        out.add((word: word, lesson: lesson));
        if (out.length >= _limit) return out;
      }
    }
    return out;
  }

  Future<void> _speak(String text) async {
    final spoke = await Speech.say(text);
    if (!mounted) return;
    setState(() => _noVoice = !spoke);
    if (!spoke) toast(context, 'مفيش صوت ألماني على الجهاز ده.');
  }

  Future<void> _record(int index) async {
    if (_recording) {
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _problem = path == null ? 'التسجيل ما اتحفظش.' : null;
      });
      return;
    }
    if (!await _recorder.canRecord) {
      if (!mounted) return;
      setState(() => _problem = 'التطبيق محتاج إذن المايك.');
      return;
    }
    final started = await _recorder.start();
    if (!mounted) return;
    setState(() {
      _recording = started;
      _open = index;
      _problem = started ? null : 'مقدرناش نبدأ التسجيل.';
    });
  }

  Future<void> _playBack() async {
    final played = await _recorder.playLast();
    if (!mounted) return;
    if (!played) toast(context, 'لسه ما سجلتش حاجة.');
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final lines = _lines;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'ترديد',
            line: 'اسمع الجملة، قولها بصوتك، وبعدها اسمع نفسك جنب الأصل.',
            eyebrow: 'مسار ألماني · ${widget.levelCode}',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  counted(
                    lines.length,
                    one: 'جملة واحدة تتردد',
                    two: 'جملتين تترددا',
                    few: 'جمل تتردد',
                    many: 'جملة تتردد',
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _noVoice
                      ? 'الجهاز ده مفيهوش صوت ألماني، فتقدر تقرا الجملة وتسمع نفسك بس.'
                      : 'الجمل من كلمات المستوى ده، بصوت ألماني من الجهاز.',
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
                if (_problem != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _problem!,
                    style: TextStyle(fontSize: 11.5, color: m.warn),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < lines.length; i++) ...[
            _Line(
              index: i,
              word: lines[i].word,
              open: _open == i,
              recording: _recording && _open == i,
              onSpeak: () => _speak(lines[i].word.example!),
              onRecord: () => _record(i),
              onPlayBack: _playBack,
              onOpen: () => setState(() => _open = _open == i ? null : i),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.index,
    required this.word,
    required this.open,
    required this.recording,
    required this.onSpeak,
    required this.onRecord,
    required this.onPlayBack,
    required this.onOpen,
  });

  final int index;
  final Word word;
  final bool open;
  final bool recording;
  final VoidCallback onSpeak;
  final VoidCallback onRecord;
  final VoidCallback onPlayBack;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            word.example ?? '',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            style: TextStyle(
              fontSize: 14,
              height: 1.8,
              color: m.inkColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            word.exampleAr ?? word.ar,
            style: TextStyle(fontSize: 12, color: m.muted),
          ),
          if (open) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                MasarButton(
                  'اسمع الأصل',
                  small: true,
                  icon: Icons.volume_up_rounded,
                  onPressed: onSpeak,
                ),
                MasarButton(
                  recording ? 'وقّف التسجيل' : 'سجّل صوتك',
                  small: true,
                  kind: recording ? ButtonKind.primary : ButtonKind.ghost,
                  icon: recording ? Icons.stop_rounded : Icons.mic_rounded,
                  onPressed: onRecord,
                ),
                MasarButton(
                  'اسمع نفسك',
                  small: true,
                  icon: Icons.play_arrow_rounded,
                  onPressed: onPlayBack,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
