<div align="center">
  <img src="docs/banner.png" alt="Masar German, مسار ألماني" width="100%">

  <h3>مسار ألماني · Masar German</h3>

  <p><em>A German course for Arabic speakers, from the alphabet to a B1 mock exam, as an Android app.</em></p>

  <p>
    <img src="https://img.shields.io/badge/version-1.24.0-127A5B" alt="version 1.24.0">
    <img src="https://img.shields.io/badge/Flutter-3.50.3-02569B?logo=flutter" alt="Flutter 3.50.3">
    <img src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android" alt="Android">
    <img src="https://img.shields.io/badge/tests-223%20passing-127A5B" alt="223 tests passing">
    <img src="https://img.shields.io/github/last-commit/YoussifMedhate/masar-german" alt="last commit">
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-127A5B" alt="MIT license"></a>
  </p>
</div>

## Contents

| Start here | The build | The detail |
| --- | --- | --- |
| [What this is](#what-this-is) | [Tech stack and architecture](#tech-stack-and-architecture) | [Content format](#content-format) |
| [Who it is for](#who-it-is-for) | [Build and run](#build-and-run) | [Testing](#testing) |
| [Features](#features) | [Project structure](#project-structure) | [Version and changelog](#version-and-changelog) |
| [Screenshots](#screenshots) | [Troubleshooting](#troubleshooting) | [Author](#author) |

---

## What this is

Masar German is an offline-first Android app that teaches German from zero to
B1 to someone who reads Arabic. Each level ships as one JSON file of lessons: a
lesson shows the matching pages of your printed book once you point the app at
that PDF, plays the lesson's videos on YouTube, explains the grammar in Egyptian
Arabic, and ends with a recall check. Words you answer correctly enter a
spaced-repetition schedule (FSRS-5) that decides when each one comes back.
Around that spine sit graded reading and listening texts, grammar practice, a
CEFR progress passport, and a backup screen that keeps your progress in one
file.

## Who it is for

You are starting German from nothing and reading Arabic, working through
A1 → B1 on an Android phone, often without a reliable connection. The interface
is Arabic and right-to-left; German always appears in its own left-to-right run
so mixed lines stay readable. Nothing in the app needs an account, and nothing
leaves your phone unless you send it out yourself.

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Features

### Lessons and levels

- Three levels, each loaded from its own file: **A1** 42 lessons / 102 videos /
  509 words, **A2** 43 / 60 / 515, **B1** 52 / 78 / 520.
- A lesson shows the page range of your printed book for that lesson, the
  lesson's videos with their real titles and durations, Arabic grammar notes,
  and a private notes box.
- A recall check of up to 8 questions closes the lesson. Only the words it asked
  and you answered correctly enter the review schedule; the rest stay new, and
  the lesson offers another round for them.
- Long lessons are split into sittings against a daily session cap.
- A daily plan puts the next lesson and the due reviews in one place.

### Word review

- FSRS-5 scheduling with the published default weights (ts-fsrs 4.7.0). A card
  is one headword plus one meaning, so a word repeated across lessons is a
  single card, while a homograph stays two.
- The review tab lists what is due, runs a session, and explains the schedule
  rather than hiding it.
- New cards per day (default 15) and a session cap (default 60) are both
  adjustable and persist.
- Weak words, ranked by the mistakes you actually made, and favourites.

### Grammar practice

- One card per rule, scheduled from your answers on that rule's 10 exercises.
- The card says why it is due: when you last answered it, how it went, and when
  it is next due. A rule you have never practised reads «لسه ما اتقاسش» instead of
  showing an invented date.

### CEFR progress passport

- 19 units across the three levels, each with its can-do statements.
- Every figure on the page comes from a measurement the app took: a saved unit
  checkpoint, your review accuracy, or a mock exam. A can-do with no evidence
  prints «لسه ما اتقاسش» rather than a zero.

### Reading and listening

- Nine graded texts, three per level, each with comprehension questions and a
  60% pass mark.
- Listening texts are read aloud with the phone's own German text-to-speech.

### Your own words, search and export

- Add a word from outside the lessons; it is scheduled like any other word.
- Search by Arabic meaning or by German, with the normalisation a learner
  actually types: with or without diacritics, أ/إ/آ for ا, ى for ي, ة for ه, and
  German ä/ö/ü/ß typed as ae/oe/ue/ss.
- Export every word as a tab-separated file Anki imports, and the whole progress
  as JSON.

### Practice extras

- A shadowing list of sentences with their Arabic next to them, read aloud for
  repetition.
- Minimal-pair ear training: eight word pairs that differ by one sound, each
  with the difference explained in Arabic.

### Progress, XP and stats

- XP comes only from work: 2 per correct answer, 10 for finishing a lesson, 10
  for passing a graded text, 25 for saving a checkpoint or a mock exam. Opening
  the app pays nothing, a wrong answer never takes XP away, and each level costs
  more than the one before.
- A day counts toward the streak only when a lesson was finished or a question
  answered, not when the app was opened.
- The stats page prints what was measured and nothing else.

### Reminders

- A daily reminder as a real system notification, with the phone's actual
  permission state on screen and a route into the system settings when the phone
  blocks it.

### Printed books inside the app

- Point the app at one PDF per level (the delivered lesson books) and the lesson
  page renders that lesson's pages from the file.

### Backup

- One backup file holds your progress plus the date, the app version, the counts
  and a checksum, and goes out through the phone's share sheet to Drive, Files,
  or a chat to himself.
- The app also keeps the last five copies on the phone. Every restore writes a
  copy of the current state first, so a wrong pick is undoable.
- A file that was edited or cut short is refused instead of half-applied, and
  plain progress files from the older export button still restore.

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Screenshots

Real screens, rendered by the app's own golden tests (`test/screens_test.dart`),
not mockups.

| Home | Levels |
| :---: | :---: |
| <img src="docs/screenshots/home.png" width="260" alt="Home screen"> | <img src="docs/screenshots/levels.png" width="260" alt="Levels screen"> |
| **Lesson** | **Recall check** |
| <img src="docs/screenshots/lesson.png" width="260" alt="Lesson screen"> | <img src="docs/screenshots/recall.png" width="260" alt="Recall check screen"> |
| **Review** | **Grammar review** |
| <img src="docs/screenshots/review.png" width="260" alt="Review screen"> | <img src="docs/screenshots/grammar.png" width="260" alt="Grammar review screen"> |
| **CEFR passport** | **Reading and listening** |
| <img src="docs/screenshots/passport.png" width="260" alt="Passport screen"> | <img src="docs/screenshots/reading.png" width="260" alt="Reading list screen"> |
| **Backup** | **Stats** |
| <img src="docs/screenshots/backup.png" width="260" alt="Backup screen"> | <img src="docs/screenshots/stats.png" width="260" alt="Stats screen"> |

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Tech stack and architecture

**Stack.** Flutter 3.50.3 (stable) on Dart SDK `^3.14.0`, Material widgets through
the `material_ui` design package, the Cairo typeface for Arabic, `flutter_tts`
for offline German speech, `path_provider` for the progress file, `record` for
voice recording in speaking practice, and `url_launcher` for the YouTube videos.
A small Kotlin layer covers what a plugin would be too heavy for: notifications
and exact alarms, PDF page rendering, saving and picking files, the share sheet,
and reading the phone's backup switch. There is no backend and no account: the
only network call in the app is opening a video.

**How it fits together.**

| Layer | Files | What it owns |
| --- | --- | --- |
| Content | `content_loader.dart` | Parses the level JSON off the UI isolate. |
| State | `store.dart` | All progress in one `ChangeNotifier`, serialised to one JSON document behind a `Storage` interface (`FileStorage` on the phone, `MemoryStorage` in tests). |
| Scheduling | `fsrs.dart`, `grammar.dart` | FSRS-5 for words, per-rule cards for grammar. |
| Evidence | `passport.dart`, `reading.dart`, `exam.dart`, `quiz.dart` | What was measured, and the questions that measure it. |
| Output | `export.dart`, `backup.dart` | Anki export, search normalisation, backup file and local copies. |
| Look | `design.dart` | Design tokens and the shared widgets every screen uses. |
| Screens | `pages/` (31 files) | One file per screen, from the home shell to the backup page. |

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Build and run

<details>
<summary><b>Requirements, commands and what to expect</b></summary>

**Requirements**

- Flutter 3.50.3 stable (or a nearby stable release) with Dart 3.14 or newer.
- Android SDK with the platform Flutter expects; an arm64 device or emulator.
- No NDK and no API keys: the app talks to nothing.

**Get the code, run the tests, then build the APK**

```bash
git clone https://github.com/YoussifMedhate/masar-german.git
cd masar-german
flutter pub get
flutter test                                                  # 223 tests
flutter build apk --release --target-platform android-arm64    # ~10.9 MB
```

The APK lands at `build/app/outputs/flutter-apk/app-release.apk`. Install it with
`adb install -r` on a device, or copy it across and open it.

**Running it in a debug build**

```bash
flutter run
```

</details>

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Project structure

```
assets/
  content/
    a1.json, a2.json, b1.json   one file per level: lessons, videos, words, units
    extra_words.json            1,249 themed words that join the review schedule
    reading.json                three graded texts per level
  fonts/                        Cairo (Arabic + Latin) and the IPA subset
android/                        Kotlin: notifications, PDF pages, files, share
docs/
  content-schema.json           the frozen shape the content files are written to
  banner.png, screenshots/      the images used in this README
lib/
  main.dart                     app shell, theme, navigation
  content_loader.dart           level files → models, off the UI isolate
  store.dart                    progress, persistence, import/export
  fsrs.dart                     FSRS-5 scheduler for words
  grammar.dart                  per-rule grammar cards
  passport.dart                 CEFR evidence, unit by unit
  reading.dart, exam.dart       graded texts and mock exams
  quiz.dart, exercises.dart     question building and practice items
  backup.dart                   backup file, checksum, local copies
  export.dart                   Anki export and search normalisation
  pairs.dart, speech.dart       minimal pairs, German text-to-speech
  xp.dart, notifications.dart   XP rules, the daily reminder
  design.dart                   design tokens and shared widgets
  pages/                        one file per screen
test/                           31 files, 223 tests, golden screenshots
tool/                           generators for the printed lesson books
```

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Content format

<details>
<summary><b>How a level file is shaped</b></summary>

Every level is one JSON file under `assets/content/`, and the shape is fixed by
[`docs/content-schema.json`](docs/content-schema.json). The short version:

```jsonc
{
  "schemaVersion": 1,
  "level": {
    "code": "A1",
    "title": "A1 — البداية",
    "line": "من أول حرف لحد امتحان A1 كامل.",
    "lessons": [
      {
        "id": "a1-l10",
        "number": 10,
        "title": "…",
        "subtitle": "…",
        "goal": "…",
        "videos": [{ "id": "…", "title": "…", "seconds": 471, "primary": true }],
        "notes": ["…"],
        "words": [
          {
            "de": "die Straße",   // required
            "ar": "الشارع",         // required
            "example": "…",         // required
            "exampleAr": "…",       // required
            "plural": "…",          // optional
            "wordType": "noun",     // optional
            "redemittel": "…",      // optional
            "ipa": "…"              // optional
          }
        ],
        "book": { "start": 5, "end": 8 }
      }
    ],
    "units": [ "…" ]
  }
}
```

Rules that matter: `de`, `ar`, `example` and `exampleAr` are required on every
word; optional fields are omitted rather than guessed, and a file without them
loads exactly as before. `reading.json` holds three texts per level with their
questions, and `extra_words.json` holds the themed word sets.

</details>

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Testing

223 tests in 31 files. Most of them are behavioural: they drive a real `Store`
through lessons, reviews, imports and restores and assert what the learner would
see. Screen tests render the actual screens at phone size and compare them with
the golden images in `test/goldens/`, the same images this README uses.

```bash
flutter test                        # the whole suite
flutter test test/backup_test.dart  # one file
flutter test --update-goldens       # re-render the golden images after a UI change
```

The goldens are rendered with the bundled Cairo font, so they are stable across
machines. When one fails after an intentional change, re-render it and look at
the image before committing it.

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Version and changelog

<details>
<summary><b>Current version and how it got here</b></summary>

Current: **1.24.0+40** (`versionName 1.24.0`, `versionCode 40`), declared in
`pubspec.yaml` and shown in the app's settings screen.

| Version | What landed |
| --- | --- |
| 1.24.0 | Cloud backup: one backup file through the share sheet, five rolling copies on the phone, and a restore that keeps the previous state. |
| 1.23.x | Shadowing, minimal pairs, Anki export and Arabic-meaning search; a pairs layout pass; and tests that pin all eight pair meanings exactly and assert the meaning as it renders, after a small screenshot made an already-correct word look misspelled. |
| 1.22.x | XP and levels paid only for work; one source for the review word count. |
| 1.21.0 | Your own words: added by hand and scheduled like lesson words. |
| 1.20.x | Graded Lesen/Hoeren texts with comprehension questions, a day of work that counts only for real work, and the reading text layout. |
| 1.19.x | The printed book inside the lesson page, with the file's name on one line. |
| 1.18.0 | Counted Arabic nouns across the app. |
| 1.17.0 | Passport unit page: every lesson goal with its measured state. |
| 1.16.0 | Speaking as practice with no score, and the review session cap. |
| 1.15.0 | Import progress from a file through the phone's own picker, with the file's contents shown first. |
| 1.14.0 | Favourites, the stats page, and a two-stage drop for a wrong answer. |
| 1.13.0 | Timed mock exam per level, and error diagnosis from the mistake log. |
| 1.12.0 | A daily new-card cap, adjustable, with new cards offered inside the review session. |
| 1.11.0 | FSRS-5 for every card, with migration from the old ladder and a mistake log. |
| 1.10.0 | The real daily reminder: alarms, a receiver, boot rescheduling and notification permissions. |
| 1.9.0 | IPA pronunciation on every word, with a bundled 28 KB font subset. |
| 1.8.0 | Unit checkpoints (listening, reading, writing, speaking) with a saved score per unit. |
| 1.7.x | Long lessons split into sittings, a watched mark per video, and bidi isolation for Latin runs. |
| 1.6.0 | Placement test, per-skill progress, lesson notes, progress export, in-app reminder, search and the daily plan. |
| 1.5.x | Production exercises, German text-to-speech, a speaking task, a writing task and voice recording. |

</details>

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Troubleshooting

<details>
<summary><b>Build problems and how to clear them</b></summary>

**Gradle fails with an out-of-memory error on a small machine.** Stop the
daemons and build again:

```bash
pkill -f GradleDaemon && flutter build apk --release --target-platform android-arm64
```

**A golden test fails after a UI change you meant to make.** Re-render the
images, then look at them before committing:

```bash
flutter test --update-goldens
```

**The app shows no German voice.** Text-to-speech uses the phone's engine; if it
has no German voice installed, the speaking buttons say so instead of failing
silently. Install a German voice in the phone's language settings.

**The reminder does not fire.** Android blocks exact alarms and battery-heavy
apps by default on many phones. The reminder section reports the phone's real
state and links straight to the system settings that fix it.

</details>

<p align="right"><a href="#contents">↑ back to contents</a></p>

## Author

Built by **Youssif Medhate** ([@YoussifMedhate](https://github.com/YoussifMedhate)).

Repository: [YoussifMedhate/masar-german](https://github.com/YoussifMedhate/masar-german)

Released under the MIT license. See [LICENSE](LICENSE).
