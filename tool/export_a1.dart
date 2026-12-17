// ignore_for_file: avoid_print, avoid_relative_lib_imports, strict_top_level_inference
import 'dart:convert';

import '../lib/content.dart';

Map<String, Object?> _video(v) => {
  'id': v.id,
  'title': v.title,
  'seconds': v.seconds,
  'primary': v.primary,
};

Map<String, Object?> _word(w) => {
  'de': w.de,
  'ar': w.ar,
  if (w.example != null) 'example': w.example,
  if (w.exampleAr != null) 'exampleAr': w.exampleAr,
};

Map<String, Object?> _note(n) => {'title': n.title, 'lines': n.lines};

Map<String, Object?> _lesson(l) => {
  'id': l.id,
  'number': l.number,
  'title': l.title,
  'subtitle': l.subtitle,
  'goal': l.goal,
  'videos': [for (final v in l.videos) _video(v)],
  'notes': [for (final n in l.notes) _note(n)],
  'words': [for (final w in l.words) _word(w)],
};

void main() {
  final out = {
    'schemaVersion': 1,
    'level': {
      'code': levelA1.code,
      'title': levelA1.title,
      'line': levelA1.line,
      'lessons': [for (final l in levelA1.lessons) _lesson(l)],
    },
  };
  print(const JsonEncoder.withIndent(' ').convert(out));
}
