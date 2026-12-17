import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// Long lessons are cut into ~25-minute sittings, and the two new marks (video
/// watched, sitting finished) are saved with the rest of his progress.
void main() {
  final levels = [loadLevel('a1'), loadLevel('a2'), loadLevel('b1')];
  final lessons = [for (final level in levels) ...level.lessons];

  test('a short lesson is still exactly one session', () {
    final short = lessons.firstWhere((l) => l.studyMinutes <= 25);
    expect(short.sessions.length, 1);
    expect(short.sessions.single.videos.length, short.videos.length);
    expect(short.sessions.single.words.length, short.words.length);
  });

  test('every session keeps the lesson content whole and in order', () {
    for (final lesson in lessons) {
      final sessions = lesson.sessions;
      expect(sessions, isNotEmpty, reason: lesson.id);
      expect(
        [for (final s in sessions) ...s.videos.map((v) => v.id)],
        lesson.videos.map((v) => v.id).toList(),
        reason: '${lesson.id}: videos are split, never dropped or reordered',
      );
      expect(
        [for (final s in sessions) ...s.notes.map((n) => n.title)],
        lesson.notes.map((n) => n.title).toList(),
        reason: '${lesson.id}: notes stay whole',
      );
      expect(
        [for (final s in sessions) ...s.words.map((w) => w.de)],
        lesson.words.map((w) => w.de).toList(),
        reason: '${lesson.id}: words stay whole',
      );
      expect(
        [for (final s in sessions) s.index],
        [for (var i = 0; i < sessions.length; i++) i],
      );
    }
  });

  test('no session runs past the target unless one item is longer than it', () {
    for (final lesson in lessons) {
      for (final session in lesson.sessions) {
        final minutes =
            session.videos.fold(0, (sum, v) => sum + v.seconds) / 60 +
            session.notes.length +
            session.words.length / 3;
        final longestItem = [
          for (final v in session.videos) v.seconds / 60,
          for (final _ in session.notes) 1.0,
          for (final _ in session.words) 1 / 3,
        ].fold<double>(0, (a, b) => a > b ? a : b);
        expect(
          minutes,
          lessThanOrEqualTo(Lesson.sessionTarget + longestItem),
          reason: '${lesson.id} session ${session.index + 1} is $minutes min',
        );
      }
    }
  });

  test('the long A2 and B1 lessons really do split', () {
    final long = lessons.where((l) => l.studyMinutes > 60).toList();
    expect(long, isNotEmpty);
    for (final lesson in long) {
      expect(lesson.sessions.length, greaterThan(1), reason: lesson.id);
    }
  });

  test('a watched video and a finished session survive export and import',
      () async {
    final lesson = lessons.firstWhere((l) => l.sessions.length > 1);
    final store = Store(MemoryStorage(), levels: levels);
    await store.load();
    await store.setVideoWatched(lesson.id, lesson.videos.first.id, true);
    await store.markSessionDone(lesson.id, 0);
    expect(store.videoWatched(lesson.id, lesson.videos.first.id), isTrue);
    expect(store.sessionDone(lesson.id, 0), isTrue);
    expect(store.watchedCountOf(lesson), 1);
    expect(store.sessionsDoneOf(lesson), 1);

    final saved = store.exportJson();
    expect((jsonDecode(saved) as Map<String, Object?>)['v'], 8);

    final reopened = Store(MemoryStorage(saved), levels: levels);
    await reopened.load();
    expect(reopened.videoWatched(lesson.id, lesson.videos.first.id), isTrue);
    expect(reopened.sessionDone(lesson.id, 0), isTrue);

    // Un-marking is honest too: it clears the mark and the file follows.
    await reopened.setVideoWatched(lesson.id, lesson.videos.first.id, false);
    expect(reopened.videoWatched(lesson.id, lesson.videos.first.id), isFalse);
    expect(
      (jsonDecode(reopened.exportJson())
          as Map<String, Object?>)['videos'],
      isEmpty,
    );
  });

  test('a version 3 progress file still loads with no marks', () async {
    final lesson = lessons.firstWhere((l) => l.sessions.length > 1);
    final saved = jsonEncode({
      'v': 3,
      'appearance': 'dark',
      'activeLevel': 'A2',
      'done': ['a2-l1'],
      'days': ['2026-12-10'],
      'words': <String, Object?>{},
      'notes': {'a2-l1': 'ملاحظة قديمة'},
      'skills': {'production': 3},
      'startLessons': {'A2': 'a2-l1'},
    });
    final store = Store(MemoryStorage(saved), levels: levels);
    await store.load();
    expect(store.isDone('a2-l1'), isTrue);
    expect(store.note('a2-l1'), 'ملاحظة قديمة');
    expect(store.skill('production'), 3);
    expect(store.watchedVideos, isEmpty);
    expect(store.doneSessions, isEmpty);
    // And the next save writes the new version with empty marks.
    await store.setVideoWatched(lesson.id, lesson.videos.first.id, true);
    expect((jsonDecode(store.exportJson()) as Map<String, Object?>)['v'], 8);
  });

  test('the lesson opens on the first sitting he has not finished', () {
    final lesson = lessons.firstWhere((l) => l.sessions.length > 2);
    expect(lesson.firstOpenSession({}), 0);
    expect(lesson.firstOpenSession({'${lesson.id}|0'}), 1);
    expect(
      lesson.firstOpenSession({
        for (final s in lesson.sessions) '${lesson.id}|${s.index}',
      }),
      lesson.sessions.length - 1,
      reason: 'all done: it opens on the last one, not off the end',
    );
  });
}
