import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:masar_german/design.dart';
import 'package:masar_german/model.dart';
import 'package:masar_german/pages/favourites_page.dart';
import 'package:masar_german/pages/stats_page.dart';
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
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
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

Level levelA1() => Level.fromJson(
  (jsonDecode(File('assets/content/a1.json').readAsStringSync())
          as Map<String, Object?>)['level']
      as Map<String, Object?>,
);

void main() {
  setUpAll(loadFonts);

  test('an Arabic counted noun follows the number', () {
    String g(int n) => counted(
      n,
      one: 'غلطة واحدة',
      two: 'غلطتين',
      few: 'غلطات',
      many: 'غلطة',
    );
    expect(g(1), 'غلطة واحدة');
    expect(g(2), 'غلطتين');
    expect(g(3), '3 غلطات');
    expect(g(10), '10 غلطات');
    expect(g(11), '11 غلطة');
    expect(g(25), '25 غلطة');
    expect(g(100), '100 غلطة');
    expect(g(102), '102 غلطة');
  });

  test('a wrong answer drops the card two stages, not to the start', () async {
    final levels = [levelA1()];
    final store = Store(MemoryStorage(), levels: levels);
    await store.load();
    final word = levels.first.lessons.first.words.first;

    for (var i = 0; i < 4; i++) {
      await store.review(word, correct: true);
    }
    expect(store.words[Store.wordKey(word)]!.stage, 4);

    await store.review(word, correct: false);
    expect(store.words[Store.wordKey(word)]!.stage, 2);

    await store.review(word, correct: false);
    expect(store.words[Store.wordKey(word)]!.stage, 0);
  });

  test('the ladder ends with a seventy-five day stage', () {
    expect(Store.intervals.last, 75);
    expect(Store.intervals, [1, 3, 7, 16, 35, 75]);
  });

  test('a starred word survives export and import', () async {
    final levels = [levelA1()];
    final store = Store(MemoryStorage(), levels: levels);
    await store.load();
    final word = levels.first.lessons.first.words.first;

    expect(store.isFavourite(word), isFalse);
    await store.toggleFavourite(word);
    expect(store.isFavourite(word), isTrue);
    expect(store.favouriteCount, 1);
    expect(store.favouriteWords().single.word.de, word.de);

    final reopened = Store(MemoryStorage(store.exportJson()), levels: levels);
    await reopened.load();
    expect(reopened.isFavourite(word), isTrue);
    expect(reopened.favouriteWords().single.word.de, word.de);

    await reopened.toggleFavourite(word);
    expect(reopened.favouriteCount, 0);
  });

  test('a progress file is described before it replaces anything', () {
    final peek = ProgressPeek.of(
      jsonEncode({
        'v': 8,
        'words': {'a|b': {'stage': 1}},
        'done': ['a1-l1'],
      }),
    );
    expect(peek.version, 8);
    expect(peek.words, 1);
    expect(peek.lessons, 1);

    expect(() => ProgressPeek.of('not json'), throwsA(isA<FormatException>()));
    expect(
      () => ProgressPeek.of(jsonEncode({'v': 99})),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => ProgressPeek.of(jsonEncode({'v': 0})),
      throwsA(isA<FormatException>()),
    );
  });

  testWidgets('stats and favourites screens', (tester) async {
    final levels = [levelA1()];
    final store = Store(MemoryStorage(), levels: levels);
    await store.load();
    final words = levels.first.lessons.first.words;
    await store.toggleFavourite(words.first);
    await store.toggleFavourite(words[1]);
    await store.review(words.first, correct: true);
    await store.review(words[1], correct: false);

    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(StatsPage(store)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/36_stats.png'),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(FavouritesPage(store)));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/37_favourites.png'),
    );
  });
}
