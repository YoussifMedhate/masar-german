import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../reading.dart';
import '../store.dart';
import 'reading_text_page.dart';

/// The graded texts of one level: reading and listening, each with the score
/// from his last attempt.
class ReadingPage extends StatelessWidget {
  const ReadingPage({
    required this.store,
    required this.levelCode,
    required this.texts,
    super.key,
  });

  final Store store;
  final String levelCode;
  final List<ReadingText> texts;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final reading = texts.where((text) => !text.isListening).toList();
    final listening = texts.where((text) => text.isListening).toList();
    final done = texts.where((text) => store.reading.containsKey(text.id));
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'قراية وسمع',
            line: 'نصوص بمستوى $levelCode، وبعد كل نص أسئلة فهم بتتصحح لوحدها.',
            eyebrow: 'مسار ألماني · $levelCode',
          ),
          const SizedBox(height: 12),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${counted(texts.length, one: 'نص واحد', two: 'نصين', few: 'نصوص', many: 'نصًا')} · '
                  'خلصت ${counted(done.length, one: 'واحد', two: 'اتنين', few: 'منهم', many: 'منهم')}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  readingPassRule,
                  style: TextStyle(fontSize: 11.5, height: 1.7, color: m.muted),
                ),
              ],
            ),
          ),
          if (reading.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHead('قراية', caption: 'تقرا النص وتجاوب'),
            const SizedBox(height: 10),
            for (final text in reading) ...[
              _TextRow(store: store, text: text),
              const SizedBox(height: 8),
            ],
          ],
          if (listening.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionHead('سمع', caption: 'تسمع النص بصوت ألماني وتجاوب'),
            const SizedBox(height: 10),
            for (final text in listening) ...[
              _TextRow(store: store, text: text),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

class _TextRow extends StatelessWidget {
  const _TextRow({required this.store, required this.text});

  final Store store;
  final ReadingText text;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final result = store.reading[text.id];
    return Panel(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ReadingTextPage(store: store, text: text),
        ),
      ),
      child: Row(
        children: [
          Icon(
            text.isListening ? Icons.headphones_rounded : Icons.menu_book_rounded,
            size: 20,
            color: m.accent,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${text.titleDe} · '
                  '${counted(text.questions.length, one: 'سؤال واحد', two: 'سؤالين', few: 'أسئلة', many: 'سؤالًا')}',
                  style: TextStyle(fontSize: 11.5, color: m.muted),
                ),
              ],
            ),
          ),
          if (result != null)
            Pill(
              result.passed ? 'عدّى' : 'تحت 60%',
              tone: result.passed ? Tone.done : Tone.warn,
            ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_left_rounded, size: 20, color: m.faint),
        ],
      ),
    );
  }
}
