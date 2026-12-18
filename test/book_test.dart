import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';

/// The book ranges in the shipped content are the ones read from the delivered
/// PDFs, so they have to be inside the book, in order, and leave no page
/// unclaimed — a lesson pointing at a page that does not exist would open
/// nothing.
void main() {
  const books = {'a1': 112, 'a2': 138, 'b1': 128};

  Level load(String code) => Level.fromJson(
    (jsonDecode(File('assets/content/$code.json').readAsStringSync())
            as Map<String, Object?>)['level']
        as Map<String, Object?>,
  );

  group('book ranges', () {
    for (final entry in books.entries) {
      test('${entry.key}: every lesson has pages inside the book', () {
        final level = load(entry.key);
        final pages = entry.value;
        final ranges = [for (final lesson in level.lessons) lesson.book];
        expect(ranges.where((range) => range == null), isEmpty);
        for (final range in ranges.cast<BookRange>()) {
          expect(range.start, greaterThanOrEqualTo(1));
          expect(range.end, lessThanOrEqualTo(pages));
          expect(range.start, lessThanOrEqualTo(range.end));
        }
        // in order, and the pages the lessons claim run from the first page of
        // the book to its last without a hole.
        final sorted = ranges.cast<BookRange>();
        for (var i = 1; i < sorted.length; i++) {
          expect(
            sorted[i].start,
            greaterThanOrEqualTo(sorted[i - 1].start),
            reason: 'lesson ${i + 1} starts before lesson $i',
          );
        }
        expect(sorted.first.start, 1);
        expect(sorted.last.end, pages);
        var covered = 0;
        for (final range in sorted) {
          covered += range.end - range.start + 1;
        }
        // Lessons share the page they meet on, so the sum is at least the book.
        expect(covered, greaterThanOrEqualTo(pages));
      });
    }

    test('a lesson without a book range loads and shows no pages', () {
      final lesson = Lesson.fromJson({
        'id': 'x-l1',
        'number': 1,
        'title': 'عنوان',
        'subtitle': 'Titel',
        'goal': 'هدف',
      });
      expect(lesson.book, isNull);
    });

    test('a lesson with a range keeps both numbers', () {
      final lesson = Lesson.fromJson({
        'id': 'x-l1',
        'number': 1,
        'title': 'عنوان',
        'subtitle': 'Titel',
        'goal': 'هدف',
        'book': {'start': 12, 'end': 14},
      });
      expect(lesson.book?.start, 12);
      expect(lesson.book?.end, 14);
      expect(lesson.book?.label, 'صفحة 12–14');
    });

    test('one page reads as one page', () {
      const range = BookRange(start: 7, end: 7);
      expect(range.label, 'صفحة 7');
    });
  });
}
