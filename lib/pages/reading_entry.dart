import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../reading.dart';
import '../store.dart';
import 'reading_page.dart';

/// The way into the graded texts from the level page: how many there are, and
/// how many he has already done.
class ReadingEntry extends StatelessWidget {
  const ReadingEntry({required this.store, required this.levelCode, super.key});

  final Store store;
  final String levelCode;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return FutureBuilder<Map<String, List<ReadingText>>>(
      future: readingTexts(),
      builder: (context, snapshot) {
        final texts = snapshot.data?[levelCode.toUpperCase()] ?? const [];
        if (texts.isEmpty) return const SizedBox.shrink();
        final done = texts.where((text) => store.reading.containsKey(text.id));
        return Panel(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ReadingPage(
                store: store,
                levelCode: levelCode.toUpperCase(),
                texts: texts,
              ),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.article_outlined, size: 20, color: m.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'قراية وسمع',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${counted(texts.length, one: 'نص واحد', two: 'نصين', few: 'نصوص', many: 'نصًا')} بمستوى $levelCode · '
                      'خلصت ${counted(done.length, one: 'واحد', two: 'اتنين', few: 'منهم', many: 'منهم')}',
                      style: TextStyle(fontSize: 11.5, color: m.muted),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_left_rounded, size: 20, color: m.faint),
            ],
          ),
        );
      },
    );
  }
}
