import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'model.dart';

/// Every level ships as one JSON file in assets/content. Adding a level is
/// adding a file to this list, nothing else.
const levelAssets = [
  'assets/content/a1.json',
  'assets/content/a2.json',
  'assets/content/b1.json',
];

Level _parseOne(String raw) {
  final data = jsonDecode(raw) as Map<String, Object?>;
  final level = data['level'] as Map<String, Object?>? ?? data;
  return Level.fromJson(level);
}

const extraWordsAsset = 'assets/content/extra_words.json';

/// Builds one themed pack per (level, theme) from the extra vocabulary file.
/// A missing file simply means no packs, so older content still loads.
List<Lesson> _packsFor(String levelCode, String raw) {
  final data = jsonDecode(raw) as Map<String, Object?>;
  final words = (data['words'] as List<Object?>? ?? const []);
  final byTheme = <String, List<Word>>{};
  for (final entry in words) {
    if (entry is! Map<String, Object?>) continue;
    if ('${entry['level']}' != levelCode) continue;
    final theme = '${entry['theme']}';
    final word = Word.fromJson({
      'de': entry['de'],
      'ar': entry['ar'],
      'example': entry['example'],
      'exampleAr': entry['exampleAr'],
      if (entry['plural'] != null) 'plural': entry['plural'],
      if (entry['prep'] != null) 'preposition': _prepOf('${entry['prep']}'),
      if (entry['prep'] != null) 'case': _caseOf('${entry['prep']}'),
      if (entry['forms'] != null) 'forms': entry['forms'],
    });
    byTheme.putIfAbsent(theme, () => []).add(word);
  }
  final packs = <Lesson>[];
  var index = 0;
  for (final entry in byTheme.entries) {
    index++;
    packs.add(
      Lesson(
        id: 'extra-${levelCode.toLowerCase()}-$index',
        number: 0,
        title: entry.key,
        subtitle: 'كلمات الموضوع',
        goal: 'كلمات إضافية في ${entry.key}',
        videos: const [],
        notes: const [],
        words: entry.value,
      ),
    );
  }
  return packs;
}

String? _prepOf(String prep) {
  final at = prep.indexOf(' + ');
  return at < 0 ? prep.trim() : prep.substring(0, at).trim();
}

String? _caseOf(String prep) {
  final at = prep.indexOf(' + ');
  return at < 0 ? null : prep.substring(at + 3).trim();
}

/// Parsing happens off the UI isolate so the first frame does not wait on
/// ~600 KB of content.
Future<List<Level>> loadLevels({
  List<String> assets = levelAssets,
  bool useIsolate = true,
}) async {
  final levels = <Level>[];
  for (final asset in assets) {
    try {
      final raw = await rootBundle.loadString(asset);
      levels.add(useIsolate ? await compute(_parseOne, raw) : _parseOne(raw));
    } catch (error) {
      debugPrint('level $asset could not be loaded: $error');
    }
  }
  levels.sort((a, b) => a.code.compareTo(b.code));
  try {
    final raw = await rootBundle.loadString(extraWordsAsset);
    for (final level in levels) {
      level.packs.addAll(_packsFor(level.code, raw));
    }
  } catch (error) {
    debugPrint('extra vocabulary could not be loaded: $error');
  }
  return levels;
}
