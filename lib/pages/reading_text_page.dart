import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../reading.dart';
import '../speech.dart';
import '../store.dart';

/// One graded text: the text itself, then its comprehension questions, then
/// what the answers say about him — scored by the pass mark, with the reason
/// behind every answer printed.
class ReadingTextPage extends StatefulWidget {
  const ReadingTextPage({required this.store, required this.text, super.key});

  final Store store;
  final ReadingText text;

  @override
  State<ReadingTextPage> createState() => _ReadingTextPageState();
}

class _ReadingTextPageState extends State<ReadingTextPage> {
  /// The choice he made for each question, null until he answers it.
  late final List<int?> _picked = List<int?>.filled(
    widget.text.questions.length,
    null,
  );
  bool _checked = false;
  bool _speaking = false;
  bool _noVoice = false;

  int get _correct {
    var count = 0;
    for (var i = 0; i < widget.text.questions.length; i++) {
      if (_picked[i] == widget.text.questions[i].answer) count += 1;
    }
    return count;
  }

  bool get _allAnswered => _picked.every((choice) => choice != null);

  Future<void> _speak() async {
    if (_speaking) {
      if (mounted) setState(() => _speaking = false);
      return;
    }
    setState(() {
      _speaking = true;
      _noVoice = false;
    });
    final spoke = await Speech.say(widget.text.text);
    if (!mounted) return;
    setState(() {
      _speaking = false;
      _noVoice = !spoke;
    });
    if (!spoke) {
      toast(context, 'مفيش صوت ألماني على الجهاز ده.');
    }
  }

  Future<void> _check() async {
    setState(() => _checked = true);
    await widget.store.recordReading(
      widget.text.id,
      correct: _correct,
      total: widget.text.questions.length,
    );
  }

  void _again() {
    setState(() {
      for (var i = 0; i < _picked.length; i++) {
        _picked[i] = null;
      }
      _checked = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final text = widget.text;
    final total = text.questions.length;
    final result = ReadingResult(
      correct: _correct,
      total: total,
      at: widget.store.now,
    );
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            text.title,
            line: text.titleDe,
            eyebrow: '${text.levelCode} · ${text.isListening ? 'سمع' : 'قراية'}',
          ),
          const SizedBox(height: 12),
          if (text.isListening) ...[
            Panel(
              onTap: _speak,
              child: Row(
                children: [
                  Icon(
                    _speaking
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_fill_rounded,
                    size: 24,
                    color: m.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _speaking ? 'بيتكلم… اضغط توقّف' : 'اسمع النص',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: m.inkColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _noVoice
                              ? 'الجهاز ده مفيهوش صوت ألماني. النص مكتوب تحت لو حبيت تقراه.'
                              : 'بصوت ألماني من الجهاز، وبسرعة مناسبة للمبتدي.',
                          style: TextStyle(
                            fontSize: 11.5,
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
            const SizedBox(height: 12),
          ],
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in text.lines) ...[
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      line,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.9,
                        color: m.inkColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHead(
            'أسئلة الفهم',
            caption: counted(
              total,
              one: 'سؤال واحد',
              two: 'سؤالين',
              few: 'أسئلة',
              many: 'سؤالًا',
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < total; i++) ...[
            _QuestionPanel(
              index: i,
              question: text.questions[i],
              picked: _picked[i],
              checked: _checked,
              onPick: (choice) => setState(() => _picked[i] = choice),
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          if (!_checked)
            FilledButton(
              onPressed: _allAnswered ? _check : null,
              child: Text(
                _allAnswered
                    ? 'صحّح الإجابات'
                    : 'جاوب كل الأسئلة الأول (${_picked.where((c) => c != null).length} من $total)',
              ),
            )
          else ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'نتيجتك ${result.label}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: m.inkColor,
                          ),
                        ),
                      ),
                      Pill(
                        result.passed ? 'فوق 60%' : 'تحت 60%',
                        tone: result.passed ? Tone.done : Tone.warn,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    readingPassRule,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.7,
                      color: m.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _again,
                    child: const Text('جرّب تاني'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuestionPanel extends StatelessWidget {
  const _QuestionPanel({
    required this.index,
    required this.question,
    required this.picked,
    required this.checked,
    required this.onPick,
  });

  final int index;
  final ReadingQuestion question;
  final int? picked;
  final bool checked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final right = picked == question.answer;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${index + 1}. ${question.question}',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    height: 1.6,
                    color: m.inkColor,
                  ),
                ),
              ),
              if (checked)
                Pill(
                  right ? 'صح' : 'غلط',
                  tone: right ? Tone.done : Tone.warn,
                  dense: true,
                ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < question.options.length; i++) ...[
            _Option(
              label: question.options[i],
              selected: picked == i,
              // After checking, the right answer is marked even when he missed
              // it, and a wrong pick of his own stays visible.
              correct: checked && i == question.answer,
              wrong: checked && picked == i && i != question.answer,
              onTap: checked ? null : () => onPick(i),
            ),
            const SizedBox(height: 6),
          ],
          if (checked) ...[
            const SizedBox(height: 4),
            Text(
              question.why,
              style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.selected,
    required this.correct,
    required this.wrong,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool correct;
  final bool wrong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final (border, fill, ink) = correct
        ? (m.accent, m.accentSoft, m.accentInk)
        : wrong
        ? (m.warn, m.warnSoft, m.warn)
        : selected
        ? (m.accent, m.accentSoft, m.accentInk)
        : (m.border, m.card, m.inkColor);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  fontWeight: selected || correct ? FontWeight.w700 : null,
                  color: ink,
                ),
              ),
            ),
            if (correct)
              Icon(Icons.check_rounded, size: 16, color: ink)
            else if (wrong)
              Icon(Icons.close_rounded, size: 16, color: ink),
          ],
        ),
      ),
    );
  }
}
