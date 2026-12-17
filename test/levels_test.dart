import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/content_loader.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/main.dart';
import 'package:masar_german/pages/level_check_page.dart';
import 'package:masar_german/pages/level_page.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/pages/levels_page.dart';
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

Widget app(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: masarTheme(Brightness.light),
  darkTheme: masarTheme(Brightness.dark),
  themeMode: ThemeMode.light,
  locale: const Locale('ar', 'EG'),
  supportedLocales: const [Locale('ar', 'EG')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: child,
);

void main() {
  setUpAll(loadFonts);

  test('the shipped level assets load and parse', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // No isolate here: compute() does not run inside flutter_test.
    final levels = await loadLevels(useIsolate: false);
    expect(levels.map((l) => l.code).toList(), ['A1', 'A2', 'B1']);
    expect(levels[0].lessons.length, 42);
    expect(levels[1].lessons.length, 43);
    expect(levels[2].lessons.length, 52);
    for (final level in levels) {
      expect(level.lessons.first.videos, isNotEmpty);
      expect(level.lessons.first.words, isNotEmpty);
      expect(level.lessons.first.notes, isNotEmpty);
    }
  });

  testWidgets('three levels: picker, a B1 lesson and the B1 check', (
    tester,
  ) async {
    // Read the shipped level files straight off disk: no bundle, no isolate.
    final levels = <Level>[
      for (final name in ['a1', 'a2', 'b1'])
        Level.fromJson(
          (jsonDecode(File('assets/content/$name.json').readAsStringSync())
                  as Map<String, Object?>)['level']
              as Map<String, Object?>,
        ),
    ];
    expect(levels.map((l) => l.code).toList(), ['A1', 'A2', 'B1']);

    final store = Store(MemoryStorage(), levels: levels);
    await store.load();

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(HomeShell(store)));
    await tester.pumpAndSettle();

    Finder mixed(String value, {Type? inside}) {
      final finder = find.byWidgetPredicate(
        (widget) => widget is MixedText && widget.value == value,
      );
      return inside == null
          ? finder
          : find.descendant(of: find.byType(inside), matching: finder);
    }

    Future<void> shoot(String name) async => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('المستويات'),
      ),
    );
    await tester.pumpAndSettle();
    await shoot('12_levels');

    await tester.tap(mixed('B1 — المستوى الثالث', inside: LevelsPage).first);
    await tester.pumpAndSettle();
    await shoot('13_b1_level');

    // The exam buttons pushed the lesson list below the fold; scroll to it.
    await tester.scrollUntilVisible(
      mixed('خطة B1 وامتحان جوته — Der Goethe-Test B1', inside: LevelPage),
      320,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(
      mixed('خطة B1 وامتحان جوته — Der Goethe-Test B1', inside: LevelPage).first,
    );
    await tester.pumpAndSettle();
    await shoot('14_b1_lesson');

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    // Tear the tree down first, or the old Navigator keeps its route stack and
    // the shot shows the level page instead of the check page.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    // Seeded, so the random questions in the golden do not change every run.
    await tester.pumpWidget(
      app(LevelCheckPage(store, levels[2], random: Random(9))),
    );
    await tester.pumpAndSettle();
    await shoot('15_b1_check');
  });
}
