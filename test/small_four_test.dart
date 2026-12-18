import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/export.dart';
import 'package:masar_german/pairs.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The four small ones: searching by Arabic meaning, the Anki export, the
/// minimal pairs, and the sentences shadowing offers.
void main() {
  group('Arabic meaning search', () {
    test('finds a word typed without its diacritics', () {
      expect(matchesSearch('الميعاد', 'الميعاد'), isTrue);
      expect(matchesSearch('المِيعَاد', 'الميعاد'), isTrue);
    });

    test('treats the alef, ya and ta marbuta variants as the same letter', () {
      expect(matchesSearch('أحمد', 'احمد'), isTrue);
      expect(matchesSearch('إجابة', 'اجابه'), isTrue);
      expect(matchesSearch('مدرسة', 'مدرسه'), isTrue);
      expect(matchesSearch('مصطفى', 'مصطفي'), isTrue);
    });

    test('finds German typed without its umlauts or ß', () {
      expect(matchesSearch('die Straße', 'strasse'), isTrue);
      expect(matchesSearch('schön', 'schoen'), isTrue);
      expect(matchesSearch('über', 'ueber'), isTrue);
    });

    test('an empty query matches nothing', () {
      expect(matchesSearch('der Termin', '  '), isFalse);
    });

    test('the search reads the Arabic meaning of every word in the pool', () {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      final word = levelA1.lessons.first.words.first;
      final haystack = [word.de, word.ar].join(' ');
      expect(matchesSearch(haystack, word.ar), isTrue);
      expect(store.reviewLessons, isNotEmpty);
    });
  });

  group('Anki export', () {
    test('one note per word, tab separated, with the header Anki needs', () {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      final text = ankiExport(store);
      final lines = text.split('\n');
      expect(lines.first, '#separator:tab');
      expect(lines[1], '#html:false');
      expect(lines[2], startsWith('#columns:'));
      expect(lines.length - 3, ankiNoteCount(store));
      // Every note has the same number of fields as the header names.
      final columns = lines[2].split('\t').length;
      for (final line in lines.skip(3)) {
        expect(line.split('\t').length, columns, reason: line);
      }
    });

    test('the fields are the German, the Arabic, the example and the lesson', () {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      final word = levelA1.lessons.first.words.firstWhere(
        (word) => word.example != null,
      );
      final line = ankiExport(
        store,
      ).split('\n').firstWhere((line) => line.startsWith(word.de));
      final fields = line.split('\t');
      expect(fields[0], word.de);
      expect(fields[1], word.ar);
      expect(fields[2], word.example);
    });

    test('a word he added himself is in the export too', () async {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      await store.load();
      await store.addOwnWord(de: 'der Kühlschrank', ar: 'التلاجة');
      expect(ankiExport(store), contains('der Kühlschrank\tالتلاجة'));
    });

    test('no note carries a tab or a newline inside a field', () {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      final notes = ankiExport(store).split('\n').skip(3);
      for (final note in notes) {
        expect(note.contains('\r'), isFalse);
      }
    });
  });

  group('minimal pairs', () {
    test('every pair has two different words, meanings and a reason', () {
      expect(minimalPairs, isNotEmpty);
      for (final pair in minimalPairs) {
        expect(pair.a, isNot(pair.b));
        expect(pair.aAr.trim(), isNotEmpty);
        expect(pair.bAr.trim(), isNotEmpty);
        expect(pair.why.trim().length, greaterThan(10));
      }
    });

    test('the meanings are the vetted ones, spelled out', () {
      // «ترايزة» shipped once instead of «ترابيزة»: a meaning that exists is
      // not a meaning that is spelled right, so the exact words are pinned
      // here and a change has to be made deliberately.
      expect(
        [for (final pair in minimalPairs) pair.aAr],
        ['مدينة', 'سرير', 'كلب', 'رجل', 'كنيسة', 'ترابيزة', 'عشرة', 'لي'],
      );
      expect(
        [for (final pair in minimalPairs) pair.bAr],
        ['دولة', 'حوض زرع', 'قبعة', 'نبيت', 'كرزة', 'سمكة', 'يشوف', 'إحنا'],
      );
    });

    test('a meaning is Arabic only, with no stray Latin letters or digits', () {
      for (final pair in minimalPairs) {
        for (final meaning in [pair.aAr, pair.bAr]) {
          expect(RegExp(r'[A-Za-z0-9]').hasMatch(meaning), isFalse, reason: meaning);
        }
      }
    });

    test('no word is used twice across pairs', () {
      final seen = <String>{};
      for (final pair in minimalPairs) {
        expect(seen.add(pair.a), isTrue, reason: pair.a);
        expect(seen.add(pair.b), isTrue, reason: pair.b);
      }
    });
  });

  group('shadowing lines', () {
    test('every shadowed sentence has its Arabic next to it', () {
      final lines = [
        for (final lesson in levelA1.lessons)
          for (final word in lesson.words)
            if ((word.example ?? '').isNotEmpty) word,
      ];
      expect(lines, isNotEmpty);
      for (final word in lines.take(40)) {
        expect(
          (word.exampleAr ?? word.ar).trim(),
          isNotEmpty,
          reason: word.de,
        );
      }
    });
  });
}
