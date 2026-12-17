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

class Word {
  const Word(this.de, this.ar, {this.example, this.exampleAr});

  factory Word.fromJson(Map<String, Object?> json) => Word(
    '${json['de']}',
    '${json['ar']}',
    example: json['example'] as String?,
    exampleAr: json['exampleAr'] as String?,
  );

  /// The German word, with its article when it is a noun.
  final String de;
  final String ar;
  final String? example;
  final String? exampleAr;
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
  });

  factory Lesson.fromJson(Map<String, Object?> json) => Lesson(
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

  Video get mainVideo => videos.first;

  int get seconds => videos.fold(0, (sum, v) => sum + v.seconds);

  String get length => '${(seconds / 60).round()} دقيقة';
}

class Level {
  const Level({
    required this.code,
    required this.title,
    required this.line,
    required this.lessons,
  });

  factory Level.fromJson(Map<String, Object?> json) => Level(
    code: '${json['code']}',
    title: '${json['title']}',
    line: '${json['line']}',
    lessons: [
      for (final lesson in (json['lessons'] as List<Object?>? ?? const []))
        Lesson.fromJson(lesson as Map<String, Object?>),
    ],
  );

  final String code;
  final String title;
  final String line;
  final List<Lesson> lessons;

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
