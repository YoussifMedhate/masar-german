import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../store.dart';
import 'review_page.dart';

/// The words he keeps getting wrong, worst first, with a session that drills
/// just those. Reads the same schedule the review tab uses.
class WeakWordsPage extends StatelessWidget {
  const WeakWordsPage(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final weak = store.weakWords();
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'كلماتي الضعيفة',
            line: 'الكلمات اللي غلطت فيها، الأكتر غلط الأول',
            eyebrow: weak.isEmpty
                ? 'مفيش كلمة ضعيفة'
                : weak.length == 1
                ? 'كلمة واحدة'
                : counted(weak.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة'),
          ),
          const SizedBox(height: 12),
          if (weak.isEmpty)
            const EmptyPanel(
              'مفيش كلمات ضعيفة',
              'كل الكلمات اللي دخلت المراجعة إجاباتها صح. كمّل دروس وهتظهر هنا لو غلطت.',
              icon: Icons.emoji_events_outlined,
            )
          else ...[
            MasarButton(
              'راجعهم كلهم (${weak.length})',
              icon: Icons.play_arrow_rounded,
              expand: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReviewSessionPage(store, [
                    for (final entry in weak)
                      DueWord(entry.lesson, entry.word, entry.state),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (final entry in weak) ...[
              Panel(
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
                              entry.word.de,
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
                            entry.word.ar,
                            textAlign: TextAlign.left,
                            style: TextStyle(fontSize: 13, color: m.muted),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Pill(
                          '${entry.state.wrong} غلط',
                          tone: Tone.warn,
                          dense: true,
                        ),
                        SpeakButton(entry.word.de, size: 16),
                      ],
                    ),
                    if ((entry.word.ipa ?? '').isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IpaLine(entry.word.ipa),
                      ),
                    ],
                    const SizedBox(height: 4),
                    MixedText(
                      'الدرس ${entry.lesson.number} — ${entry.lesson.title}',
                      style: TextStyle(fontSize: 11.5, color: m.faint),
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
