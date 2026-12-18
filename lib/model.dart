/// The shape of a German lesson: the videos it plays, the grammar notes in
/// Arabic, and the words it asks the learner to keep. Built from the level
/// JSON packs in assets/content, so a new level is a new file, not new code.
class Video {
  const Video(this.id, this.title, this.seconds, {this.primary = false});

  factory Video.fromJson(Map<String, Object?> json) => Video(
    '${json['id']}',
    '${json['title']}',
    (json['seconds'] as num?)?.toInt() ?? 0,
    primary: json['primary'] == true,
  );

  final String id;
  final String title;
  final int seconds;
  final bool primary;

  String get url => 'https://www.youtube.com/watch?v=$id';

  String get length =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}

/// A verb's key forms, when the content pack supplies them.
class WordVerb {
  const WordVerb({
    this.present3,
    this.praeteritum,
    this.perfekt,
    this.auxiliary,
  });

  factory WordVerb.fromJson(Map<String, Object?> json) => WordVerb(
    present3: json['present3'] as String?,
    praeteritum: json['praeteritum'] as String?,
    perfekt: json['perfekt'] as String?,
    auxiliary: json['auxiliary'] as String?,
  );

  final String? present3;
  final String? praeteritum;
  final String? perfekt;
  final String? auxiliary;

  /// "er hilft · half · hat geholfen", skipping any form the pack omits.
  String get summary => [
    present3,
    praeteritum,
    perfekt,
  ].whereType<String>().where((form) => form.isNotEmpty).join(' · ');

  bool get isEmpty => summary.isEmpty;
}

class Word {
  const Word(
    this.de,
    this.ar, {
    this.example,
    this.exampleAr,
    this.wordType,
    this.plural,
    this.verb,
    this.preposition,
    this.caseName,
    this.forms,
    this.redemittel = const [],
    this.ipa,
  });

  factory Word.fromJson(Map<String, Object?> json) {
    final verb = json['verb'];
    return Word(
      '${json['de']}',
      '${json['ar']}',
      example: json['example'] as String?,
      exampleAr: json['exampleAr'] as String?,
      wordType: json['wordType'] as String?,
      plural: json['plural'] as String?,
      verb: verb is Map<String, Object?> ? WordVerb.fromJson(verb) : null,
      preposition: json['preposition'] as String?,
      caseName: json['case'] as String?,
      forms: json['forms'] as String?,
      ipa: (json['ipa'] as String?)?.trim(),
      redemittel: [
        for (final phrase in (json['redemittel'] as List<Object?>? ?? const []))
          if (phrase is String && phrase.isNotEmpty) phrase,
      ],
    );
  }

  /// The German word, with its article when it is a noun.
  final String de;
  final String ar;
  final String? example;
  final String? exampleAr;

  /// Everything below is optional in the content packs: a file without these
  /// fields loads and displays exactly as it did before.
  final String? wordType;
  final String? plural;
  final WordVerb? verb;

  /// The fixed preposition a verb or adjective takes, with the case it governs.
  final String? preposition;
  final String? caseName;

  /// A ready-made verb paradigm string from the extra vocabulary packs.
  final String? forms;

  /// Up to two ready-made phrases that use the word.
  final List<String> redemittel;

  /// The pronunciation in IPA, taken from a German pronunciation dictionary.
  /// Null when the dictionary has nothing for this word: nothing is invented
  /// and no empty line is drawn.
  final String? ipa;

  /// The grammar facts worth showing under the word, already labelled.
  List<String> get details => [
    if (plural != null && plural!.isNotEmpty) 'الجمع: $plural',
    if (verb != null && !verb!.isEmpty) 'التصريف: ${verb!.summary}',
    if ((verb == null || verb!.isEmpty) && forms != null && forms!.isNotEmpty)
      'التصريف: $forms',
    if (preposition != null && preposition!.isNotEmpty)
      caseName == null || caseName!.isEmpty
          ? 'بييجي مع: $preposition'
          : 'بييجي مع: $preposition + $caseName',
  ];

  /// The German phrase to speak for this word: its example when it has one.
  String get speakable =>
      example != null && example!.isNotEmpty ? example! : de;
}

class Note {
  const Note(this.title, this.lines);

  factory Note.fromJson(Map<String, Object?> json) => Note(
    '${json['title']}',
    [for (final line in (json['lines'] as List<Object?>? ?? const [])) '$line'],
  );

  final String title;
  final List<String> lines;
}

/// One sitting of a long lesson. A lesson whose video, notes and words run
/// past about 25 minutes is cut into sessions in the order the page shows
/// them, so he can stop after a sitting and pick up where he left off. Ids
/// never change: a session is a view over the lesson, not a new lesson.
class LessonSession {
  const LessonSession({
    required this.index,
    required this.videos,
    required this.notes,
    required this.words,
  });

  final int index;
  final List<Video> videos;
  final List<Note> notes;
  final List<Word> words;

  bool get isEmpty => videos.isEmpty && notes.isEmpty && words.isEmpty;
}

/// Where a lesson sits in the printed book of its level.
///
/// Both numbers are page numbers as the book counts them, read from the
/// delivered PDF itself. A content file without them is a lesson the app has no
/// book pages for, and the lesson page then shows no book control at all.
class BookRange {
  const BookRange({required this.start, required this.end});

  final int start;
  final int end;

  /// «صفحة 12» for one page, «صفحة 12–14» for a spread.
  String get label => start == end ? 'صفحة $start' : 'صفحة $start–$end';
}

class Lesson {
  const Lesson({
    required this.id,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.goal,
    required this.videos,
    required this.notes,
    required this.words,
    this.book,
  });

  factory Lesson.fromJson(Map<String, Object?> json) => Lesson(
    book: switch (json['book']) {
      final Map<Object?, Object?> book =>
        (book['start'] as num?) != null && (book['end'] as num?) != null
            ? BookRange(
                start: (book['start'] as num).toInt(),
                end: (book['end'] as num).toInt(),
              )
            : null,
      _ => null,
    },
    id: '${json['id']}',
    number: (json['number'] as num?)?.toInt() ?? 0,
    title: '${json['title']}',
    subtitle: '${json['subtitle']}',
    goal: '${json['goal']}',
    videos: [
      for (final video in (json['videos'] as List<Object?>? ?? const []))
        Video.fromJson(video as Map<String, Object?>),
    ],
    notes: [
      for (final note in (json['notes'] as List<Object?>? ?? const []))
        Note.fromJson(note as Map<String, Object?>),
    ],
    words: [
      for (final word in (json['words'] as List<Object?>? ?? const []))
        Word.fromJson(word as Map<String, Object?>),
    ],
  );

  final String id;
  final int number;
  final String title;
  final String subtitle;
  final String goal;
  final List<Video> videos;
  final List<Note> notes;
  final List<Word> words;

  /// This lesson's pages in the level's printed book, when the content has them.
  final BookRange? book;

  Video get mainVideo => videos.first;

  int get seconds => videos.fold(0, (sum, v) => sum + v.seconds);

  String get length => '${(seconds / 60).round()} دقيقة';

  /// How long the lesson really takes: the video, plus a minute for each note
  /// and a third of a minute for each word.
  int get studyMinutes =>
      (seconds / 60).round() + notes.length + (words.length / 3).round();

  /// The length of one sitting the split aims for.
  static const sessionTarget = 25;

  /// The lesson cut into ~25-minute sittings. A lesson that fits in one
  /// sitting is one session, which is exactly what it was before the split.
  List<LessonSession> get sessions {
    if (studyMinutes <= sessionTarget) {
      return [
        LessonSession(index: 0, videos: videos, notes: notes, words: words),
      ];
    }
    final parts = <List<Object>>[];
    var current = <Object>[];
    var used = 0.0;
    void add(Object item, double cost) {
      if (current.isNotEmpty && used + cost > sessionTarget) {
        parts.add(current);
        current = <Object>[];
        used = 0;
      }
      current.add(item);
      used += cost;
    }

    for (final video in videos) {
      add(video, video.seconds / 60);
    }
    for (final note in notes) {
      add(note, 1);
    }
    for (final word in words) {
      add(word, 1 / 3);
    }
    if (current.isNotEmpty) parts.add(current);
    return [
      for (var i = 0; i < parts.length; i++)
        LessonSession(
          index: i,
          videos: [for (final v in parts[i]) if (v is Video) v],
          notes: [for (final n in parts[i]) if (n is Note) n],
          words: [for (final w in parts[i]) if (w is Word) w],
        ),
    ];
  }

  /// The sitting he should open: the first one he has not finished.
  int firstOpenSession(Set<String> doneSessions) {
    final all = sessions;
    for (final session in all) {
      if (!doneSessions.contains('$id|${session.index}')) return session.index;
    }
    return all.last.index;
  }
}

/// A run of lessons with one can-do goal, ending in a checkpoint. Units are an
/// overlay on lesson numbers: ids and progress never move when a boundary does.
class Unit {
  const Unit({
    required this.title,
    required this.canDo,
    required this.from,
    required this.to,
  });

  factory Unit.fromJson(Map<String, Object?> json) => Unit(
    title: '${json['title']}',
    canDo: '${json['canDo']}',
    from: (json['from'] as num?)?.toInt() ?? 1,
    to: (json['to'] as num?)?.toInt() ?? 1,
  );

  final String title;
  final String canDo;
  final int from;
  final int to;

  bool holds(Lesson lesson) => lesson.number >= from && lesson.number <= to;
}

class Level {
  Level({
    required this.code,
    required this.title,
    required this.line,
    required this.lessons,
    this.orderVersion = 1,
    this.units = const [],
  });

  factory Level.fromJson(Map<String, Object?> json) {
    final lessons = [
      for (final lesson in (json['lessons'] as List<Object?>? ?? const []))
        Lesson.fromJson(lesson as Map<String, Object?>),
    ];
    final units = [
      for (final unit in (json['units'] as List<Object?>? ?? const []))
        Unit.fromJson(unit as Map<String, Object?>),
    ];
    return Level(
      code: '${json['code']}',
      title: '${json['title']}',
      line: '${json['line']}',
      orderVersion: (json['orderVersion'] as num?)?.toInt() ?? 1,
      lessons: lessons,
      // A file without units still works: it is one unit covering the level.
      units: units.isEmpty
          ? [
              Unit(
                title: '${json['title']}',
                canDo: '${json['line']}',
                from: lessons.isEmpty ? 1 : lessons.first.number,
                to: lessons.isEmpty ? 1 : lessons.last.number,
              ),
            ]
          : units,
    );
  }

  final String code;
  final String title;
  final String line;
  final List<Lesson> lessons;

  /// 2 means the A2/B1 path was reordered; it guards against applying it twice.
  final int orderVersion;

  /// The level split into units with a can-do goal each.
  final List<Unit> units;

  Unit? unitOf(Lesson lesson) {
    for (final unit in units) {
      if (unit.holds(lesson)) return unit;
    }
    return null;
  }

  List<Lesson> lessonsOf(Unit unit) =>
      [for (final lesson in lessons) if (unit.holds(lesson)) lesson];

  /// Themed vocabulary packs: words that are not tied to one lesson. They count
  /// for review and practice, never for lesson progress.
  final List<Lesson> packs = <Lesson>[];

  List<Word> get allWords => [for (final l in lessons) ...l.words];

  int get videoCount => lessons.fold(0, (sum, l) => sum + l.videos.length);

  int get wordCount => allWords.length;

  Lesson? byId(String id) {
    for (final l in lessons) {
      if (l.id == id) return l;
    }
    return null;
  }
}
