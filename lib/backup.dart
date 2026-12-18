import 'dart:convert';
import 'dart:io';

import 'store.dart';

/// The backup file, and the copies the app keeps on the phone itself.
///
/// A backup is his progress file inside a small envelope that also says when it
/// was made, which app version made it, what it holds, and a checksum over the
/// progress. The envelope is what lets the restore screen tell him what a file
/// contains before it replaces anything, and catch a file that was edited or
/// truncated on the way.
const int backupFormat = 1;

/// A small non-cryptographic checksum (FNV-1a, 32 bit).
///
/// This is not a signature: it catches a file that was cut short or had a line
/// changed by hand, which is what goes wrong when a backup travels through a
/// chat app or a half-finished download. It does not protect against anyone who
/// deliberately wants to forge a backup.
String backupChecksum(String text) {
  var hash = 0x811c9dc5;
  for (final byte in utf8.encode(text)) {
    hash ^= byte;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

/// One backup, read back without applying it.
class BackupInfo {
  const BackupInfo({
    required this.at,
    required this.words,
    required this.lessons,
    required this.version,
    required this.progress,
    required this.wrapped,
  });

  /// When the backup was made. Null for an older export that carries no date.
  final DateTime? at;

  /// How many words and finished lessons the file holds.
  final int words;
  final int lessons;

  /// The progress format version inside the file.
  final int version;

  /// The progress JSON itself, ready to hand to `Store.importJson`.
  final String progress;

  /// True when the file was made by this backup screen, false when it is a
  /// plain progress file from the older export button.
  final bool wrapped;

  /// Reads a backup file, or a plain progress file from an older export.
  ///
  /// Throws [FormatException] with a sentence he can read when the text is not
  /// one of those, or when the checksum does not match.
  static BackupInfo parse(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('مش ملف نسخة احتياطية');
    }
    final envelope = decoded['masar_backup'];
    if (envelope is num) {
      final progress = decoded['progress'];
      if (progress is! Map<String, Object?>) {
        throw const FormatException('الملف مش مكتمل');
      }
      final body = jsonEncode(progress);
      final sum = decoded['sum'];
      if (sum is String && sum != backupChecksum(body)) {
        throw const FormatException('الملف اتغيّر أو ناقص، مش هيفتح');
      }
      final peek = ProgressPeek.of(body);
      final at = DateTime.tryParse('${decoded['at']}');
      return BackupInfo(
        at: at,
        words: peek.words,
        lessons: peek.lessons,
        version: peek.version,
        progress: body,
        wrapped: true,
      );
    }
    final peek = ProgressPeek.of(raw);
    return BackupInfo(
      at: null,
      words: peek.words,
      lessons: peek.lessons,
      version: peek.version,
      progress: raw,
      wrapped: false,
    );
  }
}

/// Wraps a progress file into a backup file.
String buildBackup(
  String progressJson, {
  required DateTime at,
  required String appVersion,
}) {
  final progress = jsonDecode(progressJson);
  if (progress is! Map<String, Object?>) {
    throw const FormatException('مش ملف تقدم');
  }
  final body = jsonEncode(progress);
  final peek = ProgressPeek.of(body);
  return const JsonEncoder.withIndent('  ').convert(<String, Object?>{
    'masar_backup': backupFormat,
    'at': at.toIso8601String(),
    'app': appVersion,
    'words': peek.words,
    'lessons': peek.lessons,
    'sum': backupChecksum(body),
    'progress': progress,
  });
}

/// What a file name for a backup looks like:
/// `masar-backup-20261218-172045.json`. The seconds are in the name so two
/// copies made in the same minute do not overwrite each other.
String backupFileName(DateTime at) {
  String two(int value) => value.toString().padLeft(2, '0');
  return 'masar-backup-${at.year}${two(at.month)}${two(at.day)}'
      '-${two(at.hour)}${two(at.minute)}${two(at.second)}.json';
}

/// One copy the app keeps on the phone.
class BackupEntry {
  const BackupEntry({
    required this.name,
    required this.at,
    required this.bytes,
    required this.words,
    required this.lessons,
  });

  final String name;
  final DateTime at;
  final int bytes;
  final int words;
  final int lessons;
}

/// What the backup screen needs from wherever the copies live, so a test can
/// run the screen without touching the phone's storage.
abstract interface class BackupSink {
  Future<List<BackupEntry>> list();
  Future<BackupEntry> take(
    String progressJson, {
    required DateTime at,
    required String appVersion,
  });
  Future<String> read(String name);
}

/// The copies kept in memory: for tests, never for the app.
class MemoryBackups implements BackupSink {
  final Map<String, String> _files = {};

  @override
  Future<List<BackupEntry>> list() async {
    final entries = <BackupEntry>[];
    for (final entry in _files.entries) {
      try {
        final info = BackupInfo.parse(entry.value);
        entries.add(
          BackupEntry(
            name: entry.key,
            at: info.at ?? DateTime(1970),
            bytes: utf8.encode(entry.value).length,
            words: info.words,
            lessons: info.lessons,
          ),
        );
      } catch (_) {
        continue;
      }
    }
    entries.sort((a, b) => b.at.compareTo(a.at));
    return entries;
  }

  @override
  Future<BackupEntry> take(
    String progressJson, {
    required DateTime at,
    required String appVersion,
  }) async {
    final text = buildBackup(progressJson, at: at, appVersion: appVersion);
    final name = backupFileName(at);
    _files[name] = text;
    final sorted = _files.keys.toList()..sort();
    while (sorted.length > BackupStore.keep) {
      _files.remove(sorted.removeAt(0));
    }
    final info = BackupInfo.parse(text);
    return BackupEntry(
      name: name,
      at: at,
      bytes: utf8.encode(text).length,
      words: info.words,
      lessons: info.lessons,
    );
  }

  @override
  Future<String> read(String name) async => _files[name]!;
}

/// The copies kept on the phone, newest first.
///
/// These are what makes a restore undoable: before anything replaces his
/// progress, the app writes what he has now into this folder first.
class BackupStore implements BackupSink {
  BackupStore(this.directory);

  final Future<Directory> Function() directory;

  /// How many copies the app keeps. Older ones fall off the end.
  static const keep = 5;

  @override
  Future<List<BackupEntry>> list() async {
    final dir = await directory();
    if (!await dir.exists()) return const [];
    final entries = <BackupEntry>[];
    await for (final item in dir.list()) {
      if (item is! File || !item.path.endsWith('.json')) continue;
      final name = item.uri.pathSegments.last;
      try {
        final text = await item.readAsString();
        final info = BackupInfo.parse(text);
        entries.add(
          BackupEntry(
            name: name,
            at: info.at ?? (await item.stat()).modified,
            bytes: await item.length(),
            words: info.words,
            lessons: info.lessons,
          ),
        );
      } catch (_) {
        // A file that cannot be read is not a backup; leave it out of the list
        // rather than offering him a restore that would fail.
        continue;
      }
    }
    entries.sort((a, b) => b.at.compareTo(a.at));
    return entries;
  }

  /// Writes a copy of [progressJson] and drops the oldest beyond [keep].
  @override
  Future<BackupEntry> take(
    String progressJson, {
    required DateTime at,
    required String appVersion,
  }) async {
    final dir = await directory();
    await dir.create(recursive: true);
    final text = buildBackup(progressJson, at: at, appVersion: appVersion);
    final file = File('${dir.path}/${backupFileName(at)}');
    await file.writeAsString(text, flush: true);
    await _prune(dir);
    final info = BackupInfo.parse(text);
    return BackupEntry(
      name: file.uri.pathSegments.last,
      at: at,
      bytes: await file.length(),
      words: info.words,
      lessons: info.lessons,
    );
  }

  @override
  Future<String> read(String name) async {
    final dir = await directory();
    return File('${dir.path}/$name').readAsString();
  }

  Future<void> _prune(Directory dir) async {
    final files = <FileSystemEntity>[];
    await for (final item in dir.list()) {
      if (item is File && item.path.endsWith('.json')) files.add(item);
    }
    if (files.length <= keep) return;
    files.sort((a, b) => a.path.compareTo(b.path));
    for (final old in files.take(files.length - keep)) {
      try {
        await old.delete();
      } catch (_) {
        // If one copy cannot be deleted, the rest still are.
      }
    }
  }
}
