import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/backup.dart';
import 'package:masar_german/store.dart';

import 'helpers.dart';

/// The cloud backup slice: the file that leaves the app, the copies kept on the
/// phone, and the promise that restoring one never costs him what he had.
void main() {
  final at = DateTime(2026, 12, 18, 17, 20, 45);

  Store storeWithProgress() {
    final store = Store(MemoryStorage(), levels: [levelA1]);
    final lesson = levelA1.lessons.first;
    store.doneLessons.add(lesson.id);
    store.words['${lesson.words.first.de}|${lesson.words.first.ar}'] =
        WordState(stage: 2, due: at);
    return store;
  }

  group('the backup file', () {
    test('a backup carries the counts it holds and the date it was made', () {
      final store = storeWithProgress();
      final text = buildBackup(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      final info = BackupInfo.parse(text);
      expect(info.wrapped, isTrue);
      expect(info.at, at);
      expect(info.words, store.words.length);
      expect(info.lessons, store.doneLessons.length);
      expect(info.version, Store.progressVersion);
    });

    test('what it carries restores into a real store', () {
      final store = storeWithProgress();
      final text = buildBackup(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      final info = BackupInfo.parse(text);
      final fresh = Store(MemoryStorage(), levels: [levelA1]);
      expect(fresh.words, isEmpty);
      fresh.importJson(info.progress);
      expect(fresh.words.length, store.words.length);
      expect(fresh.doneLessons.length, store.doneLessons.length);
    });

    test('a plain progress file from the old export button still restores', () {
      final store = storeWithProgress();
      final info = BackupInfo.parse(store.exportJson());
      expect(info.wrapped, isFalse);
      expect(info.at, isNull);
      expect(info.words, store.words.length);
    });

    test('a file whose progress was changed after it was made is refused', () {
      final store = storeWithProgress();
      final text = buildBackup(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      final decoded = jsonDecode(text) as Map<String, Object?>;
      final progress = decoded['progress']! as Map<String, Object?>;
      progress['done'] = <Object?>[];
      final tampered = jsonEncode(decoded);
      expect(
        () => BackupInfo.parse(tampered),
        throwsA(isA<FormatException>()),
      );
    });

    test('a truncated file is refused rather than half-applied', () {
      final store = storeWithProgress();
      final text = buildBackup(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      final cut = text.substring(0, text.length ~/ 2);
      expect(() => BackupInfo.parse(cut), throwsA(anything));
    });

    test('a file that is not a backup at all is refused', () {
      expect(
        () => BackupInfo.parse('{"hello": "world"}'),
        throwsA(isA<FormatException>()),
      );
    });

    test('the file name carries the date to the second', () {
      expect(backupFileName(at), 'masar-backup-20261218-172045.json');
    });
  });

  group('the copies on the phone', () {
    late Directory dir;
    late BackupStore backups;

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('masar-backup-test');
      backups = BackupStore(() async => Directory('${dir.path}/backups'));
    });

    tearDown(() async {
      if (await dir.exists()) await dir.delete(recursive: true);
    });

    test('a copy is written and reads back', () async {
      final store = storeWithProgress();
      final entry = await backups.take(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      expect(entry.words, store.words.length);
      expect(entry.bytes, greaterThan(0));
      final listed = await backups.list();
      expect(listed.length, 1);
      final text = await backups.read(listed.first.name);
      final info = BackupInfo.parse(text);
      final fresh = Store(MemoryStorage(), levels: [levelA1]);
      fresh.importJson(info.progress);
      expect(fresh.words.length, store.words.length);
    });

    test('the newest copy comes first', () async {
      for (var hour = 0; hour < 3; hour++) {
        await backups.take(
          storeWithProgress().exportJson(),
          at: DateTime(2026, 12, 18, hour, 0, 0),
          appVersion: '1.24.0',
        );
      }
      final listed = await backups.list();
      expect(listed.length, 3);
      expect(listed.first.at.hour, 2);
      expect(listed.last.at.hour, 0);
    });

    test('it keeps five and drops the oldest', () async {
      for (var hour = 0; hour < 8; hour++) {
        await backups.take(
          storeWithProgress().exportJson(),
          at: DateTime(2026, 12, 18, hour, 0, 0),
          appVersion: '1.24.0',
        );
      }
      final listed = await backups.list();
      expect(listed.length, BackupStore.keep);
      expect(listed.first.at.hour, 7);
      expect(listed.last.at.hour, 3);
    });

    test('two copies in the same minute do not overwrite each other', () async {
      await backups.take(
        storeWithProgress().exportJson(),
        at: DateTime(2026, 12, 18, 17, 20, 1),
        appVersion: '1.24.0',
      );
      await backups.take(
        storeWithProgress().exportJson(),
        at: DateTime(2026, 12, 18, 17, 20, 59),
        appVersion: '1.24.0',
      );
      expect((await backups.list()).length, 2);
    });

    test('restoring takes a copy of what he has before it replaces anything',
        () async {
      final store = storeWithProgress();
      final good = buildBackup(
        store.exportJson(),
        at: at,
        appVersion: '1.24.0',
      );
      // He keeps working after that copy was made.
      store.doneLessons.add(levelA1.lessons[1].id);
      store.words['extra|إضافي'] = WordState(stage: 1, due: at);
      final before = store.words.length;

      // The restore path the screen uses: copy first, then apply.
      await backups.take(store.exportJson(), at: at, appVersion: '1.24.0');
      final info = BackupInfo.parse(good);
      await store.importJson(info.progress);

      expect(store.words.length, before - 1);
      final safety = (await backups.list()).first;
      final safetyText = await backups.read(safety.name);
      final safetyInfo = BackupInfo.parse(safetyText);
      expect(safetyInfo.words, before);
    });
  });

  group('the date on the screen', () {
    test('an older progress file has no backup date and still loads', () {
      final store = Store(MemoryStorage(), levels: [levelA1]);
      final old = store.exportJson();
      expect(old.contains('lastBackup'), isFalse);
      final reopened = Store(MemoryStorage(old), levels: [levelA1]);
      return reopened.load().then((_) {
        expect(reopened.lastBackupAt, isNull);
      });
    });

    test('the date survives a save and a reload', () async {
      final storage = MemoryStorage();
      final store = Store(storage, levels: [levelA1]);
      await store.markBackup(at);
      expect(store.exportJson().contains('lastBackup'), isTrue);
      final reopened = Store(storage, levels: [levelA1]);
      await reopened.load();
      expect(reopened.lastBackupAt, at);
    });
  });
}
