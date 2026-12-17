# مسار ألماني — Masar German (Flutter Android)

A German-learning app for a complete beginner, built on the look and language of
Masar (same design tokens, Cairo typeface, RTL Arabic, dark and light). The spine
is language learning, not project tracking: ordered lessons, each with an
Arabic-explained video, short grammar notes in Arabic, the lesson's words, a
recall check at the end, and a spaced review schedule that brings the words back.

## What is in the app

- **Three levels, each loaded from its own JSON file**: A1 42 lessons / 102 videos /
  509 words, A2 43 / 60 / 515, B1 52 / 78 / 520. A1 covers every available video in
  its playlist (102 of 109; 7 entries are private or deleted); B1's last lesson is the
  level review, which counts as a lesson in progress and is exempt from the duplicate
  import rules.
- **Every video is a real Shehata Deutsch video** from the matching playlist, with the
  video's own title and duration.
- **Lesson flow**: watch (opens YouTube) → read the grammar notes → mark done →
  a 5-question recall check built from that lesson's words → the words enter the
  review schedule.
- **Spaced review**: right answers move a word to 1 day, 3 days, 7 days, 16 days,
  35 days. A wrong answer sends it back to the start and it returns after 6 hours.
- **Progress**: per lesson, per level, words tracked, streak in days.
- **Offline**: everything but the videos works with no network. Progress is one
  JSON file in the app's support directory.

## Layout

```
assets/content/       a1.json, a2.json, b1.json — one file per level
docs/                 content-schema.json (the frozen shape the packs are written to)
tool/export_a1.dart   writes assets/content/a1.json from lib/content.dart
lib/
  main.dart            app shell: startup, theme, bottom navigation
  content_loader.dart  reads the level files, parses off the UI isolate
  design.dart         design tokens and shared widgets lifted from Masar
  model.dart          Video, Word, Note, Lesson, Level (+ fromJson)
  content.dart        the A1 path in Dart; the source of a1.json
  store.dart          progress, spaced schedule, persistence, active level
  quiz.dart           question building and the quiz runner
  pages/
    home_page.dart    dashboard: active level progress, review due, stats
    levels_page.dart  the A1 / A2 / B1 picker
    level_page.dart   one level's lesson list, lazily built
    lesson_page.dart  video, notes, words, finish button
    recall_page.dart  the end-of-lesson check
    review_page.dart  the spaced review queue and session
    level_check_page.dart  the 12-question level check
    settings_page.dart appearance, progress, sources, reset
test/
  store_test.dart     scheduling, streak, persistence
  screens_test.dart   golden screenshots of the real screens
```

## Build

```bash
flutter pub get
flutter test                      # unit + golden screens
flutter build apk --release --target-platform android-arm64   # 19.5 MB arm64 APK
```

The release build turns off R8 shrinking (`isMinifyEnabled = false`) and the
release lint pass because the build box has about 2 GB of RAM. The Dart side is still
AOT compiled and tree shaken.

## Adding a level

Drop the level file at `assets/content/<code>.json`, add the path to `levelAssets`
in `lib/content_loader.dart` and to the assets list in `pubspec.yaml`. Nothing else
is level-specific: the picker, progress, the review queue and the level check all
read the file.

## Content rules

- Egyptian Arabic for every explanation, German terms kept in German.
- Notes are short and say the thing that actually trips a beginner up
  (`w` is ڤ, `z` is تس, the verb sits second, age uses `sein` not `haben`).
- Word rows show the German with its article (`der Bruder`, not `Bruder`).
- Sources are credited in Settings, with a button to the playlist.

## Decisions taken in this version (all easy to change)

1. **Standalone app** named «مسار ألماني», not a track inside Masar.
2. **Videos open in the YouTube app** rather than an embedded player. Nothing to
   break offline, and your watch history and subtitles work as usual.
3. **A1 is 42 lessons, the whole playlist.** A2 and B1 are loaded from their own files,
   so the picker shows all three with real counts.
4. **Words are seeded from the recall check**: right answers come back after a
   day, missed ones come back the same day.
5. **The first review is the recall check itself**, so a lesson always ends with
   one, and the review tab only holds what is genuinely due.
