import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../export.dart';
import '../model.dart';
import '../store.dart';
import 'lesson_page.dart';

/// One search box over every word and every grammar note in the three levels.
class SearchPage extends StatefulWidget {
  const SearchPage(this.store, {super.key});

  final Store store;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final query = TextEditingController();

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  String get text => query.text.trim().toLowerCase();

  List<({Lesson lesson, Word word})> get wordHits {
    if (text.isEmpty) return const [];
    final hits = <({Lesson lesson, Word word})>[];
    for (final lesson in widget.store.reviewLessons) {
      for (final word in lesson.words) {
        final haystack = [
          word.de,
          word.ar,
          word.example ?? '',
          word.exampleAr ?? '',
          word.plural ?? '',
          ...word.redemittel,
        ].join(' ');
        // Normalised on both sides: «الميعاد» finds «المعاد», and «strasse»
        // finds «Straße».
        if (matchesSearch(haystack, text)) {
          hits.add((lesson: lesson, word: word));
        }
      }
    }
    return hits;
  }

  List<({Lesson lesson, Note note})> get noteHits {
    if (text.isEmpty) return const [];
    final hits = <({Lesson lesson, Note note})>[];
    for (final lesson in widget.store.reviewLessons) {
      for (final note in lesson.notes) {
        final haystack = [note.title, ...note.lines].join(' ');
        if (matchesSearch(haystack, text)) {
          hits.add((lesson: lesson, note: note));
        }
      }
    }
    return hits;
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final words = wordHits;
    final notes = noteHits;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'بحث',
            line: 'دوّر في كل الكلمات والقواعد في التلات مستويات',
            eyebrow: text.isEmpty
                ? 'اكتب كلمة'
                : '${counted(words.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')} · ${counted(notes.length, one: 'قاعدة واحدة', two: 'قاعدتين', few: 'قواعد', many: 'قاعدة')}',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: query,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'مثال: helfen أو الجمع أو Perfekt',
              prefixIcon: Icon(Icons.search_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (text.isNotEmpty && words.isEmpty && notes.isEmpty)
            const EmptyPanel(
              'مفيش نتيجة',
              'جرّب كلمة ألماني أو عربي، أو كلمة من شرح القاعدة.',
              icon: Icons.search_off_rounded,
            ),
          if (words.isNotEmpty) ...[
            SectionHead(
              'كلمات',
              caption: counted(
                words.length,
                one: 'كلمة واحدة',
                two: 'كلمتين',
                few: 'كلمات',
                many: 'كلمة',
              ),
            ),
            const SizedBox(height: 10),
            for (final hit in words.take(30)) ...[
              Panel(
                onTap: () => openLesson(context, widget.store, hit.lesson),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              hit.word.de,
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
                            hit.word.ar,
                            textAlign: TextAlign.left,
                            style: TextStyle(fontSize: 13, color: m.muted),
                          ),
                        ),
                        SpeakButton(hit.word.de, size: 16),
                      ],
                    ),
                    if ((hit.word.ipa ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IpaLine(hit.word.ipa),
                      ),
                    ],
                    if (hit.word.example != null) ...[
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          hit.word.example!,
                          textAlign: TextAlign.left,
                          style: TextStyle(fontSize: 11.5, color: m.accentInk),
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    MixedText(
                      '${hit.lesson.id.toUpperCase()} — ${hit.lesson.title}',
                      style: TextStyle(fontSize: 11, color: m.faint),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 12),
          ],
          if (notes.isNotEmpty) ...[
            SectionHead(
              'قواعد',
              caption: counted(
                notes.length,
                one: 'قاعدة واحدة',
                two: 'قاعدتين',
                few: 'قواعد',
                many: 'قاعدة',
              ),
            ),
            const SizedBox(height: 10),
            for (final hit in notes.take(15)) ...[
              Panel(
                onTap: () => openLesson(context, widget.store, hit.lesson),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MixedText(
                      hit.note.title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: m.inkColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    for (final line in hit.note.lines.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: MixedText(
                          line,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: m.muted,
                          ),
                        ),
                      ),
                    const SizedBox(height: 4),
                    MixedText(
                      '${hit.lesson.id.toUpperCase()} — ${hit.lesson.title}',
                      style: TextStyle(fontSize: 11, color: m.faint),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
