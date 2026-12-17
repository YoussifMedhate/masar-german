import 'dart:convert';
import 'dart:io';

import 'package:masar_german/model.dart';

/// Reads a shipped level file straight off disk, the same way the app reads it
/// from the bundle. One source of truth for the content: assets/content/*.json.
Level loadLevel(String code) => Level.fromJson(
  (jsonDecode(File('assets/content/$code.json').readAsStringSync())
          as Map<String, Object?>)['level']
      as Map<String, Object?>,
);

final levelA1 = loadLevel('a1');
