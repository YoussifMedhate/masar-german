import 'package:material_ui/material_ui.dart';

import '../book.dart';
import '../design.dart';
import '../model.dart';

/// Opens the lesson's own pages of the level's book.
///
/// The pages come from the PDF he keeps on his phone, rendered by the app, so
/// what he sees here is the delivered book and not a second version of it.
Future<void> openBookPages(
  BuildContext context, {
  required String levelCode,
  required BookRange range,
}) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) => BookPagesPage(levelCode: levelCode, range: range),
  ),
);

class BookPagesPage extends StatefulWidget {
  const BookPagesPage({
    required this.levelCode,
    required this.range,
    super.key,
  });

  final String levelCode;
  final BookRange range;

  @override
  State<BookPagesPage> createState() => _BookPagesPageState();
}

class _BookPagesPageState extends State<BookPagesPage> {
  late Future<List<BookPage>> _pages;
  String? _book;

  @override
  void initState() {
    super.initState();
    _pages = Book.pages(
      widget.levelCode,
      widget.range.start,
      widget.range.end,
    );
    Book.chosen(widget.levelCode).then((name) {
      if (mounted) setState(() => _book = name);
    });
  }

  void _reload() {
    setState(() {
      _pages = Book.pages(
        widget.levelCode,
        widget.range.start,
        widget.range.end,
      );
    });
  }

  Future<void> _pick() async {
    final name = await Book.pick(widget.levelCode);
    if (!mounted) return;
    if (name == null) {
      toast(context, 'مفيش ملف اتختار.');
      return;
    }
    setState(() => _book = name);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'الحصة في الكتاب',
            line: 'صفحة ${widget.range.start}–${widget.range.end} من كتاب '
                '${widget.levelCode} المطبوع',
            eyebrow: 'مسار ألماني · ${widget.levelCode}',
          ),
          const SizedBox(height: 14),
          FutureBuilder<List<BookPage>>(
            future: _pages,
            builder: (context, snapshot) {
              final pages = snapshot.data ?? const <BookPage>[];
              final waiting =
                  snapshot.connectionState == ConnectionState.waiting;
              if (waiting) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'بيحضّر صفحات الحصة من الكتاب…',
                    style: TextStyle(fontSize: 12.5, color: m.muted),
                  ),
                );
              }
              if (pages.isEmpty) {
                return _NoBook(
                  levelCode: widget.levelCode,
                  fileName: Book.fileName(widget.levelCode),
                  picked: _book,
                  onPick: _pick,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final page in pages) ...[
                    Panel(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.memory(
                              page.png,
                              fit: BoxFit.fitWidth,
                              gaplessPlayback: true,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'صفحة ${page.number}',
                              style: TextStyle(fontSize: 11.5, color: m.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  TextButton(
                    onPressed: _pick,
                    child: Text(
                      'اختار ملف تاني',
                      style: TextStyle(fontSize: 12.5, color: m.muted),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// What the page says when the book is not on the device yet.
class _NoBook extends StatelessWidget {
  const _NoBook({
    required this.levelCode,
    required this.fileName,
    required this.picked,
    required this.onPick,
  });

  final String levelCode;
  final String fileName;
  final String? picked;
  final Future<void> Function() onPick;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MixedText(
            picked == null
                ? 'محتاج تحدد ملف كتاب $levelCode مرة واحدة'
                : 'مقدرناش نقرا الصفحات من الملف اللي اخترته',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              height: 1.5,
              color: m.inkColor,
            ),
          ),
          const SizedBox(height: 8),
          MixedText(
            picked == null
                ? 'اختاره من الملفات، والتطبيق هيفتح صفحات كل حصة منه من غير '
                    'ما يحمّل نسخة تانية.'
                : 'لو مش هو، اختار الكتاب تاني.',
            style: TextStyle(fontSize: 12.5, height: 1.7, color: m.muted),
          ),
          const SizedBox(height: 8),
          // The file name stays on one line: he has to match it against the
          // files on his phone, and a name broken across two lines is a name
          // he cannot search for.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: m.cardAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: m.border),
            ),
            child: Text(
              picked ?? fileName,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.left,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: m.inkColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => onPick(),
            child: const Text('اختار ملف الكتاب'),
          ),
        ],
      ),
    );
  }
}
