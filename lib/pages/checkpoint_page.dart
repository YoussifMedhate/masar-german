import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../model.dart';
import '../speech.dart';
import '../store.dart';

/// A checkpoint at the end of a unit: listening, reading, writing and speaking,
/// all built from that unit's own words and phrases. The score is kept per unit
/// so the level page can show it and he can see himself move.
class CheckpointPlan {
  CheckpointPlan({
    required this.listen,
    required this.read,
    required this.write,
    required this.speak,
  });

  final List<CheckpointListenItem> listen;
  final List<CheckpointReadItem> read;
  final List<CheckpointWriteItem> write;
  final List<CheckpointSpeakItem> speak;

  static const listenCount = 4;
  static const readCount = 4;
  static const writeCount = 3;
  static const speakCount = 3;

  bool get isEmpty =>
      listen.isEmpty && read.isEmpty && write.isEmpty && speak.isEmpty;

  /// Builds the checkpoint out of the unit's own content. [random] is only
  /// passed by tests, to make the questions reproducible.
  static CheckpointPlan build(Level level, Unit unit, {Random? random}) {
    final rng = random ?? Random();
    final words = [
      for (final lesson in level.lessonsOf(unit)) ...lesson.words,
    ];
    final pool = words.isEmpty ? level.allWords : words;

    List<String> optionsFor(String correct, Iterable<String> poolText) {
      final options = <String>{correct};
      final others = poolText
          .where((value) => value.trim().isNotEmpty && value != correct)
          .toList()
        ..shuffle(rng);
      for (final other in others) {
        if (options.length >= 3) break;
        options.add(other);
      }
      return options.toList()..shuffle(rng);
    }

    List<Word> pick(int count, bool Function(Word)? where) {
      final seen = <String>{};
      final candidates = [
        for (final word in words)
          if ((where == null || where(word)) && seen.add(word.de)) word,
      ]..shuffle(rng);
      return candidates.take(count).toList();
    }

    final meanings = [for (final word in level.allWords) word.ar];
    final listen = [
      for (final word in pick(listenCount, (w) => w.ar.trim().isNotEmpty))
        () {
          final options = optionsFor(word.ar, meanings);
          return CheckpointListenItem(word, options, options.indexOf(word.ar));
        }(),
    ];
    final readings = [
      for (final word in pick(
        readCount,
        (w) =>
            (w.example ?? '').trim().isNotEmpty &&
            (w.exampleAr ?? '').trim().isNotEmpty,
      ))
        () {
          final options = optionsFor(word.exampleAr!, [
            for (final other in pool)
              if ((other.exampleAr ?? '').trim().isNotEmpty) other.exampleAr!,
            ...meanings,
          ]);
          return CheckpointReadItem(
            word,
            options,
            options.indexOf(word.exampleAr!),
          );
        }(),
    ];
    final writing = [
      for (final word in pick(writeCount, (w) => w.de.trim().isNotEmpty))
        CheckpointWriteItem(word),
    ];
    final speaking = [
      for (final word in pick(
        speakCount,
        (w) =>
            (w.example ?? '').trim().isNotEmpty ||
            w.redemittel.isNotEmpty ||
            w.de.trim().isNotEmpty,
      ))
        CheckpointSpeakItem(
          word,
          (word.example ?? '').trim().isNotEmpty
              ? word.example!
              : word.redemittel.isNotEmpty
              ? word.redemittel.first
              : word.de,
        ),
    ];
    return CheckpointPlan(
      listen: listen,
      read: readings,
      write: writing,
      speak: speaking,
    );
  }
}

class CheckpointListenItem {
  const CheckpointListenItem(this.word, this.options, this.answer);
  final Word word;
  final List<String> options;
  final int answer;
}

class CheckpointReadItem {
  const CheckpointReadItem(this.word, this.options, this.answer);
  final Word word;
  final List<String> options;
  final int answer;
}

class CheckpointWriteItem {
  const CheckpointWriteItem(this.word);
  final Word word;

  /// The first letter plus a dash per remaining letter, so the task is fair.
  String get hint {
    final letters = word.de.replaceAll(' ', '').split('');
    if (letters.isEmpty) return '';
    return '${letters.first}${'—' * (letters.length - 1)}';
  }

  /// Accepts the word with or without its article, and either spelling of the
  /// umlauts, because a phone keyboard makes both reasonable.
  bool matches(String typed) {
    String norm(String value) => value
        .toLowerCase()
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss')
        .replaceAll(RegExp(r'[.,!?;:]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final answer = norm(word.de);
    final given = norm(typed);
    if (given == answer) return true;
    final bare = answer.replaceFirst(RegExp(r'^(der|die|das) '), '');
    return given == bare;
  }
}

class CheckpointSpeakItem {
  const CheckpointSpeakItem(this.word, this.phrase);
  final Word word;
  final String phrase;
}

/// The four skills, in the order they are asked.
const checkpointSkills = ['hoeren', 'lesen', 'schreiben', 'sprechen'];

String checkpointSkillLabel(String skill) => switch (skill) {
  'hoeren' => 'السمع',
  'lesen' => 'القراءة',
  'schreiben' => 'الكتابة',
  _ => 'الكلام',
};

class CheckpointPage extends StatefulWidget {
  const CheckpointPage(this.store, this.level, this.unit, {this.random, super.key});

  final Store store;
  final Level level;
  final Unit unit;
  final Random? random;

  @override
  State<CheckpointPage> createState() => _CheckpointPageState();
}

class _CheckpointPageState extends State<CheckpointPage> {
  late final CheckpointPlan plan = CheckpointPlan.build(
    widget.level,
    widget.unit,
    random: widget.random,
  );

  /// Skill to [right, asked], filled as he goes.
  final Map<String, List<int>> score = {};

  int stage = 0;
  int index = 0;
  int? picked;
  bool? writeRight;
  final writeController = TextEditingController();
  bool finished = false;

  List<int> get _current => score.putIfAbsent(
    checkpointSkills[stage],
    () => [0, 0],
  );

  void _record(bool right) {
    final current = _current;
    current[1] += 1;
    if (right) current[0] += 1;
  }

  void _next() {
    final length = switch (checkpointSkills[stage]) {
      'hoeren' => plan.listen.length,
      'lesen' => plan.read.length,
      'schreiben' => plan.write.length,
      _ => plan.speak.length,
    };
    if (index + 1 < length) {
      setState(() {
        index += 1;
        picked = null;
        writeRight = null;
        writeController.clear();
      });
      return;
    }
    if (stage + 1 < checkpointSkills.length) {
      setState(() {
        stage += 1;
        index = 0;
        picked = null;
        writeRight = null;
        writeController.clear();
      });
      return;
    }
    setState(() => finished = true);
    _save();
  }

  Future<void> _save() async {
    final result = CheckpointResult(
      {
        for (final skill in checkpointSkills)
          if (score[skill] != null && score[skill]![1] > 0) skill: score[skill]!,
      },
      widget.store.now,
    );
    await widget.store.saveCheckpoint(widget.level.code, widget.unit, result);
  }

  @override
  void dispose() {
    writeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (plan.isEmpty) {
      return Scaffold(
        appBar: masarBar(),
        body: PageList(
          children: [
            PageHeader(widget.unit.title, eyebrow: 'شيك بوينت'),
            const SizedBox(height: 12),
            const Text('الوحدة ديه لسه مفيهاش كلمات كفاية لشيك بوينت.'),
          ],
        ),
      );
    }
    if (finished) return _result(context);
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            widget.unit.title,
            line: widget.unit.canDo,
            eyebrow: 'شيك بوينت الوحدة · ${checkpointSkillLabel(checkpointSkills[stage])}',
          ),
          const SizedBox(height: 10),
          _SkillStrip(stage: stage),
          const SizedBox(height: 14),
          ..._stageBody(context),
        ],
      ),
    );
  }

  List<Widget> _stageBody(BuildContext context) {
    final m = context.c;
    final skill = checkpointSkills[stage];
    if (skill == 'hoeren') {
      final item = plan.listen[index];
      return [
        _ItemCount(index: index, total: plan.listen.length),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'اسمع الكلمة واختار معناها',
                style: TextStyle(fontSize: 13, color: m.muted),
              ),
              const SizedBox(height: 10),
              MasarButton(
                'اسمع الكلمة',
                icon: Icons.volume_up_rounded,
                kind: ButtonKind.ghost,
                onPressed: () => Speech.say(item.word.de),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < item.options.length; i++) ...[
          _OptionRow(
            text: item.options[i],
            chosen: picked == i,
            right: picked != null && i == item.answer,
            wrong: picked == i && i != item.answer,
            onTap: picked == null
                ? () {
                    setState(() => picked = i);
                    _record(i == item.answer);
                  }
                : null,
          ),
          const SizedBox(height: 8),
        ],
        if (picked != null) ...[
          const SizedBox(height: 6),
          MasarButton('التالي', icon: Icons.arrow_back_rounded, expand: true, onPressed: _next),
        ],
      ];
    }
    if (skill == 'lesen') {
      final item = plan.read[index];
      return [
        _ItemCount(index: index, total: plan.read.length),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'اقرا الجملة واختار معناها',
                style: TextStyle(fontSize: 13, color: m.muted),
              ),
              const SizedBox(height: 8),
              MixedText(
                item.word.example ?? '',
                style: TextStyle(
                  fontSize: 15,
                  height: 1.7,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < item.options.length; i++) ...[
          _OptionRow(
            text: item.options[i],
            chosen: picked == i,
            right: picked != null && i == item.answer,
            wrong: picked == i && i != item.answer,
            onTap: picked == null
                ? () {
                    setState(() => picked = i);
                    _record(i == item.answer);
                  }
                : null,
          ),
          const SizedBox(height: 8),
        ],
        if (picked != null) ...[
          const SizedBox(height: 6),
          MasarButton('التالي', icon: Icons.arrow_back_rounded, expand: true, onPressed: _next),
        ],
      ];
    }
    if (skill == 'schreiben') {
      final item = plan.write[index];
      return [
        _ItemCount(index: index, total: plan.write.length),
        const SizedBox(height: 10),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'اكتب الكلمة بالألماني',
                style: TextStyle(fontSize: 13, color: m.muted),
              ),
              const SizedBox(height: 8),
              MixedText(
                item.word.ar,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'تبدأ بـ ${item.hint}',
                textDirection: TextDirection.ltr,
                style: TextStyle(fontSize: 12, color: m.faint),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: writeController,
          enabled: writeRight == null,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            hintText: 'اكتب هنا',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _checkWriting(item),
        ),
        const SizedBox(height: 10),
        if (writeRight == null)
          MasarButton(
            'تحقق',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () => _checkWriting(item),
          )
        else ...[
          Panel(
            color: writeRight! ? m.doneBg : m.warnSoft,
            child: Row(
              children: [
                Icon(
                  writeRight! ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                  size: 18,
                  color: writeRight! ? m.doneFg : m.warn,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: MixedText(
                    writeRight! ? 'صح' : 'الصح: ${item.word.de}',
                    style: TextStyle(fontSize: 13, color: m.inkColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          MasarButton('التالي', icon: Icons.arrow_back_rounded, expand: true, onPressed: _next),
        ],
      ];
    }
    final item = plan.speak[index];
    return [
      _ItemCount(index: index, total: plan.speak.length),
      const SizedBox(height: 10),
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'اسمع الجملة وقولها بصوت عالي',
              style: TextStyle(fontSize: 13, color: m.muted),
            ),
            const SizedBox(height: 8),
            MixedText(
              item.phrase,
              style: TextStyle(
                fontSize: 15,
                height: 1.7,
                fontWeight: FontWeight.w700,
                color: m.inkColor,
              ),
            ),
            const SizedBox(height: 10),
            MasarButton(
              'اسمعها',
              icon: Icons.volume_up_rounded,
              kind: ButtonKind.ghost,
              onPressed: () => Speech.say(item.phrase),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'التطبيق مش بيسمعك، فقيّم نفسك بصراحة: قلتها بصوت عالي صح ولا لأ؟',
        style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
      ),
      const SizedBox(height: 10),
      MasarButton(
        'قلتها صح',
        icon: Icons.check_rounded,
        expand: true,
        onPressed: () {
          _record(true);
          _next();
        },
      ),
      const SizedBox(height: 8),
      MasarButton(
        'مش قادر لسه',
        icon: Icons.refresh_rounded,
        kind: ButtonKind.ghost,
        expand: true,
        onPressed: () {
          _record(false);
          _next();
        },
      ),
    ];
  }

  void _checkWriting(CheckpointWriteItem item) {
    if (writeRight != null) return;
    final right = item.matches(writeController.text);
    setState(() => writeRight = right);
    _record(right);
  }

  Widget _result(BuildContext context) {
    final m = context.c;
    final result = CheckpointResult(
      {
        for (final skill in checkpointSkills)
          if (score[skill] != null && score[skill]![1] > 0) skill: score[skill]!,
      },
      widget.store.now,
    );
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'نتيجة الشيك بوينت',
            line: widget.unit.title,
            eyebrow: '${result.right} من ${result.total}',
          ),
          const SizedBox(height: 12),
          for (final skill in checkpointSkills)
            if (result.totalOf(skill) > 0) ...[
              Panel(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        checkpointSkillLabel(skill),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: m.inkColor,
                        ),
                      ),
                    ),
                    Num(
                      '${result.rightOf(skill)} / ${result.totalOf(skill)}',
                      style: TextStyle(fontSize: 13, color: m.accentInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          const SizedBox(height: 8),
          Text(
            'النتيجة محفوظة مع الوحدة، وهتلاقيها على صفحة المستوى.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, height: 1.6, color: m.muted),
          ),
          const SizedBox(height: 14),
          MasarButton(
            'خلصت — ارجع للمستوى',
            icon: Icons.check_rounded,
            expand: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _SkillStrip extends StatelessWidget {
  const _SkillStrip({required this.stage});
  final int stage;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < checkpointSkills.length; i++)
          Pill(
            checkpointSkillLabel(checkpointSkills[i]),
            tone: i == stage
                ? Tone.accent
                : i < stage
                ? Tone.done
                : Tone.plain,
            dense: true,
          ),
      ],
    );
  }
}

class _ItemCount extends StatelessWidget {
  const _ItemCount({required this.index, required this.total});
  final int index;
  final int total;

  @override
  Widget build(BuildContext context) => Text(
    'سؤال ${index + 1} من $total',
    style: TextStyle(fontSize: 11.5, color: context.c.faint),
  );
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.text,
    required this.chosen,
    required this.right,
    required this.wrong,
    required this.onTap,
  });

  final String text;
  final bool chosen;
  final bool right;
  final bool wrong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final tone = right ? m.doneBg : wrong ? m.warnSoft : m.card;
    return Panel(
      onTap: onTap,
      color: tone,
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                fontWeight: chosen || right ? FontWeight.w700 : FontWeight.w400,
                color: m.inkColor,
              ),
            ),
          ),
          if (right)
            Icon(Icons.check_circle_rounded, size: 18, color: m.doneFg)
          else if (wrong)
            Icon(Icons.cancel_rounded, size: 18, color: m.warn),
        ],
      ),
    );
  }
}
