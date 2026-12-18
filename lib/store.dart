import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'exam.dart';
import 'fsrs.dart';
import 'model.dart';
import 'reading.dart';
import 'xp.dart';

/// Where the learner's progress is kept. Tests swap in [MemoryStorage].
abstract class Storage {
  Future<String?> read();
  Future<void> write(String data);
}

class MemoryStorage implements Storage {
  MemoryStorage([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String data) async => value = data;
}

class FileStorage implements Storage {
  FileStorage([this.fileName = 'progress.json']);

  final String fileName;
  File? _file;

  Future<File> _resolve() async {
    final cached = _file;
    if (cached != null) return cached;
    final dir = await getApplicationSupportDirectory();
    return _file = File('${dir.path}/$fileName');
  }

  @override
  Future<String?> read() async {
    final file = await _resolve();
    if (!await file.exists()) return null;
    return file.readAsString();
  }

  @override
  Future<void> write(String data) async {
    final file = await _resolve();
    await file.parent.create(recursive: true);
    await file.writeAsString(data, flush: true);
  }
}

/// One word's place in the review schedule.
class WordState {
  WordState({this.stage = 0, DateTime? due, this.right = 0, this.wrong = 0})
    : due = due ?? DateTime(2000);

  int stage;
  DateTime due;
  int right;
  int wrong;

  /// The FSRS memory state. Null on a card saved before FSRS, until the
  /// migration fills it in from the old stage and due date.
  FsrsCard? card;

  Map<String, Object?> toJson() => {
    'stage': stage,
    'due': due.toIso8601String(),
    'right': right,
    'wrong': wrong,
    if (card != null) 'fsrs': card!.toJson(),
  };

  static WordState fromJson(Map<String, Object?> json) {
    final raw = json['fsrs'];
    return WordState(
      stage: (json['stage'] as num?)?.toInt() ?? 0,
      due: DateTime.tryParse('${json['due']}') ?? DateTime(2000),
      right: (json['right'] as num?)?.toInt() ?? 0,
      wrong: (json['wrong'] as num?)?.toInt() ?? 0,
    )..card = raw is Map<String, Object?> ? FsrsCard.fromJson(raw) : null;
  }
}

/// One grammar rule's card: the FSRS memory state plus the answers that fed it.
/// Kept apart from [WordState] because a rule is not a word: it has no lesson,
/// no meaning, and its own schedule.
class GrammarState {
  GrammarState({this.card, this.right = 0, this.wrong = 0, this.lastAt, this.lastCorrect});

  FsrsCard? card;
  int right;
  int wrong;

  /// When he last answered an item on this rule, and whether he got it right.
  DateTime? lastAt;
  bool? lastCorrect;

  Map<String, Object?> toJson() => {
    'right': right,
    'wrong': wrong,
    if (card != null) 'fsrs': card!.toJson(),
    if (lastAt != null) 'last': lastAt!.toIso8601String(),
    if (lastCorrect != null) 'ok': lastCorrect,
  };

  static GrammarState fromJson(Map<String, Object?> json) {
    final raw = json['fsrs'];
    return GrammarState(
      card: raw is Map<String, Object?> ? FsrsCard.fromJson(raw) : null,
      right: (json['right'] as num?)?.toInt() ?? 0,
      wrong: (json['wrong'] as num?)?.toInt() ?? 0,
      lastAt: DateTime.tryParse('${json['last']}'),
      lastCorrect: json['ok'] is bool ? json['ok'] as bool : null,
    );
  }
}

class DueWord {
  const DueWord(this.lesson, this.word, this.state);

  final Lesson lesson;
  final Word word;
  final WordState state;
}

/// Everything the app remembers: which lessons are finished, where each word
/// sits in the spaced schedule, and which days he studied.
/// One wrong answer, kept so mistakes can be grouped into patterns later.
class Mistake {
  const Mistake({
    required this.wordKey,
    required this.german,
    required this.kind,
    required this.pattern,
    required this.at,
  });

  factory Mistake.fromJson(Map<String, Object?> json) => Mistake(
    wordKey: '${json['word']}',
    german: '${json['de']}',
    kind: '${json['kind']}',
    pattern: json['pattern'] as String?,
    at: DateTime.tryParse('${json['at']}') ?? DateTime(2000),
  );

  final String wordKey;
  final String german;
  final String kind;
  final String? pattern;
  final DateTime at;

  Map<String, Object?> toJson() => {
    'word': wordKey,
    'de': german,
    'kind': kind,
    'pattern': pattern,
    'at': at.toIso8601String(),
  };
}

/// A saved unit checkpoint: how many he got right in each of the four skills,
/// and when. Kept per unit so the level page can show the last score.
class CheckpointResult {
  CheckpointResult(this.skills, this.at);

  factory CheckpointResult.fromJson(Map<String, Object?> json) {
    final skills = <String, List<int>>{};
    for (final entry
        in (json['skills'] as Map<String, Object?>? ?? const {}).entries) {
      final value = entry.value;
      if (value is List &&
          value.length == 2 &&
          value[0] is num &&
          value[1] is num) {
        skills[entry.key] = [
          (value[0] as num).toInt(),
          (value[1] as num).toInt(),
        ];
      }
    }
    return CheckpointResult(
      skills,
      DateTime.tryParse('${json['at']}') ?? DateTime(2000),
    );
  }

  /// Skill name to [right, asked].
  final Map<String, List<int>> skills;
  final DateTime at;

  int get right => skills.values.fold(0, (sum, value) => sum + value[0]);
  int get total => skills.values.fold(0, (sum, value) => sum + value[1]);

  int rightOf(String skill) => skills[skill]?[0] ?? 0;
  int totalOf(String skill) => skills[skill]?[1] ?? 0;

  Map<String, Object?> toJson() => {
    'skills': skills,
    'at': at.toIso8601String(),
  };
}

class Store extends ChangeNotifier {
  Store(
    this._storage, {
    DateTime Function()? clock,
    this.levels = const [],
    this.activeLevel = 'A1',
  }) : _clock = clock ?? DateTime.now;

  final Storage _storage;
  final DateTime Function() _clock;

  /// Every level the app ships, in order.
  final List<Level> levels;

  /// Which level the home page and the review tab work on.
  String activeLevel;

  /// Every lesson across every level, in level order.
  List<Lesson> get lessons => [for (final level in levels) ...level.lessons];

  /// Themed vocabulary packs: reviewable, never counted as lessons.
  List<Lesson> get packLessons => [for (final level in levels) ...level.packs];

  /// Everything that carries reviewable words: lessons and packs.
  /// The words he added himself. They are his own content, so they live in the
  /// progress file rather than in the shipped level files.
  final List<Word> ownWords = [];

  /// The id of the lesson that holds his own words.
  static const ownLessonId = 'own';

  /// The lesson that holds his own words, so the review schedule can treat them
  /// like any other word without a second code path.
  Lesson get ownLesson => Lesson(
    id: ownLessonId,
    number: 0,
    title: 'كلماتي',
    subtitle: 'Meine Wörter',
    goal: 'كلمات ضفتها بنفسك، وبتدخل المراجعة زي أي كلمة تانية.',
    videos: const [],
    notes: const [],
    words: List.unmodifiable(ownWords),
  );

  List<Lesson> get reviewLessons => [
    ...lessons,
    ...packLessons,
    if (ownWords.isNotEmpty) ownLesson,
  ];

  Level? levelByCode(String code) {
    for (final level in levels) {
      if (level.code == code) return level;
    }
    return null;
  }

  Level? get activeLevelData => levelByCode(activeLevel) ?? levels.firstOrNull;

  /// The lesson that closes a level: it replays videos and words from earlier
  /// lessons, so it must not count as new content in progress maths.
  bool isReviewLesson(Lesson lesson) {
    final level = levelByCode(lesson.id.split('-').first.toUpperCase());
    if (level == null || level.lessons.isEmpty) return false;
    if (level.lessons.last.id != lesson.id) return false;
    final earlier = <String>{
      for (final other in level.lessons)
        if (other.id != lesson.id)
          for (final video in other.videos) video.id,
    };
    return lesson.videos.isNotEmpty &&
        lesson.videos.every((video) => earlier.contains(video.id));
  }

  /// The level-review lesson closes a level; it still counts as a lesson in
  /// progress, it is only exempt from the duplicate rules when importing.

  /// How soon a word he just missed comes back.
  static const relearnGap = Duration(minutes: 10);

  /// Days between reviews, by stage. Stage 1 is the day after the lesson, and
  /// the last stage waits seventy-five days.
  static const intervals = [1, 3, 7, 16, 35, 75];

  final Set<String> doneLessons = {};

  /// Videos he has watched, keyed `lessonId|videoId`, and the sittings of
  /// long lessons he has finished, keyed `lessonId|sessionIndex`.
  final Set<String> watchedVideos = {};
  final Set<String> doneSessions = {};

  /// The last checkpoint result per unit, keyed `levelCode|u<first number>`.
  final Map<String, CheckpointResult> checkpoints = {};

  /// The scheduler every card goes through, and the log of wrong answers.
  final Fsrs fsrs = const Fsrs();
  final List<Mistake> mistakes = [];

  /// A mock exam in progress, if there is one. Its timestamps are stored, so a
  /// killed app comes back with the time it really has left.
  ExamAttempt? examAttempt;

  /// How many brand-new words a day may enter the schedule. Dropping a whole
  /// deck in at once would bury him; fifteen a day keeps a session sane.
  int newCardsPerDay = 15;

  /// The sizes the settings screen offers.
  static const newCardChoices = [5, 10, 15, 20, 30, 40];

  /// How many cards one review sitting takes. A big backlog comes back in the
  /// next sitting instead of one endless session.
  int sessionCap = 60;

  static const sessionCapChoices = [20, 40, 60, 100];
  final Map<String, WordState> words = {};

  /// Grammar rules he has answered items on, keyed by rule id. A rule with no
  /// entry has never been measured, which is not the same as being due.
  final Map<String, GrammarState> grammar = {};

  /// The last result of each graded text, by text id.
  final Map<String, ReadingResult> reading = {};

  /// Experience earned from work, and the keys that have already paid out.
  /// The keys are what make a second answer on the same exercise pay nothing.
  int xp = 0;
  final Set<String> xpAwards = {};

  /// Words he starred to keep close, keyed the same way as [words].
  final Set<String> favourites = {};
  final Set<String> studyDays = {};

  /// His own notes, keyed by lesson id.
  final Map<String, String> notes = {};

  /// How much of each skill he has actually practised, so progress is not just
  /// a lesson count: production, listening, writing, speaking.
  final Map<String, int> skills = {};

  /// Where a placement test said he should start, per level code.
  final Map<String, String> startLessons = {};
  String appearance = 'system';

  /// When he last took a copy of his progress off the phone, or null when he
  /// never has. Only a real copy sets this: the screen says «لسه» until then
  /// rather than claiming a backup that never happened.
  DateTime? lastBackupAt;
  bool loaded = false;

  DateTime get now => _clock();

  /// A word's identity is the word itself, not the lesson it showed up in, so
  /// the same word and meaning in three lessons is one card with one schedule.
  /// Homographs that mean different things (ihr = you plural, ihr = her/their)
  /// stay separate cards, which is why the meaning is part of the identity.
  static String wordKey(Word word) => '${_norm(word.de)}#${_norm(word.ar)}';

  static String _norm(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

  Lesson? lessonOf(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<Word> wordsOf(Lesson lesson) => lesson.words;

  /// The one file format this app reads and writes. Bump it only with a
  /// migration; the importer refuses anything newer.
  static const progressVersion = 8;

  Future<void> load() async {
    final raw = await _storage.read();
    if (raw != null && raw.isNotEmpty) {
      try {
        _apply(jsonDecode(raw) as Map<String, Object?>);
      } catch (_) {
        // A corrupt file should never keep him out of the app.
        _clearProgress();
      }
    }
    loaded = true;
    notifyListeners();
  }

  void _apply(Map<String, Object?> data) {
    xp = (data['xp'] as num?)?.toInt() ?? 0;
    xpAwards
      ..clear()
      ..addAll([
        for (final key in (data['xpAwards'] as List<Object?>? ?? const []))
          if (key is String) key,
      ]);
    ownWords.clear();
    for (final raw in (data['own'] as List<Object?>? ?? const [])) {
      if (raw is Map) ownWords.add(Word.fromJson(raw.cast<String, Object?>()));
    }
    reading.clear();
    final readingRaw = data['reading'];
    if (readingRaw is Map) {
      for (final entry in readingRaw.entries) {
        if (entry.value is Map) {
          reading['${entry.key}'] = ReadingResult.fromJson(
            (entry.value as Map).cast<String, Object?>(),
          );
        }
      }
    }
    appearance = (data['appearance'] as String?) ?? 'system';
    lastBackupAt = DateTime.tryParse('${data['lastBackup'] ?? ''}');
    final stored = data['activeLevel'] as String?;
    if (stored != null && levelByCode(stored) != null) activeLevel = stored;
    for (final id in (data['done'] as List<Object?>? ?? const [])) {
      if (id is String) doneLessons.add(id);
    }
    for (final day in (data['days'] as List<Object?>? ?? const [])) {
      if (day is String) studyDays.add(day);
    }
    for (final key in (data['videos'] as List<Object?>? ?? const [])) {
      if (key is String) watchedVideos.add(key);
    }
    for (final key in (data['sessions'] as List<Object?>? ?? const [])) {
      if (key is String) doneSessions.add(key);
    }
    for (final key in (data['favs'] as List<Object?>? ?? const [])) {
      if (key is String) favourites.add(key);
    }
    final exam = data['exam'];
    if (exam is Map<String, Object?>) examAttempt = ExamAttempt.fromJson(exam);
    final rules = data['grammar'];
    if (rules is Map<String, Object?>) {
      for (final entry in rules.entries) {
        final value = entry.value;
        if (value is Map<String, Object?>) {
          grammar[entry.key] = GrammarState.fromJson(value);
        }
      }
    }
    final perDay = (data['newPerDay'] as num?)?.toInt();
    if (perDay != null) newCardsPerDay = perDay.clamp(0, 100);
    final cap = (data['cap'] as num?)?.toInt();
    if (cap != null) sessionCap = cap.clamp(5, 500);
    for (final entry in (data['mistakes'] as List<Object?>? ?? const [])) {
      if (entry is Map<String, Object?>) mistakes.add(Mistake.fromJson(entry));
    }
    for (final entry
        in (data['checkpoints'] as Map<String, Object?>? ?? const {}).entries) {
      if (entry.value is Map<String, Object?>) {
        checkpoints[entry.key] = CheckpointResult.fromJson(
          entry.value as Map<String, Object?>,
        );
      }
    }
    final version = (data['v'] as num?)?.toInt() ?? 1;
    for (final entry in (data['notes'] as Map<String, Object?>? ?? const {})
        .entries) {
      if (entry.value is String && (entry.value as String).trim().isNotEmpty) {
        notes[entry.key] = entry.value as String;
      }
    }
    for (final entry in (data['skills'] as Map<String, Object?>? ?? const {})
        .entries) {
      final value = entry.value;
      if (value is num) skills[entry.key] = value.toInt();
    }
    for (final entry
        in (data['startLessons'] as Map<String, Object?>? ?? const {}).entries) {
      if (entry.value is String) startLessons[entry.key] = entry.value as String;
    }
    final rawWords = (data['words'] as Map<String, Object?>?) ?? const {};
    rawWords.forEach((key, value) {
      if (value is! Map<String, Object?>) return;
      final moved = version >= 2 ? key : _migrateKey(key);
      if (moved == null) return;
      _mergeState(words, moved, WordState.fromJson(value));
    });
  }

  /// Version 1 keyed a word by `lessonId|German`, which gave the same word one
  /// card per lesson. Move those cards onto the word's own identity, keeping
  /// the furthest-along schedule when two lessons had it.
  String? _migrateKey(String oldKey) {
    final at = oldKey.lastIndexOf('|');
    final german = _norm(at < 0 ? oldKey : oldKey.substring(at + 1));
    for (final lesson in lessons) {
      for (final word in lesson.words) {
        if (_norm(word.de) == german) return wordKey(word);
      }
    }
    return null;
  }

  static void _mergeState(
    Map<String, WordState> into,
    String key,
    WordState state,
  ) {
    final existing = into[key];
    if (existing == null) {
      into[key] = state;
      return;
    }
    final furthest = state.stage > existing.stage ? state : existing;
    existing.stage = furthest.stage;
    existing.due = furthest.due;
    if (state.right > existing.right) existing.right = state.right;
    if (state.wrong > existing.wrong) existing.wrong = state.wrong;
  }

  void _clearProgress() {
    doneLessons.clear();
    watchedVideos.clear();
    doneSessions.clear();
    checkpoints.clear();
    mistakes.clear();
    words.clear();
    studyDays.clear();
    favourites.clear();
    notes.clear();
    skills.clear();
    startLessons.clear();
  }

  String _encode() => jsonEncode(<String, Object?>{
    'v': progressVersion,
    'appearance': appearance,
    'activeLevel': activeLevel,
    'done': doneLessons.toList()..sort(),
    'videos': watchedVideos.toList()..sort(),
    'sessions': doneSessions.toList()..sort(),
    'checkpoints': {
      for (final entry in checkpoints.entries) entry.key: entry.value.toJson(),
    },
    'mistakes': [for (final mistake in mistakes) mistake.toJson()],
    'newPerDay': newCardsPerDay,
    'cap': sessionCap,
    if (examAttempt != null) 'exam': examAttempt!.toJson(),
    'favs': favourites.toList()..sort(),
    'days': studyDays.toList()..sort(),
    'words': {for (final e in words.entries) e.key: e.value.toJson()},
    'grammar': {for (final e in grammar.entries) e.key: e.value.toJson()},
    if (reading.isNotEmpty)
      'reading': {for (final e in reading.entries) e.key: e.value.toJson()},
    if (ownWords.isNotEmpty)
      'own': [
        for (final word in ownWords)
          {
            'de': word.de,
            'ar': word.ar,
            if (word.plural != null) 'plural': word.plural,
            if (word.example != null) 'example': word.example,
            if (word.exampleAr != null) 'exampleAr': word.exampleAr,
            if (word.wordType != null) 'wordType': word.wordType,
          },
      ],
    'notes': notes,
    'skills': skills,
    'startLessons': startLessons,
    if (lastBackupAt != null) 'lastBackup': lastBackupAt!.toIso8601String(),
    if (xp > 0) 'xp': xp,
    if (xpAwards.isNotEmpty) 'xpAwards': xpAwards.toList()..sort(),
  });

  String note(String lessonId) => notes[lessonId] ?? '';

  Future<void> setNote(String lessonId, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      notes.remove(lessonId);
    } else {
      notes[lessonId] = trimmed;
    }
    await save();
    notifyListeners();
  }

  int skill(String name) => skills[name] ?? 0;

  Future<void> bumpSkill(String name, [int by = 1]) async {
    skills[name] = (skills[name] ?? 0) + by;
    await save();
    notifyListeners();
  }

  /// The lesson a placement test suggested for a level, if any.
  Lesson? startLessonFor(String levelCode) {
    final id = startLessons[levelCode];
    if (id == null) return null;
    for (final lesson in lessons) {
      if (lesson.id == id) return lesson;
    }
    return null;
  }

  Future<void> setStartLesson(String levelCode, Lesson lesson) async {
    startLessons[levelCode] = lesson.id;
    await save();
    notifyListeners();
  }

  Future<void> save() async {
    await _storage.write(_encode());
  }

  /// The whole progress file as text, for the export button.
  String exportJson() => _encode();

  /// Records that a copy of his progress really left the app, so the backup
  /// screen can show the true date instead of guessing one.
  Future<void> markBackup(DateTime at) async {
    lastBackupAt = at;
    await save();
    notifyListeners();
  }

  /// What a progress file holds, read without touching the progress on the
  /// phone, so the import screen can say what it is about to replace things
  /// with before he agrees.
  static ProgressPeek peek(String raw) => ProgressPeek.of(raw);

  /// Replaces everything with a pasted progress file. Throws [FormatException]
  /// when the text is not one this version understands.
  Future<void> importJson(String raw) async {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('مش ملف تقدم');
    }
    final version = decoded['v'];
    if (version is! num || version < 1) {
      throw const FormatException('الملف مش من مسار ألماني');
    }
    if (version > progressVersion) {
      throw const FormatException('الملف من نسخة أحدث من التطبيق');
    }
    _clearProgress();
    _apply(decoded);
    await save();
    notifyListeners();
  }

  bool isDone(String lessonId) => doneLessons.contains(lessonId);

  bool videoWatched(String lessonId, String videoId) =>
      watchedVideos.contains('$lessonId|$videoId');

  Future<void> setVideoWatched(
    String lessonId,
    String videoId,
    bool watched,
  ) async {
    final key = '$lessonId|$videoId';
    if (watched) {
      watchedVideos.add(key);
    } else {
      watchedVideos.remove(key);
    }
    await save();
    notifyListeners();
  }

  int watchedCountOf(Lesson lesson) => lesson.videos
      .where((video) => videoWatched(lesson.id, video.id))
      .length;

  bool sessionDone(String lessonId, int index) =>
      doneSessions.contains('$lessonId|$index');

  int sessionsDoneOf(Lesson lesson) => lesson.sessions
      .where((session) => sessionDone(lesson.id, session.index))
      .length;

  Future<void> markSessionDone(String lessonId, int index) async {
    doneSessions.add('$lessonId|$index');
    await save();
    notifyListeners();
  }

  /// The lessons his misses came from, worst first, read from the mistake log.
  List<({Lesson lesson, int count})> weakLessonsByMistakes() {
    final counts = <String, int>{};
    for (final mistake in mistakes) {
      counts[mistake.wordKey] = (counts[mistake.wordKey] ?? 0) + 1;
    }
    final byLesson = <String, int>{};
    final seen = <String>{};
    for (final lesson in reviewLessons) {
      for (final word in lesson.words) {
        final key = wordKey(word);
        if (!seen.add(key)) continue;
        final count = counts[key];
        if (count == null) continue;
        byLesson[lesson.id] = (byLesson[lesson.id] ?? 0) + count;
      }
    }
    final out = <({Lesson lesson, int count})>[];
    for (final entry in byLesson.entries) {
      final lesson = lessonOf(entry.key);
      if (lesson != null) out.add((lesson: lesson, count: entry.value));
    }
    out.sort((a, b) => b.count.compareTo(a.count));
    return out;
  }

  /// The grammar patterns behind his misses, most frequent first.
  List<({String pattern, int count})> weakPatterns() {
    final counts = <String, int>{};
    for (final mistake in mistakes) {
      final pattern = mistake.pattern;
      if (pattern == null) continue;
      counts[pattern] = (counts[pattern] ?? 0) + 1;
    }
    final out = [
      for (final entry in counts.entries)
        (pattern: entry.key, count: entry.value),
    ];
    out.sort((a, b) => b.count.compareTo(a.count));
    return out;
  }

  /// A unit's identity is its level and where it starts, so renaming a unit
  /// never loses its saved score.
  static String unitKey(String levelCode, Unit unit) =>
      '$levelCode|u${unit.from}';

  CheckpointResult? checkpointOf(String levelCode, Unit unit) =>
      checkpoints[unitKey(levelCode, unit)];

  Future<void> saveCheckpoint(
    String levelCode,
    Unit unit,
    CheckpointResult result,
  ) async {
    checkpoints[unitKey(levelCode, unit)] = result;
    _award('cp:${unitKey(levelCode, unit)}', Xp.checkpoint);
    _markStudied();
    await save();
    notifyListeners();
  }

  Future<void> clearSessionDone(String lessonId, int index) async {
    doneSessions.remove('$lessonId|$index');
    await save();
    notifyListeners();
  }

  int doneCount(List<Lesson> of) => of.where((l) => isDone(l.id)).length;

  double progress(List<Lesson> of) =>
      of.isEmpty ? 0 : doneCount(of) / of.length;

  Lesson? nextLesson(List<Lesson> of) {
    for (final lesson in of) {
      if (!isDone(lesson.id)) return lesson;
    }
    return null;
  }

  /// One entry per word, not per lesson: a word repeated across lessons is a
  /// single card. [limit] is only for showing a short list; a review session
  /// passes nothing so every due word is asked.
  List<DueWord> dueQueue(List<Lesson> of, {int? limit}) {
    final queue = <DueWord>[];
    final seen = <String>{};
    final current = now;
    for (final lesson in of) {
      for (final word in lesson.words) {
        if (!seen.add(wordKey(word))) continue;
        final state = words[wordKey(word)];
        if (state == null) continue;
        if (!state.due.isAfter(current)) queue.add(DueWord(lesson, word, state));
      }
    }
    queue.sort((a, b) => a.state.due.compareTo(b.state.due));
    final cap = limit ?? queue.length;
    return queue.length > cap ? queue.sublist(0, cap) : queue;
  }

  int dueCount(List<Lesson> of) {
    final current = now;
    final seen = <String>{};
    var count = 0;
    for (final lesson in of) {
      for (final word in lesson.words) {
        if (!seen.add(wordKey(word))) continue;
        final state = words[wordKey(word)];
        if (state != null && !state.due.isAfter(current)) count++;
      }
    }
    return count;
  }

  Future<void> startExam(ExamPlan plan) async {
    examAttempt = ExamAttempt.start(plan, now);
    await save();
    notifyListeners();
  }

  Future<void> saveExam(ExamAttempt attempt) async {
    examAttempt = attempt;
    if (attempt.answers.isNotEmpty) {
      _award(
        'exam:${attempt.levelCode}:${attempt.sectionStartedAt.millisecondsSinceEpoch}',
        Xp.checkpoint,
      );
      _markStudied();
    }
    await save();
    notifyListeners();
  }

  Future<void> clearExam() async {
    examAttempt = null;
    await save();
    notifyListeners();
  }

  Future<void> setSessionCap(int value) async {
    sessionCap = value.clamp(5, 500);
    await save();
    notifyListeners();
  }

  Future<void> setNewCardsPerDay(int value) async {
    newCardsPerDay = value.clamp(0, 100);
    await save();
    notifyListeners();
  }

  /// How many new words were introduced today: a card whose first answer was
  /// today counts, and nothing else does.
  int get newIntroducedToday {
    var count = 0;
    for (final state in words.values) {
      final card = state.card;
      final first = card?.lastReview;
      if (card == null || first == null || card.reviews != 1) continue;
      if (dayKey(first) == dayKey(now)) count++;
    }
    return count;
  }

  int get newRoomToday =>
      (newCardsPerDay - newIntroducedToday).clamp(0, newCardsPerDay);

  /// The new words the session may introduce today, in lesson order, never
  /// more than the daily cap allows.
  List<DueWord> newQueue(List<Lesson> of, {int? limit}) {
    final room = limit ?? newRoomToday;
    final out = <DueWord>[];
    final seen = <String>{};
    for (final lesson in of.where((lesson) => lesson.id != ownLessonId)) {
      for (final word in lesson.words) {
        final key = wordKey(word);
        if (!seen.add(key)) continue;
        if (words.containsKey(key)) continue;
        if (out.length >= room) break;
        out.add(DueWord(lesson, word, WordState(stage: 0, due: now)));
      }
    }
    // His own words are the ones he asked for by hand. The daily cap is about
    // how much new lesson vocabulary a day carries, so it does not hold them
    // back: a word he typed in shows up the next time he reviews.
    for (final lesson in of.where((lesson) => lesson.id == ownLessonId)) {
      for (final word in lesson.words) {
        final key = wordKey(word);
        if (!seen.add(key)) continue;
        if (words.containsKey(key)) continue;
        out.add(DueWord(lesson, word, WordState(stage: 0, due: now)));
      }
    }
    return out;
  }

  DateTime? nextDue(List<Lesson> of) {
    DateTime? next;
    final seen = <String>{};
    for (final lesson in of) {
      for (final word in lesson.words) {
        if (!seen.add(wordKey(word))) continue;
        final state = words[wordKey(word)];
        if (state == null || !state.due.isAfter(now)) continue;
        if (next == null || state.due.isBefore(next)) next = state.due;
      }
    }
    return next;
  }

  /// The lesson's words that have never been asked: no card, no schedule.
  List<Word> newWordsOf(Lesson lesson) {
    final seen = <String>{};
    return [
      for (final word in lesson.words)
        if (words[wordKey(word)] == null && seen.add(wordKey(word))) word,
    ];
  }

  /// Pays [amount] once for [key]. A key that has already paid pays nothing,
  /// so answering the same exercise again, reloading, or importing an older
  /// file can never pay twice.
  void _award(String key, int amount) {
    if (!xpAwards.add(key)) return;
    xp += amount;
  }

  /// The level his total XP reaches.
  int get xpLevel => Xp.levelFor(xp);

  /// A day of work is a day he finished a lesson or answered something in it.
  /// Opening the app, leaving it open, or reading a screen never marks a day:
  /// the streak is meant to describe work, not time spent.
  void _markStudied() => studyDays.add(dayKey(now));

  /// Seeds the schedule from the recall check at the end of a lesson: the words
  /// the check actually asked and he got right come back after a day, the ones
  /// he missed come back today, and the words it never asked stay new.
  Future<void> completeLesson(
    Lesson lesson, {
    Iterable<Word> correct = const [],
    Iterable<Word> missed = const [],
  }) async {
    doneLessons.add(lesson.id);
    _award('lesson:${lesson.id}', Xp.lesson);
    _markStudied();
    final current = now;
    final rightKeys = {for (final word in correct) wordKey(word)};
    final missedKeys = {for (final word in missed) wordKey(word)};
    for (final word in lesson.words) {
      final key = wordKey(word);
      final existing = words[key];
      final wasRight = rightKeys.contains(key);
      final missedThisOne = missedKeys.contains(key);
      // Never asked: no card, no credit, still new for the next round.
      if (!wasRight && !missedThisOne) continue;
      if (existing == null) {
        words[key] = WordState(
          stage: missedThisOne ? 0 : 1,
          due: missedThisOne
              ? current
              : current.add(Duration(days: intervals[0])),
          right: missedThisOne ? 0 : 1,
          wrong: missedThisOne ? 1 : 0,
        );
        continue;
      }
      if (missedThisOne) {
        existing.stage = 0;
        existing.due = current;
        existing.wrong += 1;
      } else {
        existing.right += 1;
        if (existing.stage < 1) {
          existing.stage = 1;
          existing.due = current.add(Duration(days: intervals[0]));
        }
      }
    }
    studyDays.add(dayKey(current));
    await save();
    notifyListeners();
  }

  /// One review answer. Right moves the word to the next gap; wrong sends it
  /// back to the start and it returns later the same day.
  Future<void> review(
    Word word, {
    required bool correct,
    String kind = 'recall',
  }) async {
    final key = wordKey(word);
    final state = words[key] ?? WordState(stage: 0, due: now);
    final current = now;
    // The card is worked out from the counts *before* this answer, or a brand
    // new word would look like a card that had already been answered once.
    var card = fsrs.answer(
      state.card ?? migratedCard(state, word),
      Grade.of(correct: correct),
      now: current,
    );
    if (correct) {
      state.right += 1;
      // The stage stays as a plain progress label for the screens that speak in
      // stages; the date comes from FSRS, not from a fixed ladder.
      state.stage = (state.stage + 1).clamp(1, intervals.length);
    } else {
      state.wrong += 1;
      // A wrong answer drops the card two stages, not to the start: one slip
      // should not wipe out months of work.
      state.stage = (state.stage - 2).clamp(0, intervals.length);
    }
    // A wrong answer goes back into a short learning step, so the word comes
    // back in the same sitting rather than tomorrow. FSRS still updates the
    // memory state; only the next date is pulled in.
    if (!correct) {
      card = card.copyWith(due: current.add(relearnGap));
    }
    state.card = card;
    state.due = card.due;
    words[key] = state;
    if (correct) _award('w:${wordKey(word)}#$kind', Xp.answer);
    studyDays.add(dayKey(current));
    if (!correct) logMistake(word, kind: kind);
    await save();
    notifyListeners();
  }

  /// A card saved before FSRS: its stability comes from the interval it was
  /// already on, so its due date and its place in the queue do not move.
  FsrsCard migratedCard(WordState state, Word word) {
    final gap = state.due.difference(now).inDays;
    final scheduled = gap > 0 ? gap : 1;
    final answers = state.right + state.wrong;
    final accuracy = answers == 0 ? 0.9 : state.right / answers;
    final difficulty =
        (Fsrs.minimumDifficulty +
                (1 - accuracy) *
                    (Fsrs.maximumDifficulty - Fsrs.minimumDifficulty))
            .clamp(Fsrs.minimumDifficulty, Fsrs.maximumDifficulty);
    return FsrsCard(
      stability: scheduled.toDouble(),
      difficulty: difficulty.toDouble(),
      due: state.due,
      reviews: answers == 0 ? 0 : answers,
      lapses: state.wrong,
      lastReview: now.subtract(Duration(days: scheduled)),
    );
  }

  /// One line per wrong answer: which word, what was asked, and the pattern it
  /// belongs to. Error-pattern analysis reads this instead of guessing later.
  /// One answer on a grammar item. The rule's card goes through the same FSRS
  /// scheduler the words use, so a rule he keeps missing comes back soon and a
  /// rule he holds stretches out.
  Future<void> answerRule(String rule, {required bool correct}) async {
    final state = grammar.putIfAbsent(rule, () => GrammarState());
    final current = now;
    state.card = fsrs.answer(
      state.card ?? _newRuleCard(correct, current),
      Grade.of(correct: correct),
      now: current,
    );
    if (correct) {
      state.right += 1;
    } else {
      state.wrong += 1;
    }
    state.lastAt = current;
    state.lastCorrect = correct;
    _markStudied();
    await save();
    notifyListeners();
  }

  /// Adds a word he typed in. The same German and Arabic pair is not added
  /// twice, so tapping the button again cannot double his schedule.
  Future<bool> addOwnWord({
    required String de,
    required String ar,
    String? plural,
    String? example,
    String? exampleAr,
    String? wordType,
  }) async {
    final german = de.trim();
    final arabic = ar.trim();
    if (german.isEmpty || arabic.isEmpty) return false;
    final word = Word(
      german,
      arabic,
      plural: (plural ?? '').trim().isEmpty ? null : plural!.trim(),
      example: (example ?? '').trim().isEmpty ? null : example!.trim(),
      exampleAr: (exampleAr ?? '').trim().isEmpty ? null : exampleAr!.trim(),
      wordType: wordType,
    );
    if (ownWords.any((existing) => wordKey(existing) == wordKey(word))) {
      return false;
    }
    ownWords.add(word);
    _markStudied();
    await save();
    notifyListeners();
    return true;
  }

  /// Takes a word of his own back out, and its schedule with it.
  Future<void> removeOwnWord(Word word) async {
    ownWords.removeWhere((existing) => wordKey(existing) == wordKey(word));
    words.remove(wordKey(word));
    await save();
    notifyListeners();
  }

  /// Records how a graded text went. Only the last attempt is kept: the list
  /// shows what he did most recently, not an average of guesses.
  Future<void> recordReading(
    String textId, {
    required int correct,
    required int total,
  }) async {
    reading[textId] = ReadingResult(correct: correct, total: total, at: now);
    if (total > 0 && correct / total >= readingPassMark) {
      _award('text:$textId', Xp.reading);
    }
    _markStudied();
    await save();
    notifyListeners();
  }

  /// The card a rule starts with. FSRS reads [FsrsCard.reviews] to tell a card
  /// that has never been answered, so this one starts empty and the first
  /// answer is what schedules it.
  FsrsCard _newRuleCard(bool correct, DateTime current) => FsrsCard(
    stability: 0,
    difficulty: 0,
    due: current,
  );

  void logMistake(Word word, {required String kind}) {
    mistakes.add(
      Mistake(
        wordKey: wordKey(word),
        german: word.de,
        kind: kind,
        pattern: patternOf(word),
        at: now,
      ),
    );
    while (mistakes.length > 600) {
      mistakes.removeAt(0);
    }
  }

  /// The grammar pattern a word belongs to, from what the content says about
  /// it. Null when the word carries no such fact.
  static String? patternOf(Word word) {
    if ((word.preposition ?? '').isNotEmpty) return 'preposition-case';
    if ((word.plural ?? '').isNotEmpty) return 'plural';
    if (word.verb != null && !word.verb!.isEmpty) return 'verb-forms';
    if ((word.forms ?? '').isNotEmpty) return 'verb-forms';
    if ((word.wordType ?? '') == 'adjective') return 'adjective-ending';
    return null;
  }

  Future<void> setActiveLevel(String code) async {
    if (activeLevel == code || levelByCode(code) == null) return;
    activeLevel = code;
    notifyListeners();
    await save();
  }

  Future<void> setAppearance(String value) async {
    appearance = value;
    notifyListeners();
    await save();
  }

  Future<void> reset() async {
    doneLessons.clear();
    words.clear();
    studyDays.clear();
    await save();
    notifyListeners();
  }

  /// Days in a row he studied, counting back from today (or yesterday if he
  /// has not started today yet).
  int get streak {
    if (studyDays.isEmpty) return 0;
    var day = DateTime(now.year, now.month, now.day);
    if (!studyDays.contains(dayKey(day))) {
      day = day.subtract(const Duration(days: 1));
      if (!studyDays.contains(dayKey(day))) return 0;
    }
    var count = 0;
    while (studyDays.contains(dayKey(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// Words he has got wrong at least once, worst first, with the lesson that
  /// introduced them. The review schedule is the only source, so this page can
  /// never disagree with the review tab.
  List<DueWord> weakWords({int limit = 100}) {
    final found = <DueWord>[];
    final seen = <String>{};
    for (final lesson in reviewLessons) {
      for (final word in lesson.words) {
        final key = wordKey(word);
        if (!seen.add(key)) continue;
        final state = words[key];
        if (state == null || state.wrong == 0) continue;
        found.add(DueWord(lesson, word, state));
      }
    }
    found.sort((a, b) {
      final byWrong = b.state.wrong.compareTo(a.state.wrong);
      return byWrong != 0 ? byWrong : a.state.due.compareTo(b.state.due);
    });
    return found.length > limit ? found.sublist(0, limit) : found;
  }
  /// Starred words, in lesson order, with the schedule state they already have.
  List<DueWord> favouriteWords() {
    final out = <DueWord>[];
    for (final lesson in reviewLessons) {
      for (final word in lesson.words) {
        final key = wordKey(word);
        if (favourites.contains(key)) {
          out.add(DueWord(lesson, word, words[key] ?? WordState()));
        }
      }
    }
    return out;
  }

  bool isFavourite(Word word) => favourites.contains(wordKey(word));

  int get favouriteCount => favourites.length;

  Future<void> toggleFavourite(Word word) async {
    final key = wordKey(word);
    if (!favourites.remove(key)) favourites.add(key);
    await save();
    notifyListeners();
  }


  int get trackedWords => words.length;

  /// How many word cards there are to review: one per word, not one per place
  /// the word appears. The old counter summed every lesson's word list, so the
  /// same word counted two or three times and the total read 2,793 when there
  /// are 2,534 words.
  int get reviewWordCount {
    final seen = <String>{};
    for (final lesson in reviewLessons) {
      for (final word in lesson.words) {
        seen.add(wordKey(word));
      }
    }
    return seen.length;
  }

  int get settledWords => words.values.where((w) => w.stage >= 3).length;

  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// A progress file's shape, read without applying it.
class ProgressPeek {
  const ProgressPeek({
    required this.version,
    required this.words,
    required this.lessons,
  });

  final int version;
  final int words;
  final int lessons;

  static ProgressPeek of(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('مش ملف تقدم');
    }
    final version = decoded['v'];
    if (version is! num || version < 1) {
      throw const FormatException('الملف مش من مسار ألماني');
    }
    if (version > Store.progressVersion) {
      throw const FormatException('الملف من نسخة أحدث من التطبيق');
    }
    return ProgressPeek(
      version: version.toInt(),
      words: (decoded['words'] as Map<String, Object?>? ?? const {}).length,
      lessons: (decoded['done'] as List<Object?>? ?? const []).length,
    );
  }
}
