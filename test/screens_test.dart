import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/content.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/main.dart';
import 'package:masar_german/pages/level_page.dart';
import 'package:masar_german/pages/levels_page.dart';
import 'package:masar_german/quiz.dart';
import 'package:masar_german/store.dart';
import 'package:material_ui/material_ui.dart';

Future<void> loadFonts() async {
  final loader = FontLoader('Cairo');
  for (final name in [
    'Cairo-Regular.ttf',
    'Cairo-Bold.ttf',
    'Cairo-Heavy.ttf',
  ]) {
    final bytes = await File('assets/fonts/$name').readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();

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
    levels: const [levelA1],
  );
  await store.load();
  await store.completeLesson(levelA1.lessons[0]);
  await store.completeLesson(levelA1.lessons[1], missed: {'bitte', 'nein'});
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

  Future<void> openA1(WidgetTester tester) async {
    await tester.tap(navItem('المستويات'));
    await tester.pumpAndSettle();
    await tester.tap(mixed('A1 — البداية', inside: LevelsPage).first);
    await tester.pumpAndSettle();
  }

  testWidgets('home light', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await shoot(tester, '01_home_light');
  });

  testWidgets('home dark', (tester) async {
    await start(tester, HomeShell(await seeded()), dark: Brightness.dark);
    await shoot(tester, '02_home_dark');
  });

  testWidgets('levels and the A1 path', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await tester.tap(navItem('المستويات'));
    await tester.pumpAndSettle();
    await shoot(tester, '03_levels');

    await tester.tap(mixed('A1 — البداية', inside: LevelsPage).first);
    await tester.pumpAndSettle();
    await shoot(tester, '04_level');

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
    await tester.tap(find.text('خلصت الدرس — اختبرني'));
    await tester.pumpAndSettle();
    final question = buildQuestions(
      targets: [
        for (final word in levelA1.lessons[2].words)
          Target(levelA1.lessons[2], word),
      ],
      pool: [...levelA1.lessons[2].words, ...levelA1.allWords],
    ).first;
    await tester.tap(find.text(question.options[question.answer]));
    await tester.pumpAndSettle();
    await shoot(tester, '07_recall');
  });

  testWidgets('level check', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await openA1(tester);
    await tester.tap(find.text('ابدأ امتحان المستوى'));
    await tester.pumpAndSettle();
    await shoot(tester, '08_level_check');
  });

  testWidgets('review', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await tester.tap(navItem('المراجعة'));
    await tester.pumpAndSettle();
    await shoot(tester, '09_review');

    await tester.tap(find.text('ابدأ المراجعة'));
    await tester.pumpAndSettle();
    await shoot(tester, '10_review_session');
  });

  testWidgets('settings', (tester) async {
    await start(tester, HomeShell(await seeded()));
    await tester.tap(navItem('الإعدادات'));
    await tester.pumpAndSettle();
    await shoot(tester, '11_settings');
  });
}
