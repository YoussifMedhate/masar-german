import 'dart:async';

import 'package:flutter/services.dart';

/// One page of a level's book, rendered on the device from the PDF he chose.
class BookPage {
  const BookPage({required this.number, required this.png});

  /// The page number as the printed book counts it, not a zero-based index.
  final int number;
  final Uint8List png;
}

/// The level's printed book, as the app knows it.
///
/// The app does not carry the PDFs: they are the delivered books, and bundling
/// three of them would take the APK past the size we ship. He points the app at
/// the copy already on his phone, once per level, and the app renders the pages
/// of the lesson he is in.
class Book {
  const Book._();

  static const _channel = MethodChannel('masar/book');

  /// The name of the file the app is looking for, so the page can name it.
  static String fileName(String code) =>
      'masar-german-${code.toLowerCase()}-lessons-exercises.pdf';

  /// The file he picked for this level, or null when he has not picked one.
  static Future<String?> chosen(String code) async {
    try {
      return await _channel
          .invokeMethod<String>('chosen', {'level': code})
          .timeout(const Duration(seconds: 5));
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens the system file picker and remembers the PDF he picks.
  static Future<String?> pick(String code) async {
    try {
      return await _channel.invokeMethod<String>('pick', {'level': code});
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Renders pages [start] to [end] (both counted the way the book counts) of
  /// the file he picked. Empty when no book is set for the level.
  static Future<List<BookPage>> pages(
    String code,
    int start,
    int end,
  ) async {
    try {
      final raw = await _channel
          .invokeMethod<List<Object?>>('pages', {
            'level': code,
            'start': start,
            'end': end,
          })
          .timeout(const Duration(seconds: 20));
      return [
        for (final item in raw ?? const <Object?>[])
          if (item is Map)
            BookPage(
              number: (item['number'] as num).toInt(),
              png: item['png'] as Uint8List,
            ),
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    } on TimeoutException {
      return const [];
    }
  }
}
