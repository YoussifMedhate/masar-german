import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/content.dart';
import 'package:masar_german/design.dart';
import 'package:material_ui/material_ui.dart';

/// Every German run inside an Arabic sentence must be wrapped in an LTR
/// isolate, umlauts included. Without it the bidi algorithm reorders the
/// German and the grammar note reads as nonsense.
void main() {
  const latin = r'[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u00FF\u0100-\u017F]';
  final latinLetter = RegExp(latin);

  test('a mixed line keeps the German in one isolated run', () {
    final line = 'الفعل التاني دايمًا في الجملة العادية: Ich bin müde.';
    final display = bidiTitle(line);
    expect(display.contains('\u2066Ich bin müde.\u2069'), isTrue, reason: display);
  });

  test('German with umlauts and a trailing question mark stays whole', () {
    final display = bidiTitle('السؤال: Wie alt bist du? — Ich bin zwanzig.');
    // Both sentences are Latin with only punctuation between them, so they
    // belong in one isolated run.
    expect(
      display.contains('\u2066Wie alt bist du? — Ich bin zwanzig.\u2069'),
      isTrue,
      reason: display,
    );
  });

  test('an Arabic-only line is left untouched', () {
    const line = 'الأسماء كلها بتتكتب بحرف كبير.';
    expect(bidiTitle(line), line);
  });

  test('every Latin run in every lesson note is isolated', () {
    for (final lesson in levelA1.lessons) {
      for (final note in lesson.notes) {
        for (final line in note.lines) {
          final display = bidiTitle(line);
          // Strip the isolates and make sure no bare Latin letter is left
          // outside them.
          final outside = display.replaceAll(RegExp('\u2066[^\u2069]*\u2069'), '');
          expect(
            latinLetter.hasMatch(outside),
            isFalse,
            reason: '${lesson.id}: $line -> $display',
          );
        }
      }
    }
  });

  test('the rendered line puts the German to the left of the Arabic and reads '
      'it left to right', () {
    const line = 'الفعل التاني دايمًا في الجملة العادية: Ich bin müde.';
    final display = bidiTitle(line);
    final painter = TextPainter(
      text: TextSpan(text: display, style: const TextStyle(fontSize: 14)),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: 600);

    double x(int index) =>
        painter.getOffsetForCaret(TextPosition(offset: index), Rect.zero).dx;

    final germanStart = display.indexOf('Ich');
    // The German run reads left to right: each caret sits to the right of the
    // one before it.
    for (var i = 1; i < 'Ich bin müde.'.length; i++) {
      expect(
        x(germanStart + i),
        greaterThan(x(germanStart + i - 1)),
        reason: 'character $i of the German run went backwards: $display',
      );
    }
    // And the German sits to the left of the Arabic opening word.
    expect(x(germanStart), lessThan(x(0)));
  });
}
