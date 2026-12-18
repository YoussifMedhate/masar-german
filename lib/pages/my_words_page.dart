import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../exercises.dart';
import '../model.dart';
import '../store.dart';
import 'practice_page.dart';

/// His own words: typed in by hand, then treated like any other word — they
/// enter the same review schedule and can be practised on their own.
class MyWordsPage extends StatefulWidget {
  const MyWordsPage(this.store, {super.key});

  final Store store;

  @override
  State<MyWordsPage> createState() => _MyWordsPageState();
}

class _MyWordsPageState extends State<MyWordsPage> {
  final _german = TextEditingController();
  final _arabic = TextEditingController();
  final _plural = TextEditingController();
  final _example = TextEditingController();
  String? _problem;

  @override
  void dispose() {
    _german.dispose();
    _arabic.dispose();
    _plural.dispose();
    _example.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final store = widget.store;
    final added = await store.addOwnWord(
      de: _german.text,
      ar: _arabic.text,
      plural: _plural.text,
      example: _example.text,
    );
    if (!mounted) return;
    if (!added) {
      setState(() {
        _problem = _german.text.trim().isEmpty || _arabic.text.trim().isEmpty
            ? 'اكتب الكلمة بالألماني ومعناها بالعربي.'
            : 'الكلمة دي موجودة عندك بالفعل.';
      });
      return;
    }
    setState(() {
      _problem = null;
      _german.clear();
      _arabic.clear();
      _plural.clear();
      _example.clear();
    });
    toast(context, 'اتضافت. هتدخل المراجعة زي أي كلمة.');
  }

  void _practice() {
    final store = widget.store;
    final lesson = store.ownLesson;
    if (lesson.words.isEmpty) {
      toast(context, 'ضيف كلمة الأول.');
      return;
    }
    final items = buildPractice(lesson, max: 12);
    if (items.isEmpty) {
      toast(context, 'مفيش تمرين يتعمل على الكلمات دي.');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PracticePage(store, lesson),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final store = widget.store;
    final words = store.ownWords;
    final due = store.dueQueue([store.ownLesson]).length;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'كلماتي',
            line: 'أي كلمة تقابلك وتضيفها هنا بتدخل نفس جدول المراجعة، '
                'وبتتمرن عليها زي كلمات الدروس.',
            eyebrow: 'مسار ألماني · كلماتك',
          ),
          const SizedBox(height: 14),
          const SectionHead('ضيف كلمة'),
          const SizedBox(height: 8),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field(_german, 'الكلمة بالألماني', 'der Bahnhof'),
                const SizedBox(height: 8),
                _field(_arabic, 'معناها بالعربي', 'محطة القطر'),
                const SizedBox(height: 8),
                _field(_plural, 'الجمع (اختياري)', 'die Bahnhöfe'),
                const SizedBox(height: 8),
                _field(
                  _example,
                  'جملة مثال (اختياري)',
                  'Der Zug fährt um drei Uhr vom Bahnhof ab.',
                  latin: true,
                ),
                if (_problem != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _problem!,
                    style: TextStyle(fontSize: 12, color: m.warn),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _add,
                  child: const Text('ضيف الكلمة'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SectionHead(
            'كلماتك',
            caption: words.isEmpty
                ? 'لسه مفيش كلمات من عندك'
                : '${counted(words.length, one: 'كلمة واحدة', two: 'كلمتين', few: 'كلمات', many: 'كلمة')}'
                      ' · ${due == 0 ? 'مفيش واحدة مستحقة للمراجعة' : counted(due, one: 'واحدة مستحقة للمراجعة', two: 'اتنين مستحقين للمراجعة', few: 'منهم مستحقين للمراجعة', many: 'منهم مستحقين للمراجعة')}',
            action: words.isEmpty
                ? null
                : TextButton(
                    onPressed: _practice,
                    child: const Text('اتمرن عليهم'),
                  ),
          ),
          const SizedBox(height: 10),
          if (words.isEmpty)
            Panel(
              child: Text(
                'الكلمة اللي بتضيفها هنا مش بتتنسى: بتاخد ميعاد في جدول المراجعة، '
                'وبترجع لك في نفس المكان اللي بترجع فيه كلمات الدروس.',
                style: TextStyle(fontSize: 12, height: 1.7, color: m.muted),
              ),
            )
          else
            for (final word in words) ...[
              _OwnWordRow(
                word: word,
                store: store,
                onRemove: () => store.removeOwnWord(word),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    bool latin = false,
  }) {
    final m = context.c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: m.muted,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          textDirection: latin ? TextDirection.ltr : TextDirection.rtl,
          textAlign: latin ? TextAlign.left : TextAlign.right,
          decoration: InputDecoration(
            hintText: hint,
            hintTextDirection: latin ? TextDirection.ltr : TextDirection.rtl,
            isDense: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: true,
            fillColor: m.cardAlt,
          ),
          style: TextStyle(fontSize: 13, color: m.inkColor),
        ),
      ],
    );
  }
}

class _OwnWordRow extends StatelessWidget {
  const _OwnWordRow({
    required this.word,
    required this.store,
    required this.onRemove,
  });

  final Word word;
  final Store store;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final state = store.words[Store.wordKey(word)];
    final due = state == null || !state.due.isAfter(store.now);
    return Panel(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  word.de,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: m.inkColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  word.ar,
                  style: TextStyle(fontSize: 12.5, color: m.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  state == null
                      ? 'لسه ما اتسألتش — بتدخل المراجعة أول ما تتمرن عليها'
                      : due
                      ? 'مستحقة للمراجعة'
                      : 'المراجعة الجاية ${arabicDate(state.due)}',
                  style: TextStyle(fontSize: 11, color: m.faint),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            tooltip: 'شيل الكلمة',
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: m.faint),
          ),
        ],
      ),
    );
  }
}
