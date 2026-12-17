import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';

import 'helpers.dart';

/// Every Latin run inside an Arabic sentence has to be isolated, or the bidi
/// algorithm moves its punctuation: «الدرس 16 · Was ist Nominativ?» came out
/// with the question mark at the wrong end of the title. The same sweep caught
/// a second defect: "(sein)" was printed as "((sein)".
void main() {
  final levels = [loadLevel('a1'), loadLevel('a2'), loadLevel('b1')];
  final lessons = [for (final level in levels) ...level.lessons];

  const lri = '\u2066';
  const pdi = '\u2069';

  /// Each Latin word with the punctuation glued to its end.
  List<String> latinTokens(String value) {
    final latin = RegExp(r'[A-Za-z\u00C0-\u00FF\u0100-\u017F0-9]');
    final punct = RegExp(r'[?.,!:;)]');
    final chars = value.split('');
    final tokens = <String>[];
    var i = 0;
    while (i < chars.length) {
      if (!latin.hasMatch(chars[i])) {
        i++;
        continue;
      }
      final start = i;
      while (i < chars.length && latin.hasMatch(chars[i])) {
        i++;
      }
      var end = i;
      if (end < chars.length && punct.hasMatch(chars[end])) end++;
      tokens.add(chars.sublist(start, end).join());
      i = end;
    }
    return tokens;
  }

  test('the header that showed the defect keeps its question mark inside the '
      'Latin run', () {
    const header = 'الدرس 16 · Was ist Nominativ?';
    final out = bidiTitle(header);
    // The question mark stays glued to the end of the Latin run, inside it.
    expect(out, contains('?$pdi'));
    expect(out, contains(lri));
    expect(out.indexOf('Nominativ'), lessThan(out.indexOf('?')));
    expect(out.replaceAll(lri, '').replaceAll(pdi, ''), header);
  });

  test('"(sein)" is not doubled by the isolator', () {
    const title = 'سر الضمائر الشخصية وفعل الكينونة (sein) للمبتدئين A1';
    final out = bidiTitle(title);
    expect(out, isNot(contains('((')));
    expect(out.replaceAll(lri, '').replaceAll(pdi, ''), title);
    expect(out, contains('${lri}(sein)$pdi'));
  });

  test('every lesson and video title keeps its characters, isolates its Latin '
      'words and keeps their punctuation attached', () {
    var checked = 0;
    for (final lesson in lessons) {
      final titles = [
        lesson.title,
        lesson.subtitle,
        for (final video in lesson.videos) video.title,
      ];
      for (final title in titles) {
        if (title.trim().isEmpty) continue;
        final out = bidiTitle(title);
        expect(
          out.replaceAll(lri, '').replaceAll(pdi, ''),
          title,
          reason: 'characters changed in "$title"',
        );
        final mixed =
            RegExp(r'[\u0620-\u064A]').hasMatch(title) &&
            RegExp(r'[A-Za-z]').hasMatch(title);
        if (!mixed) continue;
        for (final token in latinTokens(title)) {
          final at = out.indexOf(token);
          expect(at, isNonNegative, reason: '"$token" vanished from "$title"');
          expect(
            out.lastIndexOf(lri, at),
            greaterThan(out.lastIndexOf(pdi, at)),
            reason: 'the Latin token "$token" is not isolated in "$title"',
          );
          checked++;
        }
      }
    }
    expect(checked, greaterThan(100), reason: 'the sweep really ran');
  });

  test('a lesson header composed the way the page composes it is safe', () {
    for (final lesson in lessons.take(60)) {
      final eyebrow = 'الدرس ${lesson.number} · ${lesson.subtitle}';
      final out = bidiTitle(eyebrow);
      expect(out.replaceAll(lri, '').replaceAll(pdi, ''), eyebrow);
      if (lesson.subtitle.contains('?')) {
        expect(out, contains('?$pdi'));
      }
    }
  });
}
