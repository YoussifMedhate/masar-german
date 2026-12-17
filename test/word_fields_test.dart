import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';

/// The optional word fields the content packs gained for v1.5.0.
void main() {
  Word parse(Map<String, Object?> json) => Word.fromJson(json);

  test('a plain word still parses and shows no extra details', () {
    final word = parse({'de': 'der Tisch', 'ar': 'الترابيزة'});
    expect(word.de, 'der Tisch');
    expect(word.ar, 'الترابيزة');
    expect(word.details, isEmpty);
    expect(word.redemittel, isEmpty);
    expect(word.verb, isNull);
    expect(word.speakable, 'der Tisch');
  });

  test('the optional fields parse and read as labelled details', () {
    final noun = parse({
      'de': 'der Tisch',
      'ar': 'الترابيزة',
      'example': 'Der Tisch ist groß.',
      'exampleAr': 'الترابيزة كبيرة.',
      'wordType': 'noun',
      'plural': 'die Tische',
      'redemittel': ['Der Tisch ist frei.', 'am Tisch sitzen'],
    });
    expect(noun.wordType, 'noun');
    expect(noun.details, ['الجمع: die Tische']);
    expect(noun.redemittel.length, 2);
    expect(noun.speakable, 'Der Tisch ist groß.');

    final verb = parse({
      'de': 'helfen',
      'ar': 'يساعد',
      'wordType': 'verb',
      'verb': {
        'present3': 'er hilft',
        'praeteritum': 'half',
        'perfekt': 'hat geholfen',
        'auxiliary': 'haben',
      },
      'preposition': 'bei',
      'case': 'Dativ',
    });
    expect(verb.verb!.summary, 'er hilft · half · hat geholfen');
    expect(verb.details, [
      'التصريف: er hilft · half · hat geholfen',
      'بييجي مع: bei + Dativ',
    ]);
  });

  test('a partial verb object does not crash the details', () {
    final word = parse({
      'de': 'gehen',
      'ar': 'يروح',
      'verb': {'present3': 'er geht'},
    });
    expect(word.details, ['التصريف: er geht']);
  });

  test('the shipped level files parse, with and without the new fields', () {
    var withPlural = 0;
    var withVerb = 0;
    var withRedemittel = 0;
    var words = 0;
    for (final code in ['a1', 'a2', 'b1']) {
      final level = Level.fromJson(
        (jsonDecode(File('assets/content/$code.json').readAsStringSync())
                as Map<String, Object?>)['level']
            as Map<String, Object?>,
      );
      for (final word in level.allWords) {
        words++;
        if (word.plural != null) withPlural++;
        if (word.verb != null) withVerb++;
        if (word.redemittel.isNotEmpty) withRedemittel++;
        expect(
          word.example,
          isNotNull,
          reason: '$code ${word.de} has no example',
        );
      }
    }
    expect(words, 1544);
    expect(withPlural, greaterThan(600));
    expect(withVerb, greaterThan(300));
    expect(withRedemittel, greaterThan(1400));
  });
}
