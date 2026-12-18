import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../pairs.dart';
import '../speech.dart';

/// Ear training: one of a pair is played, he says which he heard, and every
/// answer explains what separates the two words.
class PairsPage extends StatefulWidget {
  const PairsPage({this.random, super.key});

  /// Only tests pass this, so the round order stays reproducible.
  final Random? random;

  @override
  State<PairsPage> createState() => _PairsPageState();
}

class _PairsPageState extends State<PairsPage> {
  late final Random _random = widget.random ?? Random();
  late final List<MinimalPair> _rounds = [
    for (final pair in ([...minimalPairs]..shuffle(_random))) pair,
  ];

  int _index = 0;
  bool? _pickedA;
  bool _spoken = false;
  bool _noVoice = false;
  bool _playing = false;
  int _right = 0;

  MinimalPair get _pair => _rounds[_index];

  /// Which word of the pair this round plays: decided once per round.
  late bool _isA = _random.nextBool();

  bool get _done => _index >= _rounds.length;

  Future<void> _play() async {
    setState(() => _playing = true);
    final spoke = await Speech.say(_isA ? _pair.a : _pair.b);
    if (!mounted) return;
    setState(() {
      _playing = false;
      _spoken = true;
      _noVoice = !spoke;
    });
    if (!spoke) toast(context, 'مفيش صوت ألماني على الجهاز ده.');
  }

  void _pick(bool pickedA) {
    if (_pickedA != null) return;
    setState(() {
      _pickedA = pickedA;
      if (pickedA == _isA) _right += 1;
    });
  }

  void _next() {
    setState(() {
      _index += 1;
      _pickedA = null;
      _spoken = false;
      _isA = _random.nextBool();
    });
  }

  void _again() {
    setState(() {
      _rounds.shuffle(_random);
      _index = 0;
      _pickedA = null;
      _spoken = false;
      _right = 0;
      _isA = _random.nextBool();
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    return Scaffold(
      appBar: masarBar(),
      body: PageList(
        children: [
          PageHeader(
            'أزواج متشابهة',
            line: 'كلمتين بينهم صوت واحد. اسمع واحدة، وقول أنهي اللي سمعتها.',
            eyebrow: 'مسار ألماني · تمرين سمع',
          ),
          const SizedBox(height: 14),
          if (_done)
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'خلصت · جبت $_right من ${_rounds.length}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: m.inkColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'الزوج اللي بتغلط فيه أكتر هو اللي ودّنك محتاجة تسمعه تاني.',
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
                          'الجولة ${_index + 1} من ${_rounds.length}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: m.muted,
                          ),
                        ),
                      ),
                      Pill('صح $_right', tone: Tone.done, dense: true),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _playing ? null : _play,
                          icon: const Icon(Icons.volume_up_rounded, size: 18),
                          label: Text(
                            _playing
                                ? 'بيتشغل…'
                                : _spoken
                                ? 'اسمعها تاني'
                                : 'اسمع الكلمة',
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_noVoice) ...[
                    const SizedBox(height: 8),
                    Text(
                      'الجهاز ده مفيهوش صوت ألماني، فمقدرناش نسمّعك. '
                      'الكلمتين مكتوبين تحت.',
                      style: TextStyle(fontSize: 11.5, color: m.warn),
                    ),
                  ],
                  const SizedBox(height: 12),
                  for (final side in [true, false]) ...[
                    _Choice(
                      label: side ? _pair.a : _pair.b,
                      meaning: side ? _pair.aAr : _pair.bAr,
                      picked: _pickedA == side,
                      right: _pickedA != null && side == _isA,
                      wrong:
                          _pickedA == side && _pickedA != null && side != _isA,
                      onTap: () => _pick(side),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (_pickedA != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _pickedA == _isA
                          ? 'صح، اللي سمعته ${_isA ? _pair.a : _pair.b}.'
                          : 'لأ، اللي سمعته ${_isA ? _pair.a : _pair.b}.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _pickedA == _isA ? m.accent : m.warn,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _pair.why,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.7,
                        color: m.muted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: _next,
                      child: Text(
                        _index + 1 < _rounds.length ? 'اللي بعده' : 'شوف النتيجة',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.meaning,
    required this.picked,
    required this.right,
    required this.wrong,
    required this.onTap,
  });

  final String label;
  final String meaning;
  final bool picked;
  final bool right;
  final bool wrong;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = context.c;
    final (border, fill) = right
        ? (m.accent, m.accentSoft)
        : wrong
        ? (m.warn, m.warnSoft)
        : picked
        ? (m.accent, m.accentSoft)
        : (m.border, m.card);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: m.inkColor,
                ),
              ),
            ),
            Text(meaning, style: TextStyle(fontSize: 12, color: m.muted)),
          ],
        ),
      ),
    );
  }
}
