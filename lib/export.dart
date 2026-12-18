import 'model.dart';
import 'store.dart';

/// Text normalisation for searching: Arabic is typed with and without
/// diacritics and with different letters for the same sound, and German is
/// typed with or without umlauts and ß. A search that only compares raw
/// strings misses half of what he types.
String normalizeArabic(String value) {
  var out = value.trim().toLowerCase();
  // Diacritics and the tatweel.
  out = out.replaceAll(RegExp(r'[\u064B-\u0652\u0670\u0640]'), '');
  // The same letter typed five ways.
  out = out.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
  out = out.replaceAll('ى', 'ي');
  out = out.replaceAll('ة', 'ه');
  out = out.replaceAll('ؤ', 'و');
  out = out.replaceAll('ئ', 'ي');
  return out;
}

String normalizeGerman(String value) {
  var out = value.trim().toLowerCase();
  out = out.replaceAll('ä', 'ae');
  out = out.replaceAll('ö', 'oe');
  out = out.replaceAll('ü', 'ue');
  out = out.replaceAll('ß', 'ss');
  return out;
}

/// True when [haystack] holds [needle], with both sides normalised the way he
/// would type them.
bool matchesSearch(String haystack, String needle) {
  if (needle.trim().isEmpty) return false;
  final raw = needle.trim().toLowerCase();
  final hay = haystack.toLowerCase();
  if (hay.contains(raw)) return true;
  return normalizeArabic(hay).contains(normalizeArabic(raw)) ||
      normalizeGerman(hay).contains(normalizeGerman(raw));
}

/// A file Anki can import: one note per line, fields separated by tabs, a
/// header line that tells Anki the separator and the field order.
///
/// The words are the ones in his review pool, including the ones he added
/// himself, and each note carries the German, the Arabic meaning, the example
/// with its translation, the plural, and where it came from.
String ankiExport(Store store) {
  final seen = <String>{};
  final rows = <String>[];
  for (final lesson in store.reviewLessons) {
    for (final word in lesson.words) {
      final key = Store.wordKey(word);
      if (!seen.add(key)) continue;
      rows.add(
        [
          word.de,
          word.ar,
          word.example ?? '',
          word.exampleAr ?? '',
          word.plural ?? '',
          word.ipa ?? '',
          '${lesson.title} · ${lesson.subtitle}',
        ].map(_field).join('\t'),
      );
    }
  }
  return [
    '#separator:tab',
    '#html:false',
    '#columns:German\tArabic\tExample\tExampleArabic\tPlural\tIPA\tLesson',
    ...rows,
  ].join('\n');
}

/// A field cannot carry a tab or a newline in a tab-separated file.
String _field(String value) =>
    value.replaceAll('\t', ' ').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();

/// The name the exported file is saved under.
const ankiFileName = 'masar-german-anki.txt';

/// How many notes [ankiExport] would write.
int ankiNoteCount(Store store) {
  final seen = <String>{};
  for (final lesson in store.reviewLessons) {
    for (final word in lesson.words) {
      seen.add(Store.wordKey(word));
    }
  }
  return seen.length;
}

/// A word from the pool with its lesson, for the screens that list them.
typedef PoolWord = ({Lesson lesson, Word word});
