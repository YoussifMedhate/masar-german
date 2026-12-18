import 'dart:io';

import 'package:flutter/services.dart';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'helpers.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/main.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/pages/level_page.dart';
import 'package:masar_german/backup.dart';
import 'package:masar_german/pages/backup_page.dart';
import 'package:masar_german/pages/book_pages_page.dart';
import 'package:masar_german/pages/grammar_page.dart';
import 'package:masar_german/pages/level_check_page.dart';
import 'package:masar_german/pages/daily_plan_page.dart';
import 'package:masar_german/content_loader.dart';
import 'package:masar_german/exam.dart';
import 'package:masar_german/grammar.dart';
import 'package:masar_german/pages/checkpoint_page.dart';
import 'package:masar_german/pages/diagnosis_page.dart';
import 'package:masar_german/pages/mock_exam_page.dart';
import 'package:masar_german/pages/my_words_page.dart';
import 'package:masar_german/pages/lesson_page.dart';
import 'package:masar_german/pages/levels_page.dart';
import 'package:masar_german/pages/pairs_page.dart';
import 'package:masar_german/pages/passport_page.dart';
import 'package:masar_german/pages/settings_page.dart';
import 'package:masar_german/pages/shadow_page.dart';
import 'package:masar_german/pages/practice_page.dart';
import 'package:masar_german/pages/reading_page.dart';
import 'package:masar_german/pages/reading_text_page.dart';
import 'package:masar_german/reading.dart';
import 'package:masar_german/pages/recall_page.dart';
import 'package:masar_german/pages/rule_practice_page.dart';
import 'package:masar_german/pages/stats_page.dart';
import 'package:masar_german/pages/tasks_page.dart';
import 'package:masar_german/pages/review_page.dart';
import 'package:masar_german/store.dart';
import 'package:material_ui/material_ui.dart';

Future<void> loadFonts() async {
  final loader = FontLoader('Cairo');
  for (final name in [
    'Cairo-Regular.ttf',
    'Cairo-Bold.ttf',
  ]) {
    final bytes = await File('assets/fonts/$name').readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();

  // The IPA line uses its own subset font, so the screenshots need it too.
  final ipaLoader = FontLoader('IpaSans');
  ipaLoader.addFont(
    Future.value(
      ByteData.view(
        (await File('assets/fonts/IpaSans.ttf').readAsBytes()).buffer,
      ),
    ),
  );
  await ipaLoader.load();

  // Material icons are not in the test bundle; without this every icon in a
  // screenshot comes out as an empty square.
  final root = Platform.environment['FLUTTER_ROOT'] ??
      '${Platform.environment['HOME'] ?? ''}/flutter';
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final iconLoader = FontLoader('MaterialIcons');
    final bytes = await icons.readAsBytes();
    iconLoader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await iconLoader.load();
  }
}

Widget app(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: masarTheme(Brightness.light),
      darkTheme: masarTheme(Brightness.dark),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    );

/// A1 only, so the tests do not depend on the A2 and B1 asset files.
Future<Store> seeded() async {
  final store = Store(
    MemoryStorage(),
    clock: () => DateTime(2026, 12, 17, 20),
    levels: [levelA1],
  );
  await store.load();
  await store.completeLesson(levelA1.lessons[0], correct: levelA1.lessons[0].words);
  final missed = levelA1.lessons[1].words
      .where((word) => word.de == 'bitte' || word.de == 'nein')
      .toList();
  await store.completeLesson(levelA1.lessons[1], missed: missed);
  return store;
}

void main() {
  setUpAll(loadFonts);

  Future<void> start(
    WidgetTester tester,
    Widget child, {
    Brightness? dark,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(child, brightness: dark ?? Brightness.light));
    await tester.pumpAndSettle();
  }

  Future<void> shoot(WidgetTester tester, String name) async {
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  Finder navItem(String label) => find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  );

  // Mixed text carries bidi isolates, so exact text matching misses it, and
  // the same words appear on the home page, so scope to the page in question.
  Finder mixed(String value, {Type? inside}) {
    final finder = find.byWidgetPredicate(
      (widget) => widget is MixedText && widget.value == value,
    );
    return inside == null
        ? finder
        : find.descendant(of: find.byType(inside), matching: finder);
  }

  testWidgets('home light', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await shoot(tester, '01_home_light');
  });

  testWidgets('home dark', (tester) async {
    await start(tester, HomeShell(await seeded()), dark: Brightness.dark);
    await shoot(tester, '02_home_dark');
  });

  testWidgets('sample answers in the speaking and writing tasks', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final lesson = levelA1.lessons.firstWhere(
      (l) => l.words.where((w) => (w.example ?? '').isNotEmpty).length >= 3,
    );
    await start(tester, LessonTasksPage(lesson, store: store));
    await shoot(tester, '25_tasks_before_model');
    await tester.tap(find.text('شوف إجابة نموذجية').first);
    await tester.pumpAndSettle();
    await shoot(tester, '26_tasks_speak_model');
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شوف إجابة نموذجية').first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await shoot(tester, '27_tasks_writing_model');
  });

  testWidgets('mock exam in progress', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.startExam(ExamPlan.forLevel('A1'));
    await start(tester, MockExamPage(store, levelA1));
    await shoot(tester, '33_exam_progress');
  });

  testWidgets('mock exam result', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.saveExam(
      ExamAttempt(
        levelCode: 'A1',
        sectionIndex: 4,
        sectionStartedAt: DateTime(2026, 12, 17, 20),
        scores: {
          'lesen': [13, 15],
          'schreiben': [9, 12],
          'hoeren': [11, 12],
          'sprechen': [7, 9],
        },
      ),
    );
    await start(tester, MockExamPage(store, levelA1));
    await shoot(tester, '34_exam_result');
  });

  testWidgets('exam speaking section is practice, not a score', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.saveExam(
      ExamAttempt(
        levelCode: 'A1',
        sectionIndex: 3,
        sectionStartedAt: DateTime(2026, 12, 17, 20),
        scores: {
          'lesen': [13, 15],
          'schreiben': [9, 12],
          'hoeren': [11, 12],
        },
      ),
    );
    await start(tester, MockExamPage(store, levelA1));
    await shoot(tester, '38_exam_speaking');
  });

  testWidgets('error diagnosis', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final first = levelA1.lessons[0];
    final second = levelA1.lessons[1];
    for (var i = 0; i < 3; i++) {
      await store.review(first.words[i % first.words.length], correct: false);
    }
    await store.review(second.words.first, correct: false);
    await start(tester, DiagnosisPage(store));
    await shoot(tester, '35_diagnosis');
  });

  testWidgets('the reminder time is his to change', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('masar/notifications'), (
          call,
        ) async {
          if (call.method == 'status') {
            return <String, Object?>{
              'enabled': true,
              'mode': 'exact',
              'hour': 7,
              'minute': 30,
              'permission': true,
              'exact': true,
              'battery': true,
              'sdk': 33,
            };
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('masar/notifications'),
            null,
          ),
    );
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, HomeShell(store));
    await tester.tap(navItem('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -160));
    await tester.pumpAndSettle();
    await shoot(tester, '31_reminder_time');
    await tester.tap(find.text('تذكير يومي الساعة 07:30'));
    await tester.pumpAndSettle();
    await shoot(tester, '32_reminder_picker');
  });

  testWidgets('settings reminder card with a real phone state', (tester) async {
    // The test harness has no Android bridge, so the notification channel is
    // answered here with the state a phone reports when notifications are
    // allowed and exact alarms are refused.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('masar/notifications'), (
          call,
        ) async {
          if (call.method != 'status') return null;
          return <String, Object?>{
            'enabled': true,
            'mode': 'inexact',
            'hour': 20,
            'minute': 0,
            'permission': true,
            'exact': false,
            'battery': false,
            'sdk': 33,
          };
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('masar/notifications'),
            null,
          ),
    );
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, HomeShell(store));
    await tester.tap(navItem('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -160));
    await tester.pumpAndSettle();
    await shoot(tester, '30_reminder_card');
  });

  testWidgets('settings counts the real number of words', (tester) async {
    final levels = [levelA1, loadLevel('a2'), loadLevel('b1')];
    final raw = File('assets/content/extra_words.json').readAsStringSync();
    for (final level in levels) {
      level.packs.addAll(buildPacks(level.code, raw));
    }
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: levels,
    );
    await store.load();
    await start(tester, HomeShell(store));
    await tester.tap(navItem('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await shoot(tester, '28_settings_words');
  });

  testWidgets('unit checkpoint', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(
      tester,
      CheckpointPage(store, levelA1, levelA1.units.first, random: Random(7)),
    );
    await shoot(tester, '23_checkpoint_listen');
    await tester.tap(find.byWidgetPredicate((w) => w is Panel && w.onTap != null).first);
    await tester.pumpAndSettle();
    await shoot(tester, '24_checkpoint_answered');
  });

  testWidgets('a long lesson opens as sittings', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final lesson = levelA1.lessons.firstWhere(
      (l) => l.sessions.length > 1 && l.sessions.first.words.isNotEmpty,
    );
    await store.setVideoWatched(
      lesson.id,
      lesson.sessions.first.videos.first.id,
      true,
    );
    await start(tester, LessonPage(store, lesson));
    await shoot(tester, '21_long_lesson_sessions');
    final scrollable = find.byType(ListView);
    await tester.drag(scrollable, const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.drag(scrollable, const Offset(0, -1200));
    await tester.pumpAndSettle();
    await shoot(tester, '22_long_lesson_sitting_done');
    await tester.drag(find.byType(ListView), const Offset(0, -2600));
    await tester.pumpAndSettle();
    await shoot(tester, '29_words_ipa');
  });

  testWidgets('levels and the A1 path', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await tester.tap(navItem('المستويات'));
    await tester.pumpAndSettle();
    await shoot(tester, '03_levels');

    await tester.tap(mixed('A1 — البداية', inside: LevelsPage).first);
    await tester.pumpAndSettle();
    await shoot(tester, '04_level');

    // The units button pushed the list down, so scroll the lesson into view.
    for (var i = 0;
        i < 8 &&
            mixed('الضمائر وفعل sein', inside: LevelPage).evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    await tester.tap(mixed('الضمائر وفعل sein', inside: LevelPage).first);
    await tester.pumpAndSettle();
    await shoot(tester, '05_lesson');

    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    await shoot(tester, '06_lesson_words');

    for (var i = 0;
        i < 10 && find.text('خلصت الدرس — اختبرني').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -700));
      await tester.pumpAndSettle();
    }
    expect(find.text('خلصت الدرس — اختبرني'), findsOneWidget);
  });

  testWidgets('recall check', (tester) async {
    final store = await seeded();
    final lesson = levelA1.lessons[2];
    await start(tester, RecallPage(store, lesson, random: Random(5)));
    final question =
        RecallPage.buildCheck(store, lesson, random: Random(5)).first;
    await tester.tap(find.text(question.options[question.answer]));
    await tester.pumpAndSettle();
    await shoot(tester, '07_recall');
  });

  testWidgets('level check', (tester) async {
    // Seeded, so the random questions in the golden do not change every run.
    final store = await seeded();
    await start(tester, LevelCheckPage(store, levelA1, random: Random(4)));
    await shoot(tester, '08_level_check');
  });

  testWidgets('review', (tester) async {
    // The session asks random questions, so it is seeded for the golden.
    final store = await seeded();
    await start(tester, HomeShell(store));
    await tester.tap(navItem('المراجعة'));
    await tester.pumpAndSettle();
    await shoot(tester, '09_review');

    await tester.pumpWidget(app(ReviewPage(store, random: Random(2))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ المراجعة'));
    await tester.pumpAndSettle();
    await shoot(tester, '10_review_session');
  });

  testWidgets('level check result', (tester) async {
    // Answer every question wrong, so the result screen shows the weak lessons.
    final store = await seeded();
    final questions = LevelCheckPage.buildCheck(levelA1, random: Random(4));
    await start(tester, LevelCheckPage(store, levelA1, random: Random(4)));
    for (var i = 0; i < questions.length; i++) {
      final question = questions[i];
      final wrong = question.options.firstWhere((o) => o != question.correct);
      await tester.tap(find.text(wrong).first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(i + 1 < questions.length ? 'التالي' : 'شوف النتيجة'),
      );
      await tester.pumpAndSettle();
    }
    for (var i = 0;
        i < 12 && find.text('خلصت — ارجع للمستوى').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    await shoot(tester, '16_check_result');
  });

  testWidgets('practice', (tester) async {
    final store = await seeded();
    await start(
      tester,
      PracticePage(store, levelA1.lessons[2], random: Random(3)),
    );
    await shoot(tester, '17_practice');
  });

  testWidgets('lesson tasks', (tester) async {
    await start(tester, LessonTasksPage(levelA1.lessons[2]));
    await shoot(tester, '18_tasks');
  });

  testWidgets('daily plan', (tester) async {
    final store = await seeded();
    await start(tester, DailyPlanPage(store));
    await shoot(tester, '19_daily_plan');
    await tester.tap(find.text('60 دقيقة'));
    await tester.pumpAndSettle();
    await shoot(tester, '20_daily_plan_60');
  });

  testWidgets('settings', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await tester.tap(navItem('الإعدادات'));
    await tester.pumpAndSettle();
    await shoot(tester, '11_settings');
  });

  // The passport: first with nothing measured, then with the three things it
  // is allowed to show — a saved checkpoint, review answers, a finished exam.
  Future<Store> passportStore() async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1, loadLevel('a2'), loadLevel('b1')],
    );
    await store.load();
    return store;
  }

  testWidgets('passport, nothing measured yet', (tester) async {
    await start(tester, PassportPage(await passportStore()));
    await shoot(tester, '39_passport_empty');
  });

  /// One fixture behind every passport screenshot: a saved checkpoint, some
  /// review answers, a finished exam, and one lesson of unit 1 actually done.
  /// The card's lesson count and the unit page's per-lesson states must agree,
  /// and the only way to keep them agreeing is to render both from this.
  Future<Store> passportSeeded() async {
    final store = await passportStore();
    final unit = levelA1.units.first;
    await store.saveCheckpoint(
      'A1',
      unit,
      CheckpointResult({
        'hoeren': [4, 5],
        'lesen': [3, 5],
        'schreiben': [2, 4],
        'sprechen': [7, 9],
      }, DateTime(2026, 12, 12)),
    );
    final lessons = levelA1.lessonsOf(unit);
    await store.completeLesson(lessons.first);
    for (final word in lessons.first.words.take(6)) {
      await store.review(word, correct: true);
    }
    for (final word in lessons[1].words.take(2)) {
      await store.review(word, correct: false);
    }
    await store.saveExam(
      ExamAttempt(
        levelCode: 'A1',
        sectionIndex: ExamPlan.forLevel('A1').sections.length,
        sectionStartedAt: DateTime(2026, 12, 16),
        scores: {
          'lesen': [13, 15],
          'hoeren': [11, 12],
          'schreiben': [9, 12],
          'sprechen': [7, 9],
        },
      ),
    );
    return store;
  }

  testWidgets('passport with evidence', (tester) async {
    final store = await passportSeeded();
    await start(tester, PassportPage(store, focus: 'A1'));
    await shoot(tester, '40_passport_a1');
    // The card and the unit page read the same lesson records: one lesson of
    // this unit is done, so the card says 1 of 6 here and the unit page marks
    // exactly one lesson «خلصته».
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is MixedText &&
            widget.value == 'الدروس اللي خلصتها في الوحدة: 1 من 6',
      ),
      findsOneWidget,
    );
    // Stop where unit 1's own card is fully in frame: this shot is the one
    // that has to agree with the unit page's per-lesson states.
    await tester.drag(find.byType(ListView).first, const Offset(0, -430));
    await tester.pumpAndSettle();
    await shoot(tester, '41_passport_units');
  });

  testWidgets('passport unit page', (tester) async {
    final store = await passportSeeded();
    final unit = levelA1.units.first;
    await start(tester, PassportPage(store, focus: 'A1'));
    await tester.tap(
      find
          .byWidgetPredicate(
            (widget) => widget is MixedText && widget.value == unit.title,
          )
          .first,
    );
    await tester.pumpAndSettle();
    // One lesson done in the fixture, so exactly one lesson is marked done
    // here — the same one the card counted.
    expect(
      find.byWidgetPredicate((widget) => widget is Pill && widget.label == 'خلصته'),
      findsOneWidget,
    );
    await shoot(tester, '42_passport_unit');
  });

  // Grammar spaced repetition: an empty set of cards, then cards with answers
  // behind them — one overdue, one not due — and a rule session.
  testWidgets('grammar cards, nothing answered yet', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, GrammarPage(store));
    await shoot(tester, '43_grammar_empty');
  });

  testWidgets('grammar cards with answers', (tester) async {
    var clock = DateTime(2026, 12, 10, 20);
    final store = Store(
      MemoryStorage(),
      clock: () => clock,
      levels: [levelA1],
    );
    await store.load();
    await store.answerRule('plural', correct: false);
    await store.answerRule('article', correct: true);
    await store.answerRule('verb-forms', correct: true);
    await store.answerRule('verb-forms', correct: true);
    clock = DateTime(2026, 12, 17, 20);
    await start(tester, GrammarPage(store));
    await shoot(tester, '44_grammar_due');
  });

  testWidgets('rule practice', (tester) async {
    var clock = DateTime(2026, 12, 10, 20);
    final store = Store(
      MemoryStorage(),
      clock: () => clock,
      levels: [levelA1],
    );
    await store.load();
    await store.answerRule('plural', correct: false);
    clock = DateTime(2026, 12, 17, 20);
    final items = rulePractice(levelA1.lessons, 'plural', random: Random(3));
    await start(
      tester,
      RulePracticePage(store, 'plural', exercises: items),
    );
    await shoot(tester, '45_rule_practice');
  });

  testWidgets('lesson page offers the lesson\'s own pages in the book', (
    tester,
  ) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final lesson = levelA1.lessons.firstWhere((l) => l.book != null);
    await start(tester, LessonPage(store, lesson));
    final book = lesson.book!;
    expect(find.text('الحصة في كتاب A1 المطبوع'), findsOneWidget);
    expect(find.text('${book.label} · افتحها من هنا'), findsOneWidget);
    await shoot(tester, '46_lesson_book_control');
  });

  testWidgets('a lesson with no book range shows no book control', (
    tester,
  ) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final lesson = Lesson.fromJson({
      'id': 'a1-l1',
      'number': 1,
      'title': levelA1.lessons.first.title,
      'subtitle': levelA1.lessons.first.subtitle,
      'goal': levelA1.lessons.first.goal,
      'videos': const [],
      'notes': const [],
      'words': const [],
    });
    await start(tester, LessonPage(store, lesson));
    expect(find.text('الحصة في كتاب A1 المطبوع'), findsNothing);
  });

  testWidgets('the book page names the file it is looking for', (tester) async {
    // No book set on this device yet: the bridge answers with nothing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('masar/book'), (
          call,
        ) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('masar/book'), null),
    );
    await start(
      tester,
      const BookPagesPage(
        levelCode: 'A1',
        range: BookRange(start: 1, end: 2),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      // The Latin level code sits inside its own isolate in the rendered run.
      find.textContaining('محتاج تحدد ملف كتاب'),
      findsOneWidget,
    );
    expect(
      find.textContaining('masar-german-a1-lessons-exercises.pdf'),
      findsOneWidget,
    );
    await shoot(tester, '47_book_no_file');
  });

  testWidgets('graded texts of a level', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.recordReading('a1-lesen-1', correct: 3, total: 3);
    final texts = await readingTexts();
    await start(
      tester,
      ReadingPage(store: store, levelCode: 'A1', texts: texts['A1']!),
    );
    await shoot(tester, '48_reading_list');
  });

  testWidgets('a reading text with its questions', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final texts = await readingTexts();
    await start(
      tester,
      ReadingTextPage(store: store, text: texts['A1']!.first),
    );
    await shoot(tester, '49_reading_text');
  });

  testWidgets('a reading text after checking the answers', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final texts = await readingTexts();
    final text = texts['A1']!.first;
    await start(tester, ReadingTextPage(store: store, text: text));
    // Two right, one wrong: the card has to show both, and the reason.
    for (var i = 0; i < text.questions.length; i++) {
      final right = text.questions[i].answer;
      final pick = i == text.questions.length - 1
          ? (right + 1) % text.questions[i].options.length
          : right;
      final option = find.text(text.questions[i].options[pick]);
      await tester.scrollUntilVisible(option, 260);
      await tester.tap(option.last);
      await tester.pumpAndSettle();
    }
    final check = find.text('صحّح الإجابات');
    await tester.scrollUntilVisible(check, 260);
    await tester.tap(check);
    await tester.pumpAndSettle();
    final scrollable = find.byType(ListView);
    await tester.drag(scrollable, const Offset(0, -500));
    await tester.pumpAndSettle();
    await shoot(tester, '50_reading_result');
    expect(store.reading[text.id]?.total, text.questions.length);
  });

  testWidgets('a long listening text wraps as one aligned block', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    final texts = await readingTexts();
    final text = texts['B1']!.firstWhere((text) => !text.isListening);
    await start(tester, ReadingTextPage(store: store, text: text));
    await shoot(tester, '51_reading_text_wrapped');
    // Every line of the block shares one edge: the rendered paragraph is a
    // single Text, so there is nothing left-aligned to compare against.
    final blocks = find.text(text.text);
    expect(blocks, findsOneWidget);
    final box = tester.getRect(blocks);
    final panel = tester.getRect(find.byType(Panel).first);
    // The block fills the panel's inner width, so no line can drift to the
    // other edge of the page.
    expect(box.width, closeTo(panel.width - 28, 1.0));
  });

  testWidgets('my words, empty', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, MyWordsPage(store));
    await shoot(tester, '52_my_words_empty');
  });

  testWidgets('my words with two added', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.addOwnWord(
      de: 'der Termin',
      ar: 'الميعاد',
      plural: 'die Termine',
      example: 'Ich habe morgen einen Termin.',
    );
    await store.addOwnWord(de: 'die Miete', ar: 'الإيجار');
    await start(tester, MyWordsPage(store));
    await shoot(tester, '53_my_words_added');
    expect(find.text('der Termin'), findsOneWidget);
    expect(find.text('die Miete'), findsOneWidget);
  });

  testWidgets('XP and level on the stats page', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await store.completeLesson(levelA1.lessons.first);
    for (final word in levelA1.lessons.first.words.take(5)) {
      await store.review(word, correct: true);
    }
    await start(tester, StatsPage(store));
    await shoot(tester, '55_stats_xp');
  });

  testWidgets('home and stats show the same word count', (tester) async {
    // One fixture for both screens: two screens that describe the same account
    // must not disagree, and the label must not read as a second measure.
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    for (final word in levelA1.lessons.first.words.take(4)) {
      await store.review(word, correct: true);
    }
    expect(store.trackedWords, 4);

    // The shell, not the bare page: it is what the app shows, and it renders
    // the Arabic the way the shipped screens do.
    await start(tester, HomeShell(store));
    expect(find.text('كلمات في المراجعة'), findsOneWidget);
    expect(find.text('4'), findsWidgets);
    await shoot(tester, '56_home_word_count');

    await start(tester, StatsPage(store));
    expect(find.text('كلمات في المراجعة'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('كلمات في المراجعة'),
          matching: find.byType(Row),
        ).first,
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
    await shoot(tester, '57_stats_word_count');
  });

  testWidgets('minimal pairs round', (tester) async {
    await start(tester, PairsPage(random: Random(4)));
    // The round counter is a plain Text, but the number is built from the
    // shuffled list, so match the part that never changes.
    expect(find.textContaining('الجولة'), findsOneWidget);
    // The meaning is on screen, spelled with its ب.
    expect(find.text('ترابيزة'), findsWidgets);
    await shoot(tester, '58_pairs_round');
  });

  testWidgets('shadowing list', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, ShadowPage(store: store, levelCode: 'A1'));
    await shoot(tester, '59_shadow_list');
  });

  testWidgets('backup screen shows what really happened', (tester) async {
    final store = await seeded();
    final backups = MemoryBackups();
    // The phone answers for itself on a real device; here it is told to say
    // the Google backup is on, so the line has a real answer to render.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('masar/backup'),
      (call) async => {'auto': true, 'sdk': 34},
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('masar/backup'),
        null,
      ),
    );
    await backups.take(
      store.exportJson(),
      at: DateTime(2026, 12, 18, 9, 5, 0),
      appVersion: appVersion,
    );
    await backups.take(
      store.exportJson(),
      at: DateTime(2026, 12, 18, 16, 40, 0),
      appVersion: appVersion,
    );
    await start(
      tester,
      BackupPage(
        store,
        backups: backups,
        clock: () => DateTime(2026, 12, 18, 17, 20),
      ),
    );
    // No copy has left the app yet, so the screen says so instead of guessing
    // a date, and it counts the two copies that are on the phone.
    expect(find.text('لسه مفيش'), findsWidgets);
    expect(find.text('2 من 5'), findsOneWidget);
    expect(find.text('مفعّل في إعدادات الموبايل'), findsOneWidget);
    await shoot(tester, '60_backup');
  });

  testWidgets('settings offers the Anki export', (tester) async {
    final store = Store(
      MemoryStorage(),
      clock: () => DateTime(2026, 12, 17, 20),
      levels: [levelA1],
    );
    await store.load();
    await start(tester, SettingsPage(store));
    await tester.scrollUntilVisible(find.text('صدّر الكلمات لـ Anki'), 300);
    expect(find.text('صدّر الكلمات لـ Anki'), findsOneWidget);
    // The backup screen is reachable from settings, above the plain export.
    expect(find.text('النسخة الاحتياطية'), findsOneWidget);
  });
}
