import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../store.dart';
import 'review_page.dart';

/// The words he starred, in lesson order, with a session that drills just them.
class FavouritesPage extends StatelessWidget {
  const FavouritesPage(this.store, {super.key});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final favs = store.favouriteWords();
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'المفضلة',
            line: 'الكلمات اللي علّمت عليها بنجمة، عشان ترجع لها بسرعة',
            eyebrow: favs.isEmpty
                ? 'مفيش كلمات في المفضلة'
                : counted(
                    favs.length,
                    one: 'كلمة واحدة',
                    two: 'كلمتين',
                    few: 'كلمات',
                    many: 'كلمة',
                  ),
          ),
          const SizedBox(height: 12),
          if (favs.isEmpty)
            const EmptyPanel(
              'مفيش مفضلة لسه',
              'دوس على النجمة جنب أي كلمة في الدرس، وهتلاقيها هنا.',
              icon: Icons.star_outline_rounded,
            )
          else ...[
            MasarButton(
              'راجعهم كلهم (${favs.length})',
              icon: Icons.play_arrow_rounded,
              expand: true,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReviewSessionPage(store, favs),
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (final entry in favs) ...[
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Directionality(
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
                          const SizedBox(height: 2),
                          Text(
                            entry.word.ar,
                            style: TextStyle(fontSize: 12.5, color: m.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => store.toggleFavourite(entry.word),
                      tooltip: 'شيلها من المفضلة',
                      icon: Icon(Icons.star_rounded, color: m.accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
        ],
      ),
    );
  }
}
