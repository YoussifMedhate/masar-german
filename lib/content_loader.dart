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
  return levels;
}
